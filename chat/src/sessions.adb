with Ada.Containers.Vectors;
with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Exceptions;
with Ada.Strings.Fixed;
with Intellectus.Network;
with Prose_Files;
with Safeguards;
with Save_Locks;
with Small_Text;   use Small_Text;
with Stamps;
with Transcript_Markdown;
with Voice;

package body Sessions is

   use Ada.Calendar;
   use type Turn_Taking.Erasure;
   use type Turn_Taking.Reception;

   Turn     : Turn_Taking.State;
   Eternity : Unbounded_String;           --  the folder holding the Prolog

   package Said_Vectors is new Ada.Containers.Vectors (Positive, Said);
   Record_Log : Said_Vectors.Vector;
   package Event_Vectors is new Ada.Containers.Vectors (Positive, Event);
   Events   : Event_Vectors.Vector;

   Previous : Unbounded_String;           --  its last reply
   Misses   : Natural := 0;               --  questions it has admitted not knowing
   Status_Line : Unbounded_String := To_Unbounded_String ("Loading…");
   Asked_Since : Time := Clock;
   Leaving  : Boolean := False;
   --  Its voice speaks each reply while this is set (:voice).
   Voice_On : Boolean := False;
   To_Choose : Aeterna_Saves.Info_Vectors.Vector;   --  :load's list, newest first
   Bad_Files : Aeterna_Saves.Name_Vectors.Vector;   --  saves that could not be read, not yet told

   --  While a command runs, its notes are gathered here and written to the
   --  Markdown transcript as one code block (Flush_Command) rather than as
   --  blockquotes.
   Capturing     : Boolean := False;
   Captured      : Unbounded_String;
   Capture_Stamp : String (1 .. 5) := [others => ' '];

   --  The reply is worked out by Replier while the main loop keeps drawing
   --  (the progress bar, scrolling, typing ahead). Only Replier touches the
   --  model and the Prolog engine while Busy; Enter waits for it.
   type Outcome_Data is record
      R     : Aeterna.Response;
      Error : Unbounded_String;   --  what went wrong inside, or ""
   end record;

   protected Outcome is
      procedure Put (D : Outcome_Data);
      procedure Take (D : out Outcome_Data; Got : out Boolean);
   private
      Data  : Outcome_Data;
      Ready : Boolean := False;
   end Outcome;

   protected body Outcome is
      procedure Put (D : Outcome_Data) is
      begin
         Data := D;
         Ready := True;
      end Put;
      procedure Take (D : out Outcome_Data; Got : out Boolean) is
      begin
         Got := Ready;
         if Ready then
            D := Data;
            Ready := False;
         end if;
      end Take;
   end Outcome;

   task Replier with Storage_Size => 512 * 1024 * 1024 is
      entry Ask (Msg, Prev : String);
   end Replier;

   task body Replier is
      Msg, Prev : Unbounded_String;
   begin
      loop
         select
            accept Ask (Msg : String; Prev : String) do
               Replier.Msg := To_Unbounded_String (Msg);
               Replier.Prev := To_Unbounded_String (Prev);
            end Ask;
         or
            terminate;
         end select;
         declare
            D : Outcome_Data;
         begin
            D.R := Aeterna.Converse (To_String (Msg), To_String (Prev), Misses);
            Outcome.Put (D);
         exception
            when E : others =>
               D.R := (Aeterna.Silent, Null_Unbounded_String);
               D.Error := To_Unbounded_String
                 (if Ada.Exceptions.Exception_Message (E)'Length > 0 then Ada.Exceptions.Exception_Message (E)
                  else Ada.Exceptions.Exception_Name (E));
               Outcome.Put (D);
         end;
      end loop;
   end Replier;

   function Clock_Time return String is (Stamps.Exact_Time (Clock) (1 .. 5));   --  "23:05"

   --  The save file this conversation goes to (eternity/saves/<name>.aeterna),
   --  written after every entry. "" when saving is off.
   Saves_Dir    : Unbounded_String;
   Save_Path    : Unbounded_String;
   Save_Created : Unbounded_String;
   Save_Failed  : Boolean := False;
   --  What it remembers of the user, read from Prolog only when it is free
   --  (not while Replier works) and kept here for the file.
   Known_Memory, Known_Intro : Unbounded_String;
   Known_Facts : Aeterna.Fact_Lists.Vector;   --  as Known_Memory: read while it is not busy

   function Home return String is
     (Ada.Environment_Variables.Value ("AETERNA_HOME", To_String (Eternity)));

   --  The command being captured, written as a code block.
   procedure Flush_Command is
   begin
      if Capturing then
         Capturing := False;
         Transcript_Markdown.Add_Code (Capture_Stamp, To_String (Captured));
         Captured := Null_Unbounded_String;
      end if;
   end Flush_Command;

   procedure Save_Now is
      Data : Aeterna_Saves.Save_Data;
   begin
      --  Known with nowhere to save as well: :forget says how much goes.
      if not Turn.Busy then
         Known_Memory := To_Unbounded_String (Aeterna.User_Name (Aeterna.Memory));
         Known_Intro := To_Unbounded_String (Aeterna.User_Name (Aeterna.Intro));
         Known_Facts := Aeterna.Facts;
      end if;
      if Length (Save_Path) = 0 then
         return;
      end if;
      Data.Created := Save_Created;
      Data.Updated := To_Unbounded_String (Stamps.Precise (Clock));
      Data.Memory_Name := Known_Memory;
      Data.Intro_Name := Known_Intro;
      for F of Known_Facts loop
         Data.Facts.Append (Aeterna_Saves.Saved_Fact'(F.Subject, F.Relation, F.Value, F.Said));
      end loop;
      for E of Record_Log loop
         Data.Entries.Append (Aeterna_Saves.Saved_Entry'(To_Unbounded_String (E.Date),
                              To_Unbounded_String (Ada.Strings.Fixed.Trim (E.Stamp, Ada.Strings.Right)),
                              E.Tag, E.Body_Text, E.Evidence));
      end loop;
      Aeterna_Saves.Write (To_String (Save_Path), Data);
      Save_Failed := False;
   exception
      when others =>
         Save_Failed := True;   --  shown in the status band; the chat goes on
   end Save_Now;

   procedure Note (What : String);

   --  Said once when the transcript cannot be written, and again if that
   --  comes back after it could.
   Transcript_Told : Boolean := False;
   procedure Tell_Transcript is
   begin
      if not Transcript_Markdown.Failing then
         Transcript_Told := False;
      elsif not Transcript_Told then
         Transcript_Told := True;
         Note ("The Markdown transcript could not be written. What it held before is unharmed, "
               & "and the whole of it is tried again at every entry.");
      end if;
   end Tell_Transcript;

   procedure Add_Entry (Who, What, Evidence : String; Now : Time) is
   begin
      Record_Log.Append (Said'(Stamps.Exact_Time (Now), Stamps.Iso_Date (Now), To_Unbounded_String (Upper (Who)),
                               To_Unbounded_String (What), To_Unbounded_String (Evidence)));
   end Add_Entry;

   --  One entry of the record: "23:05  AETERNA  text".
   procedure Say (Who, What : String; Evidence : String := "") is
      Now : constant Time := Clock;
   begin
      Add_Entry (Who, What, Evidence, Now);
      Flush_Command;
      --  The user is named as Aeterna knows them: by the name they gave in
      --  this conversation, else the one it remembers, else "You".
      Transcript_Markdown.Add
        ((if Who /= "User" then Who
          elsif Length (Known_Intro) > 0 then To_String (Known_Intro)
          elsif Length (Known_Memory) > 0 then To_String (Known_Memory)
          else "You"),
         Stamps.Exact_Time (Now) (1 .. 5), What);
      Save_Now;
      Tell_Transcript;
   end Say;

   --  A line of the record that no one said: the session's own notes.
   procedure Note (What : String) is
      Now : constant Time := Clock;
   begin
      Add_Entry ("", What, "", Now);
      if Capturing then
         if Length (Captured) > 0 then
            Append (Captured, ASCII.LF);
         end if;
         Append (Captured, What);
      else
         Transcript_Markdown.Add ("", Stamps.Exact_Time (Now) (1 .. 5), What);
      end if;
      Save_Now;
      Tell_Transcript;
   end Note;

   function Last_Asked return Natural is
   begin
      for I in reverse Record_Log.First_Index .. Record_Log.Last_Index loop
         if To_String (Record_Log (I).Tag) = "USER" then
            return I;
         end if;
      end loop;
      return 0;
   end Last_Asked;

   --  Intellectus learning in the background (aeterna_learn): watched from
   --  :learn, or from start-up when a learner from the last session still
   --  runs. Its bar takes the status line while no reply is worked out.
   Watching    : Boolean := False;
   --  Something was told while Intellectus was still learning: learn again
   --  as soon as it is done.
   Learn_Again : Boolean := False;
   Learn_Is : Aeterna.Learning_State;

   --  Path is this window's to use. True as well where the file system
   --  cannot tell.
   function Claimed (Path : String) return Boolean is
      use type Save_Locks.Claim_Result;
   begin
      return Save_Locks.Claim (Path) /= Save_Locks.In_Use_Elsewhere;
   end Claimed;

   --  What it knew of the user in D, in place of what it knows now.
   procedure Remember (D : Aeterna_Saves.Save_Data; Introduction : Boolean) is
   begin
      Aeterna.Forget_User (Everything => True);
      if Length (D.Memory_Name) > 0 then
         Aeterna.Set_User_Name (Aeterna.Memory, To_String (D.Memory_Name));
      end if;
      if Introduction and then Length (D.Intro_Name) > 0 then
         Aeterna.Set_User_Name (Aeterna.Intro, To_String (D.Intro_Name));
      end if;
      for F of D.Facts loop
         begin
            Aeterna.Restore_Fact (Aeterna.Fact'(F.Subject, F.Relation, F.Value, F.Said));
         exception
            --  Only an old save, without a sum, can hold a damaged one.
            when others => Note ("One thing Aeterna remembered could not be read, and is lost: " & To_String (F.Said));
         end;
      end loop;
      Known_Facts := Aeterna.Facts;
   end Remember;

   --  Continue the conversation in Path: its record on screen, and what it
   --  remembered of the user then.
   procedure Load_Save (Path : String) is
      D   : Aeterna_Saves.Save_Data;
      Old : constant String := To_String (Save_Path);
   begin
      if not Claimed (Path) then
         Note ("The conversation " & Ada.Directories.Base_Name (Path)
               & " is open in another window, so it was not opened here.");
         return;
      end if;
      begin
         D := Aeterna_Saves.Read (Path);
      exception
         when Aeterna_Saves.Bad_Save =>
            if Path /= Old then
               Save_Locks.Release (Path);
            end if;
            raise;
      end;
      if Old'Length > 0 and then Old /= Path then
         Save_Locks.Release (Old);
      end if;
      --  From here until all of it is loaded nothing is saved: a note would
      --  be written with the new record to the old conversation's file.
      Save_Path := Null_Unbounded_String;
      Record_Log.Clear;
      Previous := Null_Unbounded_String;
      for E of D.Entries loop
         declare
            Tag   : constant String := To_String (E.Tag);
            Stamp : String (1 .. 8) := [others => ' '];
            Date  : String (1 .. 10) := [others => ' '];
            S     : constant String := To_String (E.Stamp);
            Dt    : constant String := To_String (E.Date);
         begin
            Stamp (1 .. Natural'Min (8, S'Length)) := S (S'First .. S'First + Natural'Min (8, S'Length) - 1);
            Date (1 .. Natural'Min (10, Dt'Length)) := Dt (Dt'First .. Dt'First + Natural'Min (10, Dt'Length) - 1);
            Record_Log.Append (Said'(Stamp, Date, E.Tag, E.Text, E.Source));
            if Tag = Upper (Aeterna.Name) then
               Previous := E.Text;
            end if;
         end;
      end loop;
      Remember (D, Introduction => True);
      Events.Append (Opened);
      Save_Path := To_Unbounded_String (Path);
      Save_Created := D.Created;
      --  What Intellectus learned must fit the model now loaded: if it was
      --  learned on another (or is missing), learn it again for this one.
      if Aeterna.Has_Intellectus and then not Aeterna.Learned_Fits (Home) and then not Watching then
         if Aeterna."=" (Aeterna.Learn_In_Background (Home, Force => False), Aeterna.Learning_Started) then
            Watching := True;
            Note ("What Intellectus learned from you was for another model, or is missing; "
                  & "it is learning it again for this one, in the background.");
         end if;
      end if;
      Misses := 0;
      declare
         Name : constant String := Ada.Directories.Base_Name (Path);
      begin
         Note ("Conversation " & Name & " loaded (last used " & Head (D.Updated, 16) & ")."
               & (if Length (D.Intro_Name) > 0 then " Aeterna knows you as " & To_String (D.Intro_Name) & "."
                  elsif Length (D.Memory_Name) > 0 then " Aeterna knows you as " & To_String (D.Memory_Name) & "."
                  else ""));
      end;
   end Load_Save;

   --  The saved conversations; the files that could not be read are named in
   --  the record, never passed over in silence. They are left as they are.
   function Listed return Aeterna_Saves.Info_Vectors.Vector is
      Found      : Aeterna_Saves.Info_Vectors.Vector;
      Unreadable : Aeterna_Saves.Name_Vectors.Vector;
   begin
      if Length (Saves_Dir) > 0 then
         Aeterna_Saves.List (To_String (Saves_Dir), Found, Unreadable);
      end if;
      for N of Unreadable loop
         Bad_Files.Append (N);
      end loop;
      return Found;
   end Listed;

   procedure Tell_Bad_Files is
   begin
      for N of Bad_Files loop
         Note ("The saved conversation " & To_String (N) & " is damaged or not a save file, "
               & "so it was not opened. The file has not been changed.");
      end loop;
      Bad_Files.Clear;
   end Tell_Bad_Files;

   --  A new conversation in its own save file. It keeps what it remembers
   --  ("My name is …"), and forgets this conversation's introduction.
   procedure New_Save (Greet : Boolean) is
      Now : constant Time := Clock;

      --  A file of its own, also when two begin in the same second.
      function Fresh_Path return String is
         Base : constant String := To_String (Saves_Dir) & "/conversation-" & Stamps.File_Stamp (Now);
      begin
         for N in 1 .. 99 loop
            declare
               Path : constant String :=
                 Base & (if N = 1 then "" else "-" & Trimmed (N)) & Aeterna_Saves.Extension;
            begin
               if Path /= To_String (Save_Path) and then not Ada.Directories.Exists (Path) and then Claimed (Path) then
                  return Path;
               end if;
            end;
         end loop;
         return "";
      end Fresh_Path;

      Path : constant String := (if Length (Saves_Dir) = 0 then "" else Fresh_Path);
   begin
      if Length (Save_Path) > 0 then
         Save_Locks.Release (To_String (Save_Path));
      end if;
      Record_Log.Clear;
      Previous := Null_Unbounded_String;
      Misses := 0;
      Events.Append (Begun);
      Aeterna.Forget_User (Everything => False);
      Save_Created := To_Unbounded_String (Stamps.Precise (Now));
      Save_Path := To_Unbounded_String (Path);
      if Greet then
         Note ("New conversation" & (if Length (Save_Path) > 0
               then ", saved as " & Ada.Directories.Base_Name (To_String (Save_Path)) else "") & ".");
         Say (Aeterna.Name, "Hello! I'm " & Aeterna.Name & ".");
      end if;
   end New_Save;

   --  Empty this conversation: the screen and its save file. The file keeps
   --  its name, and it keeps what it remembers of the user.
   procedure Clear_Conversation is
   begin
      Record_Log.Clear;
      Events.Append (Emptied);
      Previous := Null_Unbounded_String;
      Misses := 0;
      Note ("Conversation cleared.");
   end Clear_Conversation;

   --  What its Nth last reply rests on, as kept with it.
   procedure Why (Which : String) is
      N    : Natural := (if Which'Length in 1 .. 4 and then (for all C of Which => C in '0' .. '9')
                         then Natural'Value (Which) elsif Which'Length = 0 then 1 else 0);
      Back : constant Natural := N;   --  how many replies back
   begin
      if N = 0 then
         Note ("Say which reply by number: :why 1 is the last, :why 2 the one before it.");
         return;
      end if;
      for I in reverse Record_Log.First_Index .. Record_Log.Last_Index loop
         if Length (Record_Log (I).Evidence) > 0 then
            N := N - 1;
            if N = 0 then
               declare
                  --  A copy: Note adds to the record, which must not be
                  --  held open by a reference into it.
                  E : constant Said := Record_Log.Element (I);
               begin
                  Note ("Reply: " & To_String (E.Body_Text) & ASCII.LF & To_String (E.Evidence));
               end;
               return;
            end if;
         end if;
      end loop;
      Note (if Back = 1 then "No reply here has its source recorded yet."
            else "There are not that many replies with their source recorded.");
   end Why;

   --  What Word would erase.
   function Erases (Word : String) return Turn_Taking.Erasure is
     (if Word = ":clear" then Turn_Taking.This_Conversation
      elsif Word = ":forget" then Turn_Taking.What_It_Remembers
      else Turn_Taking.Nothing);

   --  One that erases asks first, unless it is what the user has Allowed.
   procedure Command (Line    : String;
                      Own     : not null access function (Word, Rest : String) return String;
                      Allowed : Turn_Taking.Erasure := Turn_Taking.Nothing)
   is
      Space : constant Natural := Ada.Strings.Fixed.Index (Line, " ");
      Word  : constant String := (if Space = 0 then Line else Line (Line'First .. Space - 1));
      Rest  : constant String :=
        (if Space = 0 then "" else Ada.Strings.Fixed.Trim (Line (Space + 1 .. Line'Last), Ada.Strings.Both));
   begin
      if Erases (Word) /= Allowed then
         Turn_Taking.Ask (Turn, Erases (Word));
         return;
      end if;
      Capture_Stamp := Clock_Time;
      Captured := Null_Unbounded_String;
      Capturing := True;
      Note ("> " & Line);
      if Word in ":load" | ":save" and then Length (Saves_Dir) = 0 then
         Note ("There is no saves folder to use, so conversations cannot be saved or loaded.");
      elsif Word = ":load" and then Rest'Length = 0 then
         To_Choose := Listed;
         Tell_Bad_Files;
         if To_Choose.Is_Empty then
            Note ("There are no saved conversations yet.");
         else
            Turn.Choosing := True;
         end if;
      elsif Word = ":load" then
         declare
            Path : constant String :=
              To_String (Saves_Dir) & "/" & Aeterna_Saves.Clean_Name (Rest) & Aeterna_Saves.Extension;
         begin
            if Ada.Directories.Exists (Path) then
               Load_Save (Path);
            else
               Note ("No saved conversation is called " & Rest & ". :load alone lists them.");
            end if;
         end;
      elsif Word = ":save" then
         declare
            Name : constant String := Aeterna_Saves.Clean_Name (Rest);
            Path : constant String := To_String (Saves_Dir) & "/" & Name & Aeterna_Saves.Extension;
         begin
            if Name'Length = 0 then
               Note ("Give it a name: :save <name> (letters, digits, - and _).");
            elsif Ada.Directories.Exists (Path) and then Path /= To_String (Save_Path) then
               Note ("A conversation is already called " & Name & ". Choose another name.");
            elsif not Claimed (Path) then
               Note ("Another window is using the name " & Name & ". Choose another name.");
            else
               declare
                  Old : constant String := To_String (Save_Path);
               begin
                  Save_Path := To_Unbounded_String (Path);
                  Save_Now;
                  if Save_Failed then
                     --  The old file is the only copy: it stays.
                     if Old /= Path then
                        Save_Locks.Release (Path);
                     end if;
                     Save_Path := To_Unbounded_String (Old);
                     Note ("It could not be saved as " & Name & ", so it keeps its old name.");
                  else
                     Note ("This conversation is now saved as " & Name & ".");
                     if Old'Length > 0 and then Old /= Path and then Ada.Directories.Exists (Old) then
                        Ada.Directories.Delete_File (Old);   --  moved, not copied
                     end if;
                     if Old'Length > 0 and then Old /= Path then
                        Save_Locks.Release (Old);
                     end if;
                  end if;
               end;
            end if;
         end;
      elsif Word = ":new" then
         New_Save (Greet => True);
      elsif Word = ":forget" then
         Aeterna.Forget_User (Everything => True);
         Aeterna.Forget_Learned (Home);
         Watching := False;
         Learn_Again := False;
         Note ("Aeterna has forgotten what you told it about yourself.");
      elsif Word = ":voice" then
         if Rest = "off" or else (Rest'Length = 0 and then Voice_On) then
            Voice_On := False;
            Voice.Stop;
            Note ("Aeterna's voice is off.");
         elsif Rest'Length > 0 and then Rest /= "on" then
            Note (":voice takes on or off.");
         else
            --  Sam's voice and Piper are in eternity/voice, beside the
            --  Prolog folder the launcher names (tools/get_voice.sh).
            declare
               Folder : constant String :=
                 To_String (Eternity) & "/voice";
               Ok     : Boolean := Voice.Ready;
            begin
               if not Ok then
                  Voice.Start (Folder, Ok);
               end if;
               if not Ok then
                  Note ("Aeterna's voice needs Piper and the Sam voice in " & Folder
                        & "; chat/tools/get_voice.sh fetches them.");
               elsif not Voice.Can_Play then
                  Note ("Aeterna's voice needs a sound player (aplay or paplay), and neither was found.");
               else
                  Voice_On := True;
                  Note ("Aeterna's voice is on. :voice turns it off.");
               end if;
            end;
         end if;
      elsif Word = ":read" or else (Word = ":learn" and then Rest'Length > 0 and then Prose_Files.Is_Text_File (Rest)) then
         if Rest'Length = 0 then
            Note (":read takes a text file: :read ~/notes.txt");
         elsif not Prose_Files.Is_Text_File (Rest) then
            Note ("There is no file " & Rest & ".");
         elsif not Safeguards.In_Userspace (Prose_Files.Path_Of (Rest)) then
            --  The safeguards: it works in the user's space and no other.
            Note ("Aeterna reads only files in your home folder.");
         else
            declare
               Prose, Problem, Left_Out : Unbounded_String;
            begin
               Prose_Files.Read (Rest, Prose, Problem, Left_Out);
               if Length (Problem) > 0 then
                  Note (Ada.Directories.Simple_Name (Prose_Files.Path_Of (Rest)) & " " & To_String (Problem) & ".");
               else
                  declare
                     Ack : constant String := Aeterna.Keep_Text (To_String (Prose));
                  begin
                     Note ("Aeterna has read " & Ada.Directories.Simple_Name (Prose_Files.Path_Of (Rest)) & ". "
                           & (if Ack'Length > 0 then Ack else "There was no sentence in it to keep."));
                     if Length (Left_Out) > 0 then
                        Note (To_String (Left_Out));
                     end if;
                     if Word = ":learn" and then Ack'Length > 0 then
                        case Aeterna.Learn_In_Background (Home, Force => True) is
                           when Aeterna.Learning_Started =>
                              Watching := True;
                              Note ("Intellectus is learning it in the background; the bar below shows how far it is.");
                           when Aeterna.Still_Learning =>
                              Watching := True;
                              Learn_Again := True;
                              Note ("Intellectus is still learning from the last time; it learns this as soon as it is done.");
                           when others =>
                              null;
                        end case;
                     end if;
                  end;
               end if;
            end;
         end if;
      elsif Word = ":learn" then
         declare
            Ack : constant String := (if Rest'Length > 0 then Aeterna.Teach (Rest) else "");
         begin
            if Rest'Length > 0 and then Ack'Length = 0 then
               Note ("Aeterna can't keep that as a fact. It takes sentences such as "
                     & """My dog is called Rex."", ""I live in Lisbon."", ""A quokka is a small wallaby."" "
                     & "or ""Intellectus is a language model."", with more about it after (""It ..."").");
            else
               if Ack'Length > 0 then
                  Note (Ack);
               end if;
               case Aeterna.Learn_In_Background (Home, Force => True) is
                  when Aeterna.Learning_Started =>
                     Watching := True;
                     Note ("Intellectus is learning what you told Aeterna, in the background on half the cores; "
                           & "the bar below shows how far it is, and Aeterna uses it as soon as it is done. "
                           & "It is kept in " & Home & "/learned, apart from the model.");
                  when Aeterna.Still_Learning =>
                     Watching := True;
                     Learn_Again := True;
                     Note ("Intellectus is still learning from the last time; it learns this as soon as it is done.");
                  when Aeterna.Nothing_To_Learn =>
                     Note ("You haven't told Aeterna anything for Intellectus to learn yet.");
                  when Aeterna.Already_Learned =>
                     Note ("Intellectus has already learned what you told Aeterna.");
                  when Aeterna.No_Model =>
                     Note ("Intellectus is off, so there is nothing to teach.");
                  when Aeterna.Cannot_Start =>
                     Note ("The learner (bin/aeterna_learn) could not be started.");
               end case;
            end if;
         end;
      elsif Word = ":rules" then
         if Rest'Length > 0 and then Rest /= "on" and then Rest /= "off" then
            Note (":rules takes on or off.");
         elsif Rest = "off" or else (Rest'Length = 0 and then Aeterna.Rules_On) then
            if not Aeterna.Has_Intellectus then
               Note ("Intellectus is not loaded, so the rules stay on.");
            else
               Aeterna.Set_Rules (False);
               Note ("Rules off: Intellectus answers alone, and nothing checks it. "
                     & "To give it a passage, write passage || question. :rules on brings Aeterna back.");
               Status_Line := To_Unbounded_String ("Rules off: Intellectus alone, unchecked");
            end if;
         else
            Aeterna.Set_Rules (True);
            Note ("Rules on: Aeterna answers again.");
            Status_Line := To_Unbounded_String ("Ready");
         end if;
      elsif Word = ":why" then
         Why (Rest);
      elsif Word = ":quit" or else Word = ":exit" then
         Leaving := True;
      elsif Word = ":clear" then
         Clear_Conversation;
      else
         declare
            Done : constant String := Own (Word, Rest);
         begin
            Note (if Done'Length > 0 then Done
                  else "There is no command " & Word & ". Type a colon to list them.");
         end;
      end if;
      Flush_Command;
   exception
      when Aeterna_Saves.Bad_Save =>
         Note ("That file is damaged, or not a conversation this version can read. It has not been changed.");
         Flush_Command;
      when E : others =>
         Note ("That did not work: "
               & (if Ada.Exceptions.Exception_Message (E)'Length > 0 then Ada.Exceptions.Exception_Message (E)
                  else Ada.Exceptions.Exception_Name (E)) & ".");
         Flush_Command;
   end Command;

   --  Start working out a reply; Finish_Answer says it when Replier is done.
   procedure Answer (Msg : String) is
   begin
      Say ("User", Msg);
      Events.Append (Asked);
      Turn.Busy := True;
      Asked_Since := Clock;
      Aeterna.Set_Stage (Aeterna.Rules);
      Replier.Ask (Msg, To_String (Previous));
   end Answer;

   --  One message or command, when it is its turn.
   procedure Run (Line : String; Own : not null access function (Word, Rest : String) return String) is
   begin
      if Line'Length > 1 and then Line (Line'First) = ':' then
         Command (Line, Own);
      else
         Answer (Line);
      end if;
   end Run;

   function Submit (Typed : String;
                    Own   : not null access function (Word, Rest : String) return String) return Boolean
   is
      Flat   : String := Typed;
      Result : Turn_Taking.Reception;
   begin
      --  Pasted lines are one message.
      for C of Flat loop
         if C = ASCII.LF then
            C := ' ';
         end if;
      end loop;
      declare
         --  Trimmed: a trailing space was kept in the save file.
         Msg : constant String := Ada.Strings.Fixed.Trim (Flat, Ada.Strings.Both);
      begin
         if Msg'Length = 0 then
            return True;
         elsif Msg'Length > Max_Message then
            return False;
         elsif Msg in ":quit" | ":exit" then
            Run (Msg, Own);   --  waits for nothing
            return True;
         end if;
         Turn_Taking.Receive (Turn, Msg, Result);
         if Result = Turn_Taking.Go then
            Run (Msg, Own);
         end if;
         return Result /= Turn_Taking.Refused;
      end;
   end Submit;

   function Take_Back return String is
      M   : Turn_Taking.Message;
      Got : Boolean;
   begin
      Turn_Taking.Take_Back (Turn, M, Got);
      return (if Got then Turn_Taking.Text_Of (M) else "");
   end Take_Back;

   function Asking return Turn_Taking.Erasure is (Turn.Asking);

   procedure Reply_To_Question (Yes : Boolean;
                                Own : not null access function (Word, Rest : String) return String)
   is
      Allowed : Turn_Taking.Erasure;
   begin
      Turn_Taking.Answer (Turn, Yes, Allowed);
      case Allowed is
         when Turn_Taking.Nothing             => null;
         when Turn_Taking.This_Conversation   => Command (":clear", Own, Allowed);
         when Turn_Taking.What_It_Remembers  => Command (":forget", Own, Allowed);
      end case;
   end Reply_To_Question;

   function Choosing return Boolean is (Turn.Choosing);
   function Choices return Aeterna_Saves.Info_Vectors.Vector is (To_Choose);

   procedure Choose (Which : Natural) is
   begin
      Turn.Choosing := False;
      if Which > 0 then
         Load_Save (To_String (To_Choose (Which).Path));
      end if;
   exception
      when Aeterna_Saves.Bad_Save =>
         Note ("That file is damaged, or not a conversation this version can read. It has not been changed.");
   end Choose;

   --  Where a reply's content came from. Who worded it is said apart: only
   --  By_Model is Intellectus's own say.
   function Source_Name (K : Aeterna.Reply_Kind) return String is
     (case K is
         when Aeterna.By_Rule        => "rule",
         when Aeterna.By_Calculation => "calculation, exact",
         when Aeterna.By_Rounding    => "calculation, rounded",
         when Aeterna.By_Memory      => "what you told Aeterna",
         when Aeterna.By_Document    => "document you gave Aeterna",
         when Aeterna.By_Intellectus => "knowledge base, question read by Intellectus",
         when Aeterna.By_Reasoning   => "reasoning over the taxonomy",
         when Aeterna.By_Thinking    => "thinking over the definitions",
         when Aeterna.By_Knowledge   => "knowledge base",
         when Aeterna.By_Plan        => "plan, from your words",
         when Aeterna.By_Model       => "language model alone, unchecked (rules off)",
         when Aeterna.Silent         => "none");

   procedure Finish_Answer (D : Outcome_Data) is
      R    : Aeterna.Response renames D.R;
      Secs : constant Float := Float (Clock - Asked_Since);
   begin
      Turn.Busy := False;
      Aeterna.Set_Stage (Aeterna.Idle);
      if Length (D.Error) > 0 then
         Note ("Something went wrong inside Aeterna on that one, so there is no reply. The fault is Aeterna's, not yours. "
               & "What broke: " & To_String (D.Error));
         Status_Line := To_Unbounded_String ("Source: none, an internal error");
         return;
      end if;
      case R.Kind is
         when Aeterna.Silent =>
            Note ("Aeterna has no reply to that. Try asking a question, or telling it a fact to remember.");
            Status_Line := To_Unbounded_String ("Source: none");
         when others =>
            declare
               By_Model : constant Boolean := Aeterna."=" (R.Kind, Aeterna.By_Model);
               Source   : constant String :=
                 "Source: " & Source_Name (R.Kind)
                 & (if Aeterna.Last_Retold then "  |  worded by Intellectus, checked" else "");
            begin
               if Aeterna.Last_Read_As'Length > 0 then
                  declare
                     Read_As : constant String := Aeterna.Last_Read_As;
                     --  A whole sentence has its own mark inside the quotes.
                     Marked  : constant Boolean :=
                       Read_As'Length > 1 and then Read_As (Read_As'Last - 1) in '.' | '?' | '!';
                  begin
                     Note ("Read " & Read_As & (if Marked then "" else "."));
                  end;
               end if;
               Say ((if By_Model then "Intellectus" else Aeterna.Name), To_String (R.Text),
                    Evidence => Source & ASCII.LF & Aeterna.Last_Evidence
                                & (if Aeterna.Last_Thoughts'Length = 0 then ""
                                   else ASCII.LF & "Thinking:" & ASCII.LF & Aeterna.Last_Thoughts));
               if Voice_On then
                  Voice.Speak (To_String (R.Text));
               end if;
               Previous := R.Text;
               Status_Line := To_Unbounded_String (Source & "  |  " & Fixed (Secs) & " s  |  :why");
            end;
      end case;
   end Finish_Answer;

   procedure Start (Prolog, Weights : String) is
      Weights_Problem         : Unbounded_String;   --  why Intellectus was not loaded, or ""
      No_Saves, No_Transcript : Unbounded_String;   --  why there are none, or ""
      Saved                   : Aeterna_Saves.Info_Vectors.Vector;   --  the newest first
   begin
      Eternity := To_Unbounded_String (Ada.Directories.Containing_Directory (Ada.Directories.Full_Name (Prolog)));
      Aeterna.Start (Prolog);
      if Weights'Length > 0 and then Ada.Directories.Exists (Weights) then
         begin
            Aeterna.Load_Intellectus (Weights);
         exception
            --  Damaged weights: it runs on its rules alone, and says why.
            when E : Intellectus.Network.Format_Error =>
               Weights_Problem := To_Unbounded_String (Ada.Exceptions.Exception_Message (E));
         end;
         declare
            Applied : Boolean;
         begin
            Aeterna.Apply_Learned (Home, Applied);
         end;
         --  A learner from the last session may still be at work.
         Learn_Is := Aeterna.Learning_Status (Home);
         Watching := Learn_Is.Phase in Aeterna.Preparing | Aeterna.Training;
      end if;
      --  The conversation is written as CommonMark beside the Prolog, in
      --  eternity/transcripts/, one file per session, after every entry.
      declare
         use Ada.Directories;
         Dir : constant String := Home & "/transcripts";

         --  Two windows can open in the same second.
         function Unused (Base, Extension : String) return String is
         begin
            for N in 2 .. 99 loop
               exit when not Exists (Base & Extension);
               if not Exists (Base & "-" & Trimmed (N) & Extension) then
                  return Base & "-" & Trimmed (N) & Extension;
               end if;
            end loop;
            return Base & Extension;
         end Unused;
      begin
         if not Exists (Dir) then
            Create_Path (Dir);
         end if;
         Transcript_Markdown.Open (Unused (Dir & "/eternity-" & Stamps.File_Stamp (Clock), ".md"), Stamps.Long_Date (Clock), Clock_Time);
      exception
         when E : others =>   --  no transcript; the conversation still works
            No_Transcript := To_Unbounded_String (Ada.Exceptions.Exception_Message (E));
      end;
      Note ("Session opened " & Stamps.Long_Date (Clock) & ". Intellectus: "
            & (if not Aeterna.Has_Intellectus then "off (no weights found)"
               elsif Aeterna.Learned_Applied then "on (it reads your questions, with what it learned from you)"
               else "on (it reads your questions)") & ".");
      --  The safeguards: chat.sh takes the network away before it starts.
      if not Safeguards.Offline then
         Note ("Warning: Aeterna is not walled off from the network. Start it with chat.sh, which takes it away.");
      end if;
      if Transcript_Markdown.Path'Length > 0 then
         Note ("This conversation is being written as Markdown to "
               & Ada.Directories.Simple_Name (Transcript_Markdown.Path) & " in the transcripts folder.");
      end if;
      --  Conversations are kept in eternity/saves. The most recent one is
      --  continued; with none, a new one begins.
      declare
         use Ada.Directories;
         Dir : constant String := Home & "/saves";
      begin
         if not Exists (Dir) then
            Create_Path (Dir);
         end if;
         Saves_Dir := To_Unbounded_String (Dir);
         Saved := Listed;
      exception
         when E : others =>   --  no saves; the conversation still works
            Saves_Dir := Null_Unbounded_String;
            No_Saves := To_Unbounded_String (Ada.Exceptions.Exception_Message (E));
      end;
      begin
         if Saved.Is_Empty then
            New_Save (Greet => False);
            Say (Aeterna.Name, "Hello! I'm " & Aeterna.Name & ".");
         elsif not Claimed (To_String (Saved.First_Element.Path)) then
            --  It keeps what it was told, as with :new; the other window has
            --  the conversation.
            begin
               Remember (Aeterna_Saves.Read (To_String (Saved.First_Element.Path)), Introduction => False);
            exception
               when Aeterna_Saves.Bad_Save => null;
            end;
            New_Save (Greet => False);
            Note ("The last conversation, " & To_String (Saved.First_Element.Name) & ", is open in another window. "
                  & "Two windows writing one conversation would undo each other, so this is a new one. "
                  & "Aeterna knows what you had told it until now.");
            Say (Aeterna.Name, "Hello! I'm " & Aeterna.Name & ".");
         else
            Load_Save (To_String (Saved.First_Element.Path));
            --  The session was announced above; this is only the hint.
            Note (":load picks another conversation, :new starts one; type a colon for the rest.");
         end if;
         --  Told here: opening a conversation clears the record above.
         Tell_Bad_Files;
         if Length (No_Saves) > 0 then
            Note ("The saves folder cannot be used (" & To_String (No_Saves)
                  & "), so nothing said here will be kept.");
         end if;
         if Length (No_Transcript) > 0 then
            Note ("The transcripts folder cannot be used (" & To_String (No_Transcript)
                  & "), so there is no Markdown transcript.");
         end if;
         if Length (Weights_Problem) > 0 then
            Note ("Intellectus is off, because its weights cannot be used: " & To_String (Weights_Problem)
                  & ". Aeterna answers by its rules alone.");
         end if;
      end;
      Status_Line := To_Unbounded_String ("Ready");
   end Start;

   procedure Step (Own : not null access function (Word, Rest : String) return String) is
      Msg : Turn_Taking.Message;
      Got : Boolean;
   begin
      if Turn.Busy then
         declare
            D   : Outcome_Data;
            Got : Boolean;
         begin
            Outcome.Take (D, Got);
            if Got then
               Finish_Answer (D);
            end if;
         end;
      end if;
      if Watching then
         Learn_Is := Aeterna.Learning_Status (Home);
         case Learn_Is.Phase is
            when Aeterna.Finished =>
               --  Not while a reply uses the model.
               if not Turn.Busy then
                  Watching := False;
                  declare
                     Applied : Boolean;
                     Mins    : constant Natural := Natural (Float'Ceiling (Learn_Is.Seconds / 60.0));
                  begin
                     Aeterna.Apply_Learned (Home, Applied);
                     if Applied then
                        Note ("✓ Intellectus has finished learning what you told Aeterna ("
                              & Trimmed (Mins) & " min); Aeterna uses it from now on.");
                        Status_Line := To_Unbounded_String ("✓ Intellectus learned what you told Aeterna");
                     else
                        Note ("Intellectus finished learning, but what it learned could not be read; "
                              & "see " & Home & "/learned/learning.log.");
                     end if;
                  end;
                  if Learn_Again then
                     Learn_Again := False;
                     if Aeterna."=" (Aeterna.Learn_In_Background (Home, Force => False), Aeterna.Learning_Started) then
                        Watching := True;
                        Note ("Intellectus is now learning what you told Aeterna while it was busy.");
                     end if;
                  end if;
               end if;
            when Aeterna.Stopped =>
               Watching := False;
               Learn_Again := False;   --  :learn takes all it was told
               Note ("Intellectus stopped learning before it finished; see " & Home
                     & "/learned/learning.log. :learn tries again.");
            when Aeterna.Not_Learning =>
               Watching := False;
            when Aeterna.Preparing | Aeterna.Training =>
               null;
         end case;
      end if;
      --  The next message in line.
      if not Leaving then
         Turn_Taking.Next (Turn, Msg, Got);
         if Got then
            Run (Turn_Taking.Text_Of (Msg), Own);
         end if;
      end if;
   end Step;

   procedure Shut_Up is
   begin
      Voice.Shut_Down;
   end Shut_Up;

   procedure Finish is
   begin
      Shut_Up;
      Flush_Command;
      Transcript_Markdown.Close (Stamps.Exact_Time (Clock) (1 .. 5));
      --  Intellectus learns what was told, between sessions.
      if not Turn.Busy then
         declare
            Started : constant Aeterna.Learning_Start := Aeterna.Learn_In_Background (Home, Force => False);
            pragma Unreferenced (Started);
         begin
            null;
         end;
      end if;
   end Finish;

   ------------------------------------------------------------- to be shown

   function By (E : Said) return Speaker is
     (if E.Tag = "USER" then User
      elsif E.Tag = Upper (Aeterna.Name) or else E.Tag = "INTELLECTUS" then Assistant
      else Session);

   function Quitting return Boolean is (Leaving);
   function Count return Natural is (Record_Log.Last_Index);
   function Item (N : Positive) return Said is (Record_Log (N));
   function Waiting return Natural is (Turn.Count);
   function Waiting_Message (N : Positive) return String is (Turn_Taking.Text_Of (Turn.Waiting (N)));

   procedure Next_Event (E : out Event; Got : out Boolean) is
   begin
      Got := not Events.Is_Empty;
      E := (if Got then Events.First_Element else Asked);
      if Got then
         Events.Delete_First;
      end if;
   end Next_Event;

   function Busy return Boolean is (Turn.Busy);
   function Asked_At return Time is (Asked_Since);
   function Status return String is (To_String (Status_Line));
   function Conversation return Keeping is
     (if Length (Saves_Dir) = 0 then No_Folder elsif Save_Failed then Not_Written else Kept);
   function Remembered return Natural is (Natural (Known_Facts.Length));
   function Learning return Boolean is
     (Watching and then Learn_Is.Phase in Aeterna.Preparing | Aeterna.Training);
   function Learning_State return Aeterna.Learning_State is (Learn_Is);

end Sessions;
