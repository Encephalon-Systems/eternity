with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Streams.Stream_IO;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with GNAT.OS_Lib;
with Interfaces; use Interfaces;
with Voice.Synth;
with Voice.Words;

package body Voice is

   function Ready return Boolean is (Voice.Words.Loaded);

   procedure Start (Dictionary : String; Ok : out Boolean) is
   begin
      Voice.Words.Load (Dictionary, Ok);
   end Start;

   --------------------------------------------------------------- the file

   procedure Write_Wav (Text : String; Path : String) is
      use Ada.Streams.Stream_IO;
      Samples : constant Voice.Synth.Sample_Vectors.Vector :=
        Voice.Synth.Render (Voice.Words.Phrases (Text));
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

   Work_Dir : constant String :=
     (if Ada.Environment_Variables.Exists ("TMPDIR")
        and then Ada.Directories.Exists (Ada.Environment_Variables.Value ("TMPDIR"))
      then Ada.Environment_Variables.Value ("TMPDIR") else "/tmp");
   Tag_Id : constant String :=
     Ada.Strings.Fixed.Trim (Integer'Image (GNAT.OS_Lib.Pid_To_Integer (GNAT.OS_Lib.Current_Process_Id)),
                             Ada.Strings.Left);
   Pid_File : constant String := Work_Dir & "/aeterna-voice-" & Tag_Id & ".pid";

   --  A command through the shell, waited for (it returns at once: the
   --  player is started in the background and left to the system).
   procedure Shell (Command : String) is
      use GNAT.OS_Lib;
      Args : Argument_List_Access := new Argument_List'(new String'("-c"), new String'(Command));
      Ok   : Boolean;
   begin
      Spawn ("/bin/sh", Args.all, Ok);
      Free (Args);
   end Shell;

   procedure Stop is
   begin
      if Ada.Directories.Exists (Pid_File) then
         Shell ("kill $(cat '" & Pid_File & "') 2>/dev/null; rm -f '" & Pid_File & "'");
      end if;
   end Stop;

   ------------------------------------------------------------ the speaker

   --  The newest text waits here; a newer one replaces it. Busy is the
   --  speaker's: while it is set, the speaker will look here again, so Speak
   --  need not wake it.
   protected Mailbox is
      procedure Put (Text : String; Wake : out Boolean);
      procedure Take (Text : out Unbounded_String; Got : out Boolean);
   private
      Latest  : Unbounded_String;
      Pending : Boolean := False;
      Busy    : Boolean := False;
   end Mailbox;

   protected body Mailbox is
      procedure Put (Text : String; Wake : out Boolean) is
      begin
         Latest := To_Unbounded_String (Text);
         Pending := True;
         Wake := not Busy;
         Busy := True;
      end Put;

      procedure Take (Text : out Unbounded_String; Got : out Boolean) is
      begin
         Got := Pending;
         Text := Latest;
         Pending := False;
         if not Got then
            Busy := False;
         end if;
      end Take;
   end Mailbox;

   task Speaker is
      entry Wake;
   end Speaker;

   task body Speaker is
      Turn : Natural := 0;
   begin
      loop
         select
            accept Wake;
         or
            terminate;
         end select;
         loop
            declare
               Text : Unbounded_String;
               Got  : Boolean;
            begin
               Mailbox.Take (Text, Got);
               exit when not Got;
               Turn := 1 - Turn;
               declare
                  Wav : constant String :=
                    Work_Dir & "/aeterna-voice-" & Tag_Id & "-" & Ada.Strings.Fixed.Trim (Turn'Image, Ada.Strings.Left)
                    & ".wav";
               begin
                  Write_Wav (To_String (Text), Wav);
                  Stop;
                  Shell ("'" & Player_Path & "' "
                         & (if Ada.Directories.Simple_Name (Player_Path) = "aplay" then "-q " else "")
                         & "'" & Wav & "' >/dev/null 2>&1 & echo $! > '" & Pid_File & "'");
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
