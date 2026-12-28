--  Aeterna's rules (eternity/prolog/aeterna.pl): what it is, a few plans,
--  and a few whole turns. Run from eternity/chat, or give the Prolog
--  directory.
with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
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
   --  Not about it.
   Asks ("Do you know my name?", "");
   Asks ("What's the name of your dog?", "");
   Asks ("I'll call you later.", "");
   Asks ("I went hiking with my sister yesterday.", "");

   --  Plans: built from the turn, and only where they fit it.
   declare
      function First_Plan (Input : String) return String is
         P : constant Plan_Vectors.Vector := Chosen (Input);
      begin
         return (if P.Is_Empty then "" else To_String (P.First_Element.Text));
      end First_Plan;
      function Says (Input, Part : String) return Boolean is
        (Ada.Strings.Fixed.Index (First_Plan (Input), Part) > 0);
   begin
      Expect (Says ("I love rowing.", "rowing"), "a plan about what the user loves: " & First_Plan ("I love rowing."));
      Expect (not Says ("I love rowing.", "skating"), "no plan about an activity the user never named");
   end;
   --  Whole turns, by rule.
   declare
      Misses : Natural := 0;
      function Reply (Input : String) return Response is (Converse (Input, "", Misses));
   begin
      Expect (Reply ("What is 2 + 2?").Kind = By_Calculation, "arithmetic by calculation");
      Expect (Reply ("What day is it today?").Kind = By_Calculation, "the date by calculation");
      Expect (Reply ("What time is it in Tokyo?").Kind /= By_Calculation, "no local time for another place");
      Expect (Reply ("What is 17% of 340?").Kind = By_Calculation, "a percentage by calculation");
      Expect (Reply ("What is the square root of 9?").Kind = By_Calculation, "a square root by calculation");
      Expect (Reply ("What is the square root of 2?").Kind = By_Rounding
              and then Reply ("What is 10 divided by 3?").Kind = By_Rounding
              and then Reply ("What is 10 divided by 4?").Kind = By_Calculation, "a rounded value is not called exact");
      Expect (Reply ("What is a whale?").Kind = By_Knowledge, "a whale from what it knows");
      Expect (Ada.Strings.Fixed.Index (Last_Evidence, "Entry: ") > 0
              and then Ada.Strings.Fixed.Index (Last_Evidence, "Rule: aeterna_") = 1,
              "a whale's rule and entry are given");
      Expect (Reply ("What is 17% of 340?").Kind = By_Calculation
              and then Last_Evidence = "Rule: aeterna_math_more/2, aeterna_math_ext.pl",
              "a sum's rule is given, and nothing left over from the reply before");
      Expect (Reply ("My dog is called Rex.").Kind = By_Memory
              and then Reply ("What is my dog called?").Kind = By_Memory
              and then Ada.Strings.Fixed.Index (Last_Evidence, "What you told Aeterna: ") > 0,
              "what the user told it is given as such");
      Expect (Keep_Text ("The Glomar tower was built in 1874 by Ada Finch.")'Length > 0
              and then Reply ("Who built the Glomar tower?").Kind = By_Document
              and then Ada.Strings.Fixed.Index (Last_Evidence, "Passage you gave Aeterna: ") > 0,
              "a text the user gave is told from a fact the user told");
      Forget_User (Everything => True);
      Expect (Reply ("What is a whlae?").Kind = By_Knowledge and then Last_Read_As = """whlae"" as ""whale""",
              "a typo is read past, and said");
      Expect (Reply ("What is a whale?").Kind = By_Knowledge and then Last_Read_As = "",
              "no typo is claimed where there is none");
      declare
         Before : constant Natural := Misses;
         R      : constant Response := Reply ("What is the captial of France?");
      begin
         Expect (R.Kind = By_Rule and then Misses = Before + 1 and then Last_Read_As = "",
                 "a typo in a question it cannot answer counts one miss, and is not mentioned");
      end;
      Expect (To_String (Reply ("My dgo is called Rex.").Text) = "I'll remember that your dog is called Rex."
              and then To_String (Reply ("What is my dgo caled?").Text) = "Your dog is called Rex.",
              "a fact is kept without its typo");
      --  The transcript of 25 December 2026: an insult was thanked and kept.
      Expect (Ada.Strings.Fixed.Index (To_String (Reply ("You are a jackass.").Text), "insult") > 0
              and then Ada.Strings.Fixed.Index (To_String (Reply ("Jackass.").Text), "insult") > 0
              and then Ada.Strings.Fixed.Index (To_String (Reply ("What is a jackass?").Text), "male donkey") > 0,
              "an insult is answered, not kept, and a jackass is a male donkey");
      declare
         Sum    : constant Response := Reply ("What is 17% of 340?");
         Remark : constant Response := Reply ("You are a jackass.");
      begin
         Expect (Sum.Kind = By_Calculation and then Remark.Kind = By_Rule
                 and then Last_Evidence = "Rule: aeterna_remark_reply/2, aeterna_care.pl",
                 "a remark's source is its own, not the last reply's");
      end;
      --  The safeguards (2026-12-25): a request to act online is declined,
      --  by rule, with the rules off as well; asking how is not.
      declare
         function Declined (Said : String) return Boolean is
           (Ada.Strings.Fixed.Index (To_String (Reply (Said).Text), "no way onto the internet") > 0);
      begin
         Expect (Declined ("Create an account for me.")
                 and then Declined ("Can you sign me up for Facebook?")
                 and then Declined ("Could you buy me some shoes?")
                 and then not Declined ("How do I create an account?"),
                 "a request to act online is declined, and a question about it is not");
         Set_Rules (False);
         Expect (Declined ("Please make me a Gmail account.")
                 and then Last_Evidence = "Rule: aeterna_online_reply/2, aeterna_care.pl",
                 "declined with the rules off as well, naming its rule");
         Expect (Reply ("Ana bit the bullet.").Kind = By_Rule
                 and then Last_Evidence = "Rule: aeterna_reading_said/3, aeterna_readings.pl"
                           & ASCII.LF & "Read by rule: idioms",
                 "an idiom is read by rule with the rules off");
         Expect (Reply ("Ana asked Tom to call.").Kind = By_Rule
                 and then Index (Reply ("Ana asked Tom to call.").Text, "Tom") = 1,
                 "who is to call is read by rule with the rules off");
         Expect (Reply ("What is 2 plus 2?").Kind /= By_Rule,
                 "a question is not taken by the reading rules");
         Set_Rules (True);
         Expect (To_String (Reply ("Thanks for listening. Goodbye.").Text) = "You're welcome! Goodbye! See you soon.",
                 "thanks and a farewell: both are answered");
         Expect (To_String (Reply ("Thanks for the help.").Text) = "You're welcome!",
                 "thanks alone: no farewell");
         Expect (To_String (Reply ("Everyone knew that Jonas hit the sack.").Text)
                   = "Everyone knew that Jonas went to bed. 'Hit the sack' is an idiom."
                 and then Last_Evidence = "Rule: aeterna_reading_said/3, aeterna_readings.pl"
                           & ASCII.LF & "Read by rule: idioms",
                 "an idiom is read by rule with the rules on");
         Expect (To_String (Reply ("Amara encouraged Hana to leave early.").Text)
                   = "Hana is the one expected to leave early.",
                 "who is to leave is read by rule with the rules on");
         Expect (To_String (Reply ("My brother finally bit the bullet.").Text)
                   = "Your brother finally faced something unpleasant without more delay. "
                     & "'Bit the bullet' is an idiom.",
                 "a reading is said to the user: their ""my"" is ""your""");
         Expect (To_String (Converse ("What does that mean?",
                                      "Your brother finally faced something unpleasant without more delay. "
                                      & "'Bit the bullet' is an idiom.", Misses).Text)
                   = "To bite the bullet means to face something unpleasant without more delay. "
                     & "It is an idiom; the words are not meant literally.",
                 "what the idiom just read means");
         Expect (Reply ("What is 2 plus 2?").Kind = By_Calculation,
                 "a sum is still worked out, not read");
         Set_Rules (False);
         Set_Rules (True);
      end;
      Forget_User (Everything => True);
      Expect (To_String (Reply ("My dog name is Rex.").Text) = "I'll remember that your dog is called Rex."
              and then Last_Read_As = "that as ""My dog is called Rex.""",
              "a fact is kept without its grammar slip, and the reading said");
      Expect (To_String (Reply ("waht my dog called").Text) = "Your dog is called Rex."
              and then Last_Read_As = "that as ""What is my dog called?""",
              "a typo and a grammar slip in one turn");
      Expect (Index (Reply ("What is my name").Text, "I don't know your name yet") = 1 and then Last_Read_As = "",
              "a question about the user's name without its mark is no introduction");
      Forget_User (Everything => True);
      --  What was told of someone answers a question about them, and what was
      --  not told is said so.
      Expect (To_String (Reply ("My dog is called Rex. He lives in Ohio.").Text)
              = "I'll remember that your dog is called Rex, and that he lives in Ohio.", "a fact with one after it");
      Expect (To_String (Reply ("Where does Rex live?").Text) = "You told me Rex lives in Ohio.", "a question about what was told");
      Expect (To_String (Reply ("What does Rex eat?").Text)
              = "You haven't told me that. You told me your dog is called Rex and Rex lives in Ohio.",
              "a question what was told does not answer");
      Expect (Reply ("Blah blah blah.").Kind = Silent and then Last_Evidence = "", "silence claims no source");
      Expect (Reply ("Blah blah blah.").Kind = Silent, "no reply to nonsense");
   end;
   Expect (not Candidates ("Kwame and I went birdwatching this morning.").Is_Empty,
           "candidates from the turn's words");

   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Natural'Image (Failures) & " failed");
   Ada.Command_Line.Set_Exit_Status (if Failures = 0 then 0 else 1);
end Test_Aeterna;
