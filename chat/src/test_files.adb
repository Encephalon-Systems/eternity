--  Times at the edges of the day; a text file read whole, or said to be cut;
--  one window to a conversation; the transcript kept whole when it cannot
--  be written; its voice ends its own player and no other, and leaves
--  nothing behind. Works in a new folder under the temporary folder.
--  It runs itself again as the other window (--claim FILE) and with
--  stand-ins for the player and for Piper (--voice).
with Ada.Calendar;          use Ada.Calendar;
with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Directories;       use Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;     use Ada.Strings.Fixed;
with Ada.Strings.Maps;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with GNAT.OS_Lib;           use GNAT.OS_Lib;
with Aeterna;
with Prose_Files;
with Safeguards;
with Save_Locks;            use Save_Locks;
with Stamps;
with Transcript_Markdown;
with Voice;

procedure Test_Files is
   Failures : Natural := 0;

   procedure Expect (Ok : Boolean; What : String) is
   begin
      Put_Line ((if Ok then "ok   " else "FAIL ") & What);
      if not Ok then
         Failures := Failures + 1;
      end if;
   end Expect;

   Dir : constant String :=
     Ada.Environment_Variables.Value ("TMPDIR", "/tmp") & "/test_files-"
     & Trim (Integer'Image (Pid_To_Integer (Current_Process_Id)), Ada.Strings.Left);

   procedure Put_File (Path, Contents : String) is
      F  : constant File_Descriptor := Create_File (Path, Binary);
      Ok : constant Boolean := Write (F, Contents'Address, Contents'Length) = Contents'Length;
   begin
      Close (F);
      if not Ok then
         raise Program_Error with "cannot write " & Path;
      end if;
   end Put_File;

   function File_Text (Path : String) return String is
      F : File_Type;
      R : Unbounded_String;
   begin
      Open (F, In_File, Path);
      while not End_Of_File (F) loop
         Append (R, Get_Line (F) & ASCII.LF);
      end loop;
      Close (F);
      return To_String (R);
   end File_Text;

   --  This program again; its exit status.
   function Again (First, Second : String) return Integer is
      Args : Argument_List := [new String'(First), new String'(Second)];
      Code : Integer;
   begin
      Code := Spawn (Full_Name (Command_Name), Args);
      for A of Args loop
         Free (A);
      end loop;
      return Code;
   end Again;

   ------------------------------------------------------------- its voice

   Player_Ran : constant String := "/player.pid";

   function State_Of (Pid : String) return Character is   --  '-' when there is none
   begin
      if not Exists ("/proc/" & Pid & "/stat") then
         return '-';
      end if;
      declare
         S : constant String := File_Text ("/proc/" & Pid & "/stat");
      begin
         return S (Index (S, ")", Ada.Strings.Backward) + 2);
      end;
   end State_Of;

   function Sound_Folder (Under : String) return String is
      S : Search_Type;
      I : Directory_Entry_Type;
      R : Unbounded_String;
   begin
      Start_Search (S, Under, "aeterna-voice-*");
      while More_Entries (S) loop
         Get_Next_Entry (S, I);
         R := To_Unbounded_String (Full_Name (I));
      end loop;
      End_Search (S);
      return To_String (R);
   end Sound_Folder;

   --  Speak, and the number of the player that then ran.
   function Player_For (Text : String) return String is
      Seen : constant String := Ada.Environment_Variables.Value ("TMPDIR") & Player_Ran;
   begin
      if Exists (Seen) then
         Delete_File (Seen);
      end if;
      Voice.Speak (Text);
      for I in 1 .. 200 loop
         delay 0.05;
         if Exists (Seen) and then Size (Seen) > 1 then
            return Trim (File_Text (Seen), Ada.Strings.Maps.To_Set (" " & ASCII.LF), Ada.Strings.Maps.To_Set (" " & ASCII.LF));
         end if;
      end loop;
      return "none";
   end Player_For;

   procedure Voice_Tests (Folder : String) is
      Here : constant String := Ada.Environment_Variables.Value ("TMPDIR");
      Ok   : Boolean;
   begin
      Put_File (Here & "/aeterna-voice-999999999-0.wav", "old");
      Voice.Start (Folder, Ok);
      Expect (Ok and then Voice.Can_Play, "the voice starts");
      declare
         First : constant String := Player_For ("One.");
      begin
         Expect (State_Of (First) in 'S' | 'R', "a reply is played");
         Expect (not Exists (Here & "/aeterna-voice-999999999-0.wav"), "a file an earlier crash left is removed");
         Expect (Sound_Folder (Here)'Length > 0
                 and then Exists (Sound_Folder (Here) & "/reply.wav"), "from a file in a folder of its own");
         declare
            Wav : constant String := File_Text (Sound_Folder (Here) & "/reply.wav");
            function At_Byte (I : Positive) return Natural is (Character'Pos (Wav (I)) + 256 * Character'Pos (Wav (I + 1)));
         begin
            --  22_050 samples a second from Piper, two bytes each.
            Expect (At_Byte (25) = 20_727 and then At_Byte (29) = 41_454, "a semitone deeper than Sam");
         end;
         Voice.Stop;
         Expect (State_Of (First) = '-', "Stop ends the player");
         Expect (not Exists (Sound_Folder (Here) & "/reply.wav"), "and removes the file");
      end;
      Put_File (Here & "/quick", "");   --  the stand-in now ends at once
      declare
         Done : constant String := Player_For ("Two.");
      begin
         delay 0.5;
         --  Finished, but not yet waited for: Linux keeps its number, so no
         --  other program can have it when Stop ends it.
         Expect (State_Of (Done) = 'Z', "a finished player's number stays its own until Stop");
         Voice.Stop;
         Expect (State_Of (Done) = '-', "and is given up then");
      end;
      --  Piper at work on a long one: a newer reply, Stop and leaving end it.
      Put_File (Here & "/slow", "");
      Voice.Speak ("A secret.");
      delay 0.5;
      declare
         Piper : constant String := Trim (File_Text (Here & "/piper.pid"), Ada.Strings.Maps.To_Set (" " & ASCII.LF),
                                          Ada.Strings.Maps.To_Set (" " & ASCII.LF));
         Seen  : constant Boolean := Index (File_Text ("/proc/" & Piper & "/cmdline"), "secret") > 0;
      begin
         Expect (State_Of (Piper) in 'S' | 'R' and then not Seen, "what it says is in no list of programs");
         Delete_File (Here & "/slow");
         Expect (Player_For ("Newer.") /= "none" and then State_Of (Piper) = '-', "a newer reply ends Piper on an older one");
         Put_File (Here & "/slow", "");
         Voice.Speak ("Another.");
         delay 0.5;
      end;
      declare
         Before : constant Time := Clock;
         Piper  : constant String := Trim (File_Text (Here & "/piper.pid"), Ada.Strings.Maps.To_Set (" " & ASCII.LF),
                                           Ada.Strings.Maps.To_Set (" " & ASCII.LF));
      begin
         Voice.Stop;
         delay 0.2;
         Expect (Clock - Before < 1.0 and then State_Of (Piper) = '-', "Stop ends Piper too");
      end;
      Voice.Speak ("Three. This one is cut off before it is made into sound.");
      Voice.Shut_Down;
      delay 1.0;
      Expect (Sound_Folder (Here) = "", "nothing is left behind after leaving");
   end Voice_Tests;

begin
   if Argument_Count = 2 and then Argument (1) = "--claim" then
      Set_Exit_Status (Exit_Status (Claim_Result'Pos (Claim (Argument (2)))));
      return;
   elsif Argument_Count = 2 and then Argument (1) = "--voice" then
      Voice_Tests (Argument (2));
      Set_Exit_Status (if Failures = 0 then Success else Failure);
      return;
   elsif Argument_Count = 1 and then Argument (1) = "--offline" then
      Set_Exit_Status (if Safeguards.Offline then Success else Failure);
      return;
   end if;
   Create_Directory (Dir);

   --  The safeguards (2026-12-25): never root; files only in the user's
   --  space, a way out by ".." or by a link refused; and the wall chat.sh
   --  puts up really leaves no network.
   declare
      Home : constant String := Ada.Environment_Variables.Value ("HOME", "");
      Own  : constant String := Ada.Environment_Variables.Value ("AETERNA_HOME", "");
   begin
      Expect (not Safeguards.As_Root, "not run as root");
      Expect (not Safeguards.In_Userspace ("/etc/passwd")
              and then not Safeguards.In_Userspace (Home & "/../../etc/passwd")
              and then not Safeguards.In_Userspace (Home & "x/notes.txt")
              and then Safeguards.In_Userspace (Home & "/notes-not-made-yet.txt"),
              "files only in the user's home");
      if Own'Length > 0 and then Exists (Own) then
         declare
            Link : constant String := Own & "/way-out";
            Ok   : Boolean;
            pragma Unreferenced (Ok);
         begin
            if not Exists (Link) then
               Ok := Spawn ("/bin/ln", [new String'("-s"), new String'("/etc"), new String'(Link)]) = 0;
            end if;
            Expect (Safeguards.In_Userspace (Own & "/kept.txt")
                    and then not Safeguards.In_Userspace (Link & "/passwd"),
                    "its own home is allowed, and a link out of it is refused");
         end;
      end if;
      if Locate_Exec_On_Path ("unshare") /= null then
         Expect (Spawn (Locate_Exec_On_Path ("unshare").all,
                        [new String'("--user"), new String'("--net"), new String'("--map-current-user"),
                         new String'(Full_Name (Command_Name)), new String'("--offline")]) = 0,
                 "inside chat.sh's wall there is no network");
      end if;
   end;

   --  Times.
   Expect (Stamps.Whole_Seconds (86_399.999) = 86_399 and then Stamps.Whole_Seconds (0.7) = 0
           and then Stamps.Whole_Seconds (59.5) = 59, "seconds are rounded down");
   declare
      Late : constant Time := Time_Of (2026, 12, 31, 86_399.996);
   begin
      Expect (Stamps.Exact_Time (Late) = "23:59:59" and then Stamps.File_Stamp (Late) = "2026-12-31-235959"
              and then Stamps.Precise (Late) = "2026-12-31 23:59:59.996", "just before midnight is not 24:00");
      Expect (Stamps.Precise (Late) > Stamps.Precise (Late - 0.01), "a later time is greater, within a second too");
      Expect (Stamps.Long_Date (Late) = "31 December 2026"
              and then Stamps.Long_Date (Time_Of (2027, 1, 5)) = "5 January 2027", "dates in words");
   end;

   --  Text files.
   declare
      Prose, Problem, Left_Out : Unbounded_String;
      Name : constant String := Dir & "/notes.txt";
      Line : constant String := "The harbour is old." & ASCII.LF;
   begin
      Put_File (Name, "# Notes" & ASCII.LF & "- *one*" & ASCII.CR & ASCII.LF & "- two." & ASCII.LF & ASCII.LF & "a_b _c_");
      Prose_Files.Read (Name, Prose, Problem, Left_Out);
      Expect (To_String (Prose) = "Notes. one. two. a_b c. " and then Length (Problem) = 0
              and then Length (Left_Out) = 0, "a short file is read whole");
      Put_File (Name, 20_000 * Line);
      Prose_Files.Read (Name, Prose, Problem, Left_Out);
      Expect (Length (Problem) = 0 and then Index (Left_Out, "only the first 256 KB of 391 KB") > 0
              and then Tail (Prose, 20) = "The harbour is old. ", "a long one is cut after a whole line, and that is said");
      Put_File (Name, 20_000 * "The harbour is old. ");
      Prose_Files.Read (Name, Prose, Problem, Left_Out);
      Expect (Length (Left_Out) > 0 and then Tail (Prose, 20) = "The harbour is old. ",
              "a long line is cut after a whole sentence");
      Put_File (Name, 13_107 * "The harbour is old. " & "abc.");   --  Max_Read bytes exactly
      Prose_Files.Read (Name, Prose, Problem, Left_Out);
      Expect (Size (Name) = Prose_Files.Max_Read and then Length (Left_Out) = 0, "one of the longest length is whole");
      Put_File (Name, "text" & ASCII.NUL);
      Prose_Files.Read (Name, Prose, Problem, Left_Out);
      Expect (To_String (Problem) = "is not a text file", "a file that is not text is refused");
      Put_File (Name, "");
      Prose_Files.Read (Name, Prose, Problem, Left_Out);
      Expect (To_String (Problem) = "has no text in it", "an empty one too");
   end;

   --  One window to a conversation.
   declare
      One : constant String := Dir & "/one.aeterna";
      Two : constant String := Dir & "/two.aeterna";
      function Other (Path : String) return Claim_Result is (Claim_Result'Val (Again ("--claim", Path)));
   begin
      Expect (Claim (One) = Claimed and then Claim (One) = Claimed, "a conversation is claimed");
      Expect (Other (One) = In_Use_Elsewhere, "another window cannot claim it");
      Expect (Other (Two) = Claimed, "but can claim a different one");
      Expect (Claim (Two) = Claimed, "a claim ends with its process");
      Release (One);
      Expect (Other (One) = Claimed and then Other (Two) = In_Use_Elsewhere, "one is given up, the other kept");
   end;

   --  The transcript.
   declare
      Folder : constant String := Dir & "/transcripts";
      Path   : constant String := Folder & "/talk.md";
   begin
      Create_Directory (Folder);
      Transcript_Markdown.Open (Path, "25 December 2026", "10:00");
      Transcript_Markdown.Add ("User", "10:01", "one");
      Expect (Index (File_Text (Path), "one") > 0 and then not Transcript_Markdown.Failing, "the transcript is written");
      Create_Directory (Path & ".tmp");   --  in the way of the next write
      Transcript_Markdown.Add ("User", "10:02", "two");
      Expect (Transcript_Markdown.Failing and then Index (File_Text (Path), "one") > 0,
              "a write that fails is known, and leaves the one before");
      Delete_Directory (Path & ".tmp");
      Transcript_Markdown.Add ("User", "10:03", "three");
      Expect (not Transcript_Markdown.Failing and then Index (File_Text (Path), "two") > 0
              and then Index (File_Text (Path), "three") > 0, "the next one writes everything");
   end;

   --  How the transcript is laid out.
   declare
      use Transcript_Markdown;
      LF   : constant Character := ASCII.LF;
      Path : constant String := Dir & "/transcripts/layout.md";
      function Has (Part : String) return Boolean is (Index (File_Text (Path), Part) > 0);
   begin
      Expect (Escape ("snake_case, A & B > C") = "snake_case, A & B > C", "only what could mean something is escaped");
      Expect (Escape ("2 * 3 = 2*3 <b> &amp; _x_ [a]") = "2 * 3 = 2\*3 \<b> \&amp; \_x\_ \[a\]", "and that is");
      Expect (Escape ("* no") = "\* no", "a star that starts a line cannot make a list");
      Expect (Escape ("> no") = "\> no" and then Escape ("# no") = "\# no" and then Escape ("1. no") = "1\. no",
              "a line's start cannot open a block");
      Open (Path, "25 December 2026", "11:00");
      Add ("", "11:00", "first note");
      Add ("", "11:00", "second note");
      Expect (Has ("> first note" & LF & ">" & LF & "> second note"), "notes in a row are one quotation");
      Add ("Joey", "11:01", "a line" & LF & "another" & LF & "- one" & LF & "- two" & LF & "after");
      Expect (Has ("#### Joey, 11:01"), "the speaker is named, in a heading");
      Expect (Has ("a line\" & LF & "another" & LF & LF & "- one" & LF & "- two" & LF & LF & "after"),
              "lines are kept, and list items are a list");
      Add_Code ("11:02", "> :why now" & LF & "Reply: yes");
      Expect (Has ("#### `:why now`, 11:02" & LF & LF & "```text" & LF & "Reply: yes" & LF & "```"),
              "a command is its heading, and the block holds what it printed");
      Close ("11:03");
      Expect (Has ("*Session ended at 11:03, 1 message.*") and then Messages = 1, "the end says how long it was");
      Add ("Joey", "11:04", "too late");
      Expect (not Has ("too late"), "nothing is written after the end");
   end;

   --  How the learner is doing, whatever its file says.
   Create_Directory (Dir & "/learned");
   declare
      use type Aeterna.Learning_Phase;
      function Read (Line : String) return Aeterna.Learning_State is
      begin
         Put_File (Dir & "/learned/learning.progress", Line);
         return Aeterna.Learning_Status (Dir);
      end Read;
      Back : constant Aeterna.Learning_State := Read ("done 1.0 -3600.0" & ASCII.LF);
      Huge : constant Aeterna.Learning_State := Read ("learning 7.0E+30 9.0E+30" & ASCII.LF);
   begin
      Expect (Back.Phase = Aeterna.Finished and then Back.Seconds = 0.0 and then Huge.Fraction = 1.0
              and then Huge.Seconds <= 1.0E6, "a learner's progress is shown within bounds");
      Expect (Read ("").Phase = Aeterna.Not_Learning and then Read ("learning x y").Phase = Aeterna.Not_Learning,
              "and a damaged file shows none");
   end;

   --  Its voice, in a process that finds a stand-in for the player first.
   --  (Piper and Sam are stand-ins too: no voice folder is needed.)
   if Argument_Count = 0 then
      declare
         Bin : constant String := Dir & "/bin";
         Ok  : Integer;
      begin
         Create_Directory (Bin);
         Put_File (Bin & "/aplay", "#!/bin/sh" & ASCII.LF & "echo $$ > """ & Dir & Player_Ran & """" & ASCII.LF
                   & "test -e """ & Dir & "/quick"" || exec sleep 30" & ASCII.LF);
         Set_Executable (Bin & "/aplay");
         --  A stand-in for Piper and its voice: it writes the sound file.
         Create_Directory (Dir & "/voice");
         Put_File (Dir & "/voice/en_US-sam-medium.onnx", "");
         Put_File (Dir & "/voice/en_US-sam-medium.onnx.json", "{}");
         Put_File (Bin & "/piper", "#!/bin/sh" & ASCII.LF & "said=$(cat)" & ASCII.LF
                   & "echo $$ > """ & Dir & "/piper.pid""" & ASCII.LF
                   & "test -e """ & Dir & "/slow"" && exec sleep 30" & ASCII.LF
                   & "while [ $# -gt 0 ]; do [ ""$1"" = -f ] && [ -n ""$said"" ] && printf '%b' '"
                   & "RIFF\0044\0000\0000\0000WAVEfmt \0020\0000\0000\0000\0001\0000\0001\0000"
                   & "\0042\0126\0000\0000\0104\0254\0000\0000\0002\0000\0020\0000data\0000\0000\0000\0000"
                   & "' > ""$2""; shift; done"
                   & ASCII.LF);   --  only when it was given the text
         Set_Executable (Bin & "/piper");
         Ada.Environment_Variables.Clear ("AETERNA_VOICE_PITCH");
         Ada.Environment_Variables.Set ("AETERNA_PIPER", Bin & "/piper");
         Ada.Environment_Variables.Set ("PATH", Bin & ":" & Ada.Environment_Variables.Value ("PATH"));
         Ada.Environment_Variables.Set ("TMPDIR", Dir);
         Ok := Again ("--voice", Dir & "/voice");
         Expect (Ok = 0, "its voice");
      end;
   end if;

   Delete_Tree (Dir);
   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Failures'Image & " FAILED");
   Set_Exit_Status (if Failures = 0 then Success else Failure);
end Test_Files;
