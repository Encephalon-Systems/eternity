--  Whole conversations with the core (Sessions), and no terminal: replies,
--  messages waiting, commands that ask first, saving, loading and choosing,
--  the front end's own commands, and what it is told. In a new folder
--  under the temporary folder. Run from eternity/chat, or give the Prolog
--  directory.
with Ada.Calendar;          use Ada.Calendar;
with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Directories;       use Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;     use Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Aeterna_Saves;
with GNAT.OS_Lib;
with Sessions;              use Sessions;
with Turn_Taking;           use Turn_Taking;

procedure Test_Sessions is
   Failures : Natural := 0;

   procedure Expect (Ok : Boolean; What : String) is
   begin
      Put_Line ((if Ok then "ok   " else "FAIL ") & What);
      if not Ok then
         Failures := Failures + 1;
      end if;
   end Expect;

   Dir : constant String :=
     Ada.Environment_Variables.Value ("TMPDIR", "/tmp") & "/test_sessions-"
     & Trim (Integer'Image (GNAT.OS_Lib.Pid_To_Integer (GNAT.OS_Lib.Current_Process_Id)), Ada.Strings.Left);

   --  This front end has one command of its own.
   function Own (Word, Rest : String) return String is
     (if Word = ":wave" then "Waved" & (if Rest'Length > 0 then " at " & Rest else "") & "." else "");

   --  Step until it has answered all there is.
   procedure Settle is
      End_By : constant Time := Clock + 60.0;
   begin
      loop
         Step (Own'Access);
         exit when not Sessions.Busy and then (Sessions.Waiting = 0 or else Asking /= Nothing or else Sessions.Choosing);
         if Clock > End_By then
            Expect (False, "it answers within a minute");
            return;
         end if;
         delay 0.01;
      end loop;
   end Settle;

   procedure Enter (S : String) is
   begin
      if not Submit (S, Own'Access) then
         Expect (False, "taken: " & S);
      end if;
      Settle;
   end Enter;

   function Last return String is (To_String (Item (Sessions.Count).Body_Text));

   --  How many entries hold Part.
   function Times_Said (Part : String) return Natural is
      N : Natural := 0;
   begin
      for I in 1 .. Sessions.Count loop
         N := N + (if Index (Item (I).Body_Text, Part) > 0 then 1 else 0);
      end loop;
      return N;
   end Times_Said;

   function Where_Said (Part : String) return Natural is
   begin
      for I in 1 .. Sessions.Count loop
         if Index (Item (I).Body_Text, Part) > 0 then
            return I;
         end if;
      end loop;
      return 0;
   end Where_Said;

   --  The events since the last call, by their first letters: A, B, O, E.
   function Happened return String is
      E   : Event;
      Got : Boolean;
      R   : Unbounded_String;
   begin
      loop
         Next_Event (E, Got);
         exit when not Got;
         Append (R, Event'Image (E) (1));
      end loop;
      return To_String (R);
   end Happened;

   function Save (Name : String) return Aeterna_Saves.Save_Data is
     (Aeterna_Saves.Read (Dir & "/saves/" & Name & Aeterna_Saves.Extension));

   function Holds (Name, Part : String) return Boolean is
     (for some E of Save (Name).Entries => Index (E.Text, Part) > 0);

   Taken : Boolean;
begin
   Create_Directory (Dir);
   Ada.Environment_Variables.Set ("AETERNA_HOME", Dir);
   Start ((if Argument_Count > 0 then Argument (1) else "../prolog"), "");
   Expect (Sessions.Count > 0 and then By (Item (Sessions.Count)) = Assistant and then Last = "Hello! I'm Aeterna.",
           "it says hello");
   Expect (Happened = "B" and then Conversation = Kept and then not Quitting and then not Learning,
           "a new conversation, kept");

   --  A reply.
   Enter ("  What is 2 plus" & ASCII.LF & "2?  ");
   Expect (Last_Asked > 0 and then Item (Last_Asked).Body_Text = "What is 2 plus 2?" and then By (Item (Last_Asked)) = User,
           "what was entered, on one line and trimmed");
   Expect (Index (Last, "2 + 2 = 4") > 0 and then By (Item (Sessions.Count)) = Assistant
           and then Index (Item (Sessions.Count).Evidence, "Source: calculation") = 1, "its reply, and what it rests on");
   Expect (Happened = "A", "the front end is told a message went to it");
   Enter ("   ");
   Expect (Happened = "" and then Index (Last, "2 + 2 = 4") > 0, "nothing entered is nothing said");
   Expect (not Submit ([1 .. Sessions.Max_Message + 1 => 'x'], Own'Access) and then Times_Said ("xxxx") = 0,
           "one too long is not taken");

   --  In line. No Step between: it cannot have been heard yet.
   Taken := Submit ("What is 3 plus 3?", Own'Access) and then Submit ("What is 4 plus 4?", Own'Access)
     and then Submit (":wave", Own'Access) and then Submit ("What is 5 plus 5?", Own'Access)
     and then Submit ("What is 6 plus 6?", Own'Access);
   Expect (Taken and then Sessions.Busy and then Sessions.Waiting = 4 and then Waiting_Message (1) = "What is 4 plus 4?",
           "messages wait while it answers");
   Expect (Take_Back = "What is 6 plus 6?" and then Sessions.Waiting = 3, "the last can be taken back");
   Settle;
   declare
      A : constant Natural := Where_Said ("3 + 3 = 6");
      B : constant Natural := Where_Said ("4 + 4 = 8");
      C : constant Natural := Where_Said ("Waved.");
      D : constant Natural := Where_Said ("5 + 5 = 10");
   begin
      Expect (0 < A and then A < B and then B < C and then C < D, "each has its turn, in order, commands too");
      Expect (Times_Said ("6 plus 6") = 0 and then Take_Back = "", "and what was taken back is not said");
   end;
   Taken := Submit ("What is 7 plus 7?", Own'Access);
   for I in 1 .. Most_Waiting loop
      Taken := Taken and then Submit (":wave", Own'Access);
   end loop;
   Expect (Taken and then not Submit ("One more", Own'Access) and then Sessions.Waiting = Most_Waiting,
           "a full line takes no more, and says so");
   for I in 1 .. Most_Waiting loop
      Taken := Taken and then Take_Back = ":wave";
   end loop;
   Settle;
   Expect (Taken and then Times_Said ("7 + 7 = 14") = 1, "and loses nothing");

   --  Commands.
   Enter (":wave the flag");
   Expect (Last = "Waved at the flag.", "the front end's own command");
   Enter (":nonsense");
   Expect (Index (Last, "There is no command :nonsense") = 1, "one that no one has");
   Enter (":why");
   Expect (Index (Last, "Source: calculation") > 0, ":why");
   Enter ("My dog is called Rex.");
   Expect (Remembered = 1, "it keeps a fact");
   Enter (":save first");
   Expect (Holds ("first", "My dog is called Rex.") and then Natural (Save ("first").Facts.Length) = 1, ":save");

   --  Asked before anything is erased.
   Enter (":forget everything");
   Expect (Asking = What_It_Remembers and then Remembered = 1, ":forget asks, and has not begun");
   Taken := Submit ("What is my dog called?", Own'Access);
   Step (Own'Access);
   Expect (Taken and then Sessions.Waiting = 1 and then not Sessions.Busy, "a message waits for the answer");
   Reply_To_Question (False, Own'Access);
   Settle;
   Expect (Asking = Nothing and then Remembered = 1 and then Last = "Your dog is called Rex.", "No keeps everything");
   Enter (":clear");
   Expect (Asking = This_Conversation and then Times_Said ("Rex") > 0, ":clear asks");
   Reply_To_Question (True, Own'Access);
   Expect (Times_Said ("Rex") = 0 and then not Holds ("first", "Rex") and then Remembered = 1,
           "Yes clears the conversation, and not what it remembers");
   Reply_To_Question (True, Own'Access);
   Expect (Remembered = 1, "an answer to no question does nothing");
   declare
      Told : constant String := Happened;
   begin
      Expect (Told (Told'Last) = 'E', "the front end is told it is empty");
   end;
   Enter (":forget");
   Reply_To_Question (True, Own'Access);
   Enter ("What is my dog called?");
   Expect (Remembered = 0 and then Index (Last, "You haven't told me") > 0, "Yes forgets");

   --  Another conversation.
   Enter ("My cat is called Tom.");
   Enter (":new");
   Enter ("My brother is called Sam.");
   Enter (":save second");
   Enter (":load");
   Expect (Sessions.Choosing and then Natural (Choices.Length) = 2 and then Choices.First_Element.Name = "second",
           ":load has the conversations to choose from, newest first");
   Choose (0);
   Expect (not Sessions.Choosing and then Times_Said ("brother") > 0, "none of them");
   Enter (":load");
   Expect (Happened'Length > 0, "what happened is told once");
   Choose (2);
   Expect (Times_Said ("Tom") > 0 and then Times_Said ("brother") = 0 and then Index (Last, "Conversation first loaded") = 1
           and then Happened = "O", "one of them");
   Expect (Holds ("second", "brother") and then not Holds ("second", "Tom") and then not Holds ("first", "brother"),
           "and each file keeps its own");
   Enter (":load nowhere");
   Expect (Index (Last, "No saved conversation is called nowhere") = 1, "one that is not there");

   --  Leaving waits for nothing.
   Taken := Submit ("What is 8 plus 8?", Own'Access) and then Submit (":quit", Own'Access);
   Expect (Taken and then Quitting, ":quit is not kept waiting");
   while Sessions.Busy loop
      Step (Own'Access);
      delay 0.01;
   end loop;
   Finish;

   Delete_Tree (Dir);
   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Failures'Image & " FAILED");
   Set_Exit_Status (if Failures = 0 then Success else Failure);
end Test_Sessions;
