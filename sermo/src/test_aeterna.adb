--  Aeterna's rules (eternity/prolog/aeterna.pl): who she is, which Sermo
--  replies name their speaker, and a few plans. Run from eternity/sermo,
--  or give the Prolog directory.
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
   Start (if Ada.Command_Line.Argument_Count > 0 then Ada.Command_Line.Argument (1) else "../prolog");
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

   --  Plans: built from the turn, and only where they fit it.
   Expect (Plan_Said ("I love rowing.", "What do you like about rowing?") = "What do you like about rowing?",
           "plan fits: liking rowing");
   Expect (Plan_Said ("I love rowing.", "What do you like about skating?") = "",
           "plan unfit: an activity the user never named");
   Expect (Plan_Said ("I don't like rowing.", "What do you like about rowing?") = "",
           "plan unfit: enthusiasm for a dislike");
   Expect (Plan_Of ("Why did you do that?") = "", "not a plan");
   Expect (not Free_Fits ("I baked bread for the first time.", "Why did you do that?"),
           "free text: never a challenge");
   Expect (Free_Fits ("I failed my maths test.", "I'm sorry to hear that. What happened?"),
           "free text: sympathy for trouble");
   --  Asking to go on engages any turn; a greeting answers a greeting.
   --  (Lexi's own guard test has the same cases.)
   Expect (Free_Fits ("I tried rowing today.", "What happened?"), "go on: what happened");
   Expect (Free_Fits ("We visited the museum.", "Oh, cool. What did you see?"), "go on: after a reaction");
   Expect (Free_Fits ("Hey, I need to talk to you about something.", "What's up?"), "go on: what's up");
   Expect (not Free_Fits ("I won the race!", "What's wrong?"), "go on: never presumes trouble");
   Expect (not Free_Fits ("I went rowing with Ada today.", "Why?"), "go on: not on the list");
   Expect (not Free_Fits ("I tried rowing today.", "What happened? What did you see?"), "go on: one question");
   Expect (not Free_Fits ("I tried rowing today.", "What happened to your boat?"), "go on: a word of its own");
   Expect (not Free_Fits ("My cat keeps waking me up at night.", "How are you?"), "still a guess: how are you");
   Expect (not Free_Fits ("I'm learning to play the piano.", "What do you like?"), "still a guess: what do you like");
   Expect (not Free_Fits ("I tried rowing today.", "Oh, I see. What happened?"), "go on: a reaction with a claim");
   Expect (Free_Fits ("Hey, I'm home from work.", "Hey! How was your day?"), "greeting answers a greeting");
   Expect (not Free_Fits ("I'm home from work.", "Hey! How was your day?"), "greeting out of nowhere");
   Expect (not Candidates ("Kwame and I went birdwatching this morning.").Is_Empty,
           "candidates from the turn's words");

   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Natural'Image (Failures) & " failed");
   Ada.Command_Line.Set_Exit_Status (if Failures = 0 then 0 else 1);
end Test_Aeterna;
