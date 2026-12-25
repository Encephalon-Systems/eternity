with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Streams.Stream_IO;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with GNAT.OS_Lib;
with Interfaces; use Interfaces;
with Interfaces.C;
with System;
with Voice.Synth;
with Voice.Words;

package body Voice is

   function Ready return Boolean is (Voice.Words.Loaded);

   procedure Start (Dictionary : String; Ok : out Boolean) is
   begin
      Voice.Words.Load (Dictionary, Ok);
   end Start;

   --------------------------------------------------------------- the file

   procedure Put_Wav (Samples : Voice.Synth.Sample_Vectors.Vector; Path : String) is
      use Ada.Streams.Stream_IO;
      Bytes   : constant Unsigned_32 := Unsigned_32 (Samples.Length) * 2;
      F       : File_Type;
      S       : Stream_Access;

      procedure Tag (T : String) is
      begin
         String'Write (S, T);
      end Tag;
   begin
      Create (F, Out_File, Path);
      S := Stream (F);
      --  RIFF, little-endian: 16-bit PCM, one channel, Rate samples a second.
      Tag ("RIFF");
      Unsigned_32'Write (S, 36 + Bytes);
      Tag ("WAVEfmt ");
      Unsigned_32'Write (S, 16);
      Unsigned_16'Write (S, 1);
      Unsigned_16'Write (S, 1);
      Unsigned_32'Write (S, Rate);
      Unsigned_32'Write (S, Rate * 2);
      Unsigned_16'Write (S, 2);
      Unsigned_16'Write (S, 16);
      Tag ("data");
      Unsigned_32'Write (S, Bytes);
      for X of Samples loop
         Integer_16'Write (S, X);
      end loop;
      Close (F);
   exception
      when others =>
         if Is_Open (F) then
            Close (F);
         end if;
         raise;
   end Put_Wav;

   procedure Write_Wav (Text : String; Path : String) is
   begin
      Put_Wav (Voice.Synth.Render (Voice.Words.Phrases (Text)), Path);
   end Write_Wav;

   ------------------------------------------------------------ the player

   --  The full path of Name on PATH, or "".
   function Found (Name : String) return String is
      use GNAT.OS_Lib;
      Where : GNAT.OS_Lib.String_Access := Locate_Exec_On_Path (Name);
   begin
      if Where = null then
         return "";
      end if;
      declare
         Path : constant String := Where.all;
      begin
         Free (Where);
         return Path;
      end;
   end Found;

   function Player return String is
     (if Found ("aplay") /= "" then Found ("aplay") else Found ("paplay"));

   Player_Path : constant String := Player;

   function Can_Play return Boolean is (Player_Path'Length > 0);

   --  The sound files hold what she said, so they are in a folder only this
   --  user can open, with a name no one can guess, made at the first reply:
   --  <temporary folder>/aeterna-voice-<process>-XXXXXX/reply.wav.
   Work_Dir : constant String :=
     (if Ada.Environment_Variables.Exists ("TMPDIR")
        and then Ada.Directories.Exists (Ada.Environment_Variables.Value ("TMPDIR"))
      then Ada.Environment_Variables.Value ("TMPDIR") else "/tmp");
   Stem : constant String := "aeterna-voice-";
   Wav  : constant String := "/reply.wav";

   function C_Mkdtemp (Template : System.Address) return System.Address
     with Import, Convention => C, External_Name => "mkdtemp";
   function C_Rmdir (Path : Interfaces.C.char_array) return Interfaces.C.int
     with Import, Convention => C, External_Name => "rmdir";
   function C_Waitpid (Pid : Interfaces.C.int; Status : System.Address; Options : Interfaces.C.int)
                       return Interfaces.C.int
     with Import, Convention => C, External_Name => "waitpid";

   --  Only these files, and the folder if it is then empty: never whatever
   --  else a folder of that name might hold.
   procedure Remove_Folder (Path : String) is
      Ok      : Boolean;
      Ignored : Interfaces.C.int;
   begin
      GNAT.OS_Lib.Delete_File (Path & Wav, Ok);
      Ignored := C_Rmdir (Interfaces.C.To_C (Path));
   end Remove_Folder;

   --  What a window that crashed left, and the files of versions before 26
   --  December 2026 (aeterna-voice-<process>-0.wav): gone, once their
   --  process is.
   procedure Remove_Leftovers is
      use Ada.Directories;
      Search : Search_Type;
      Item   : Directory_Entry_Type;
      Ok     : Boolean;
   begin
      if not Exists ("/proc/self") then
         return;
      end if;
      Start_Search (Search, Work_Dir, Stem & "*");
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Item);
         declare
            Name : constant String := Simple_Name (Item);
            Path : constant String := Full_Name (Item);
            Last : Natural := Name'First + Stem'Length - 1;
         begin
            while Last < Name'Last and then Name (Last + 1) in '0' .. '9' loop
               Last := Last + 1;
            end loop;
            if Last >= Name'First + Stem'Length
              and then not Exists ("/proc/" & Name (Name'First + Stem'Length .. Last))
              and then not GNAT.OS_Lib.Is_Symbolic_Link (Path)
            then
               if Kind (Item) = Directory then
                  Remove_Folder (Path);
               elsif Kind (Item) = Ordinary_File then
                  GNAT.OS_Lib.Delete_File (Path, Ok);
               end if;
            end if;
         end;
      end loop;
      End_Search (Search);
   exception
      when others => null;   --  they are only litter
   end Remove_Leftovers;

   --  The player and the folder, for one task at a time: the speaker's, or
   --  the one that stops it.
   protected Turn is
      entry Seize;
      procedure Release;
   private
      Taken : Boolean := False;
   end Turn;

   protected body Turn is
      entry Seize when not Taken is
      begin
         Taken := True;
      end Seize;
      procedure Release is
      begin
         Taken := False;
      end Release;
   end Turn;

   Folder  : Unbounded_String;                                     --  "" until it is made
   Playing : GNAT.OS_Lib.Process_Id := GNAT.OS_Lib.Invalid_Pid;   --  the player started last

   --  End the player and remove its file. While holding Turn.
   --
   --  Playing is this process's own child, and is waited for only here.
   --  Until then the system gives its number to no other process, also when
   --  it has long finished, so nothing else can be ended by mistake.
   procedure End_Player is
      use type GNAT.OS_Lib.Process_Id;
      Ok      : Boolean;
      Ignored : Interfaces.C.int;
   begin
      if Playing /= GNAT.OS_Lib.Invalid_Pid then
         GNAT.OS_Lib.Kill (Playing, Hard_Kill => True);
         Ignored := C_Waitpid (Interfaces.C.int (GNAT.OS_Lib.Pid_To_Integer (Playing)), System.Null_Address, 0);
         Playing := GNAT.OS_Lib.Invalid_Pid;
      end if;
      if Length (Folder) > 0 then
         GNAT.OS_Lib.Delete_File (To_String (Folder) & Wav, Ok);
      end if;
   end End_Player;

   --  While holding Turn.
   procedure Play (Samples : Voice.Synth.Sample_Vectors.Vector) is
      use GNAT.OS_Lib;
      use type System.Address;
   begin
      End_Player;
      if Length (Folder) = 0 then
         Remove_Leftovers;
         declare
            Pid  : constant String := Ada.Strings.Fixed.Trim
              (Integer'Image (Pid_To_Integer (Current_Process_Id)), Ada.Strings.Left);
            Name : aliased Interfaces.C.char_array := Interfaces.C.To_C (Work_Dir & "/" & Stem & Pid & "-XXXXXX");
         begin
            if C_Mkdtemp (Name'Address) = System.Null_Address then
               return;
            end if;
            Folder := To_Unbounded_String (Interfaces.C.To_Ada (Name));
         end;
      end if;
      Put_Wav (Samples, To_String (Folder) & Wav);
      declare
         Quiet : constant Boolean := Ada.Directories.Simple_Name (Player_Path) = "aplay";
         --  The shell only shuts the player's output out of the chat's
         --  screen, then becomes the player: names are never read as code.
         Args  : Argument_List :=
           [new String'("-c"), new String'("exec ""$0"" ""$@"" </dev/null >/dev/null 2>&1"),
            new String'(Player_Path), new String'(if Quiet then "-q" else "--"),
            new String'(To_String (Folder) & Wav)];
      begin
         Playing := Non_Blocking_Spawn ("/bin/sh", Args);
         for A of Args loop
            Free (A);
         end loop;
      end;
   end Play;

   ------------------------------------------------------------ the speaker

   --  The newest text waits here; a newer one replaces it. Busy is the
   --  speaker's: while it is set, the speaker will look here again, so Speak
   --  need not wake it. Each text has a number; Stop and a newer text make
   --  the numbers before out of date.
   protected Mailbox is
      procedure Put (Text : String; Wake : out Boolean);
      procedure Take (Text : out Unbounded_String; Number : out Natural; Got : out Boolean);
      procedure Cancel (For_Good : Boolean);
      function Wanted (Number : Natural) return Boolean;
   private
      Latest  : Unbounded_String;
      Newest  : Natural := 0;
      Pending : Boolean := False;
      Busy    : Boolean := False;
      Closed  : Boolean := False;
   end Mailbox;

   protected body Mailbox is
      procedure Put (Text : String; Wake : out Boolean) is
      begin
         Wake := False;
         if not Closed then
            Latest := To_Unbounded_String (Text);
            Newest := Newest + 1;
            Pending := True;
            Wake := not Busy;
            Busy := True;
         end if;
      end Put;

      procedure Take (Text : out Unbounded_String; Number : out Natural; Got : out Boolean) is
      begin
         Got := Pending;
         Text := Latest;
         Number := Newest;
         Pending := False;
         if not Got then
            Busy := False;
         end if;
      end Take;

      procedure Cancel (For_Good : Boolean) is
      begin
         Newest := Newest + 1;
         Pending := False;
         Closed := Closed or else For_Good;
      end Cancel;

      function Wanted (Number : Natural) return Boolean is (Number = Newest);
   end Mailbox;

   procedure Stop is
   begin
      Mailbox.Cancel (For_Good => False);
      Turn.Seize;
      End_Player;
      Turn.Release;
   end Stop;

   procedure Shut_Down is
   begin
      Mailbox.Cancel (For_Good => True);
      Turn.Seize;
      End_Player;
      if Length (Folder) > 0 then
         Remove_Folder (To_String (Folder));
         Folder := Null_Unbounded_String;
      end if;
      Turn.Release;
   end Shut_Down;

   task Speaker is
      entry Wake;
   end Speaker;

   task body Speaker is
   begin
      loop
         select
            accept Wake;
         or
            terminate;
         end select;
         loop
            declare
               Text   : Unbounded_String;
               Number : Natural;
               Got    : Boolean;
            begin
               Mailbox.Take (Text, Number, Got);
               exit when not Got;
               declare
                  Samples : constant Voice.Synth.Sample_Vectors.Vector :=
                    Voice.Synth.Render (Voice.Words.Phrases (To_String (Text)));
               begin
                  Turn.Seize;
                  begin
                     if Mailbox.Wanted (Number) then
                        Play (Samples);
                     end if;
                  exception
                     when others => null;   --  as below
                  end;
                  Turn.Release;
               end;
            exception
               when others =>
                  null;   --  a voice that fails says nothing; the chat goes on
            end;
         end loop;
      end loop;
   end Speaker;

   procedure Speak (Text : String) is
      Wake : Boolean;
   begin
      if not Ready or else not Can_Play then
         return;
      end if;
      Mailbox.Put (Text, Wake);
      if Wake then
         Speaker.Wake;
      end if;
   end Speak;

end Voice;
