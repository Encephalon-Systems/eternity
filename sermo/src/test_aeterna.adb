--  Aeterna's rules: who she is, and which Sermo replies name the speaker.
with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;
with Aeterna;     use Aeterna;

procedure Test_Aeterna is
   Failures : Natural := 0;

   procedure Expect (Ok : Boolean; What : String) is
   begin
      Put_Line ((if Ok then "ok   " else "FAIL ") & What);
      if not Ok then
         Failures := Failures + 1;
      end if;
   end Expect;

   procedure Asks (Input, Want : String) is
   begin
      Expect (Identity_Reply (Input) = Want, "identity: """ & Input & """ -> """ & Want & """");
   end Asks;
begin
   Asks ("What's your name?", "I'm Aeterna.");
   Asks ("who are you", "I'm Aeterna.");
   Asks ("Hi, I'm Bo. What should I call you?", "I'm Aeterna. Nice to meet you.");
   Asks ("What are you called?", "I'm Aeterna.");
   Asks ("What can I call you?", "I'm Aeterna.");
   Asks ("WHAT IS YOUR NAME", "I'm Aeterna.");
   --  Not about her.
   Asks ("Do you know my name?", "");
   Asks ("What's the name of your dog?", "");
   Asks ("I'll call you later.", "");
   Asks ("I went hiking with my sister yesterday.", "");

   Expect (Names_Itself ("My name is John."), "names itself: My name is John.");
   Expect (Names_Itself ("Hi, I'm Sarah. It's nice to meet you."), "names itself: I'm Sarah");
   Expect (Names_Itself ("You can call me Jake."), "names itself: call me Jake");
   Expect (Names_Itself ("Hello there, I am Lily!"), "names itself: I am Lily");
   Expect (not Names_Itself ("I'm sorry to hear that."), "not naming: I'm sorry");
   Expect (not Names_Itself ("I'm Aeterna."), "not naming: I'm Aeterna (her own name)");
   Expect (not Names_Itself ("My name is Aeterna."), "not naming: My name is Aeterna");
   Expect (not Names_Itself ("That's great! What kind of music do you play?"), "not naming: an ordinary reply");
   Expect (not Names_Itself ("I'm just your friend."), "not naming: I'm just your friend");

   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Natural'Image (Failures) & " failed");
   Ada.Command_Line.Set_Exit_Status (if Failures = 0 then 0 else 1);
end Test_Aeterna;
