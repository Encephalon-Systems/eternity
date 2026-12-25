with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with GNAT.OS_Lib;
with Interfaces.C;
with System;

package body Voice is

   use type Interfaces.C.int;

   ------------------------------------------------------------- the voice

   function Env (Name : String) return String is
     (if Ada.Environment_Variables.Exists (Name) then Ada.Environment_Variables.Value (Name) else "");

   Piper_Path  : Unbounded_String;   --  "" until Start finds it
   Voice_Path  : Unbounded_String;
   Started     : Boolean := False;

   function Ready return Boolean is (Started);

   function Piper_Program (Folder : String) return String;
   function Found (Name : String) return String;

   procedure Start (Folder : String; Ok : out Boolean) is
      Model : constant String :=
        (if Env ("AETERNA_PIPER_VOICE")'Length > 0 then Env ("AETERNA_PIPER_VOICE")
         else Folder & "/" & Voice_File);
      Piper : constant String := Piper_Program (Folder);
   begin
      Ok := Piper'Length > 0 and then Ada.Directories.Exists (Model)
        and then Ada.Directories.Exists (Model & ".json");
      if Ok then
         Piper_Path := To_Unbounded_String (Piper);
         Voice_Path := To_Unbounded_String (Model);
         Started := True;
      end if;
   end Start;

   function Piper_Program (Folder : String) return String is
      Own : constant String := Folder & "/piper/bin/piper";
   begin
      if Env ("AETERNA_PIPER")'Length > 0 then
         return (if Ada.Directories.Exists (Env ("AETERNA_PIPER")) then Env ("AETERNA_PIPER") else "");
      elsif Ada.Directories.Exists (Own) then
         return Own;
      else
         return Found ("piper");
      end if;
   end Piper_Program;

   --  How high she speaks, in hundredths of Sam's own pitch: 94 is one
   --  semitone deeper. AETERNA_VOICE_PITCH, 70 .. 130, sets another.
   function Pitch_Wanted return Positive is
      Set : constant String := Env ("AETERNA_VOICE_PITCH");
   begin
      return (if Set'Length in 2 .. 3 and then (for all C of Set => C in '0' .. '9')
                and then Natural'Value (Set) in 70 .. 130
              then Natural'Value (Set) else 94);
   end Pitch_Wanted;

   Pitch : constant Positive := Pitch_Wanted;

   --  Pitch as Piper's length scale: "0.94", "1.05".
   function Pace return String is
     (Character'Val (48 + Pitch / 100) & "." & Character'Val (48 + Pitch / 10 mod 10) & Character'Val (48 + Pitch mod 10));

   --  What she says, as Piper should read it: her name as it sounds, and
   --  the signs of a sum as words.
   function Spoken (Text : String) return String is
      R : Unbounded_String := To_Unbounded_String (Text);
      procedure Swap (From, To : String) is
         I : Natural;
      begin
         loop
            I := Index (R, From);
            exit when I = 0;
            Replace_Slice (R, I, I + From'Length - 1, To);
         end loop;
      end Swap;
   begin
      Swap ("Aeterna", "Eterna");
      Swap (" + ", " plus ");
      Swap (" = ", " equals ");
      Swap (" * ", " times ");
      Swap (" × ", " times ");
      Swap (" − ", " minus ");
      Swap (" - ", " minus ");
      Swap (" / ", " divided by ");
      return To_String (R);
   end Spoken;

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
   Next : constant String := "/next.wav";   --  being made by Piper
   Said : constant String := "/next.txt";   --  from this

   function C_Mkdtemp (Template : System.Address) return System.Address
     with Import, Convention => C, External_Name => "mkdtemp";
   function C_Rmdir (Path : Interfaces.C.char_array) return Interfaces.C.int
     with Import, Convention => C, External_Name => "rmdir";
   function C_Waitpid (Pid : Interfaces.C.int; Status : System.Address; Options : Interfaces.C.int)
                       return Interfaces.C.int
     with Import, Convention => C, External_Name => "waitpid";
   function C_Waitid (Kind, Pid : Interfaces.C.int; Info : System.Address; Options : Interfaces.C.int)
                      return Interfaces.C.int
     with Import, Convention => C, External_Name => "waitid";

   procedure Remove_File (File : String) is
      Ok : Boolean;   --  what is not there need not go
   begin
      GNAT.OS_Lib.Delete_File (File, Ok);
   end Remove_File;

   --  Only these files, and the folder if it is then empty: never whatever
   --  else a folder of that name might hold.
   procedure Remove_Folder (Path : String) is
      Ignored : Interfaces.C.int;
   begin
      Remove_File (Path & Wav);
      Remove_File (Path & Next);
      Remove_File (Path & Said);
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
      function Is_Closed return Boolean;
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
      function Is_Closed return Boolean is (Closed);
   end Mailbox;

   Folder  : Unbounded_String;                                     --  "" until it is made
   Playing : GNAT.OS_Lib.Process_Id := GNAT.OS_Lib.Invalid_Pid;   --  the player started last
   Making  : GNAT.OS_Lib.Process_Id := GNAT.OS_Lib.Invalid_Pid;   --  Piper, at work
   Made_Of : Natural := 0;                                         --  on the text of this number

   --  End Piper, if its sound is no longer wanted. The speaker is waiting
   --  for it, and gives its number back (Make_Sound). While holding Turn.
   procedure End_Piper is
      use type GNAT.OS_Lib.Process_Id;
   begin
      if Making /= GNAT.OS_Lib.Invalid_Pid and then not Mailbox.Wanted (Made_Of) then
         GNAT.OS_Lib.Kill (Making, Hard_Kill => True);
      end if;
   end End_Piper;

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

   --  The folder for the sound files, made the first time. While holding
   --  Turn.
   procedure Make_Folder is
      use GNAT.OS_Lib;
      use type System.Address;
   begin
      if Length (Folder) = 0 then
         Remove_Leftovers;
         declare
            Pid  : constant String := Ada.Strings.Fixed.Trim
              (Integer'Image (Pid_To_Integer (Current_Process_Id)), Ada.Strings.Left);
            Name : aliased Interfaces.C.char_array := Interfaces.C.To_C (Work_Dir & "/" & Stem & Pid & "-XXXXXX");
         begin
            if C_Mkdtemp (Name'Address) /= System.Null_Address then
               Folder := To_Unbounded_String (Interfaces.C.To_Ada (Name));
            end if;
         end;
      end if;
   end Make_Folder;

   --  Play the reply's file. While holding Turn.
   procedure Play is
      use GNAT.OS_Lib;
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
   end Play;

   --  Piper makes Text into Where & Next, and is waited for, not while
   --  holding Turn: Stop ends it and need not wait. The text reaches it in a
   --  file of that private folder: a program's arguments can be read by
   --  every user of the computer.
   function Make_Sound (Text, Where : String; Number : Natural) return Boolean is
      use GNAT.OS_Lib;
      P_PID   : constant := 1;
      WEXITED : constant := 4;
      WNOWAIT : constant := 16#0100_0000#;
      Info    : array (1 .. 16) of Long_Long_Integer := [others => 0];   --  siginfo_t, 128 bytes
      Status  : aliased Interfaces.C.int := -1;
      Pid     : Process_Id := Invalid_Pid;
      Ignored : Interfaces.C.int;
   begin
      declare
         F  : constant File_Descriptor := Create_File (Where & Said, Binary);
         Ok : Boolean;
      begin
         if F = Invalid_FD then
            return False;
         end if;
         Ok := Write (F, Text'Address, Text'Length) = Text'Length;
         Close (F);
         if not Ok then
            return False;
         end if;
      end;
      Turn.Seize;
      if Mailbox.Wanted (Number) then
         declare
            --  The shell becomes Piper: one process, ended by its number.
            Args : Argument_List :=
              [new String'("-c"),
               new String'("exec ""$0"" -m ""$1"" -f ""$2"" --length-scale ""$4"" <""$3"" >/dev/null 2>&1"),
               new String'(To_String (Piper_Path)), new String'(To_String (Voice_Path)),
               new String'(Where & Next), new String'(Where & Said), new String'(Pace)];
         begin
            Made_Of := Number;
            Making := Non_Blocking_Spawn ("/bin/sh", Args);
            for A of Args loop
               Free (A);
            end loop;
         end;
         Pid := Making;
      end if;
      Turn.Release;
      if Pid = Invalid_Pid then
         return False;
      end if;
      --  Until it has ended, but its number is kept: End_Piper may still
      --  use it, up to the moment it is given back here.
      Ignored := C_Waitid (P_PID, Interfaces.C.int (Pid_To_Integer (Pid)), Info'Address, WEXITED + WNOWAIT);
      Turn.Seize;
      Ignored := C_Waitpid (Interfaces.C.int (Pid_To_Integer (Pid)), Status'Address, 0);
      Making := Invalid_Pid;
      Turn.Release;
      return Status = 0 and then Ada.Directories.Exists (Where & Next);
   end Make_Sound;

   --  Deeper by Pitch: the same samples, played that much slower, which
   --  lowers the whole voice; Piper was asked to speak that much faster, so
   --  the pace is Sam's. Only the two rates in the sound file's header
   --  change. A file that is not as Piper writes it is left as it is.
   procedure Deepen (Path : String) is
      use GNAT.OS_Lib;
      subtype Header is String (1 .. 44);
      H  : Header := [others => ' '];
      F  : constant File_Descriptor := Open_Read_Write (Path, Binary);

      function Number return Long_Long_Integer is   --  the rate: four bytes, lowest first
         V : Long_Long_Integer := 0;
      begin
         for I in reverse 25 .. 28 loop
            V := V * 256 + Character'Pos (H (I));
         end loop;
         return V;
      end Number;

      procedure Set (First : Positive; To : Long_Long_Integer) is
         V : Long_Long_Integer := To;
      begin
         for I in First .. First + 3 loop
            H (I) := Character'Val (V mod 256);
            V := V / 256;
         end loop;
      end Set;
   begin
      if F = Invalid_FD then
         return;
      end if;
      if Read (F, H'Address, H'Length) = H'Length
        and then H (1 .. 4) = "RIFF" and then H (9 .. 16) = "WAVEfmt "
      then
         Set (25, Number * Long_Long_Integer (Pitch) / 100);
         Set (29, Number * Character'Pos (H (33)));   --  bytes a second
         Lseek (F, 24, Seek_Set);
         if Write (F, H (25)'Address, 8) /= 8 then
            null;   --  it is played as it is
         end if;
      end if;
      Close (F);
   end Deepen;

   procedure Stop is
   begin
      Mailbox.Cancel (For_Good => False);
      Turn.Seize;
      End_Piper;
      End_Player;
      Turn.Release;
   end Stop;

   procedure Shut_Down is
   begin
      Mailbox.Cancel (For_Good => True);
      Turn.Seize;
      End_Piper;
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
               Turn.Seize;
               begin
                  Make_Folder;
               exception
                  when others => null;   --  Turn must be released: Stop waits for it
               end;
               declare
                  Where : constant String := To_String (Folder);
               begin
                  Turn.Release;
                  if Where'Length > 0 then
                     declare
                        Made : constant Boolean := Make_Sound (Spoken (To_String (Text)), Where, Number);
                     begin
                        Turn.Seize;
                        begin
                           if Made and then Mailbox.Wanted (Number) then
                              End_Player;
                              Deepen (Where & Next);
                              Ada.Directories.Rename (Where & Next, Where & Wav);
                              Play;
                           end if;
                           if Mailbox.Is_Closed then
                              Remove_Folder (Where);   --  she left while it was being made
                           else
                              Remove_File (Where & Next);
                              Remove_File (Where & Said);
                           end if;
                        exception
                           when others => null;   --  as below
                        end;
                        Turn.Release;
                     end;
                  end if;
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
      else
         Turn.Seize;
         End_Piper;   --  at work on an older reply
         Turn.Release;
      end if;
   end Speak;

end Voice;
