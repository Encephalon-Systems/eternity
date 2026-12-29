--  Aeterna: the Eternity Edition's assistant (Encephalon's is Lexi).
--
--  Its rules are Prolog (eternity/prolog/*.pl, run in-process by
--  ada-prolog), and they decide and word every reply. Intellectus, its
--  comprehension model, reads questions, and words some answers anew. In
--  order:
--
--  1. arithmetic, what it remembers of the user, its tastes, what it is
--     and what it can do, by rule;
--  2. a question Intellectus reads, answered by the rules from what the
--     reading names;
--  3. the is-a reasoner, then what it knows (the zoology pack and Lexi's
--     dictionary);
--  4. a PLAN built from the turn's own words that fits it, the plans
--     carrying most of the turn first, in the rules' own order
--     (Lexi's sermo_reply plans, without Sermo to rank them);
--  5. a plain reply to a social question; "I don't know" to a question
--     asking for information; else nothing.
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Aeterna is

   Name : constant String := "Aeterna";

   --  A rule broke off with a Prolog error: a fault in the rules, never the
   --  user's. The message names the rule and the error.
   Rule_Error : exception;

   --  Load its rules: unicode.pl, aeterna_data.pl and aeterna.pl from
   --  Prolog_Dir (eternity/prolog). Call once.
   procedure Start (Prolog_Dir : String);

   --  Intellectus, its comprehension model (chat/src/intellectus.ads): load
   --  its weights to make it read the user's questions. The rules answer what its
   --  reading names (aeterna_intellectus_rules.pl).
   procedure Load_Intellectus (Path : String);

   function Has_Intellectus return Boolean;

   --  What Intellectus has learned between sessions (aeterna_learn) is
   --  kept in Home/learned/intellectus.dsc, apart from the model, beside
   --  the fingerprint of the model it was learned on. Apply_Learned adds
   --  it to the model in memory, when it was learned on this model, in
   --  place of any it added before. Not while a reply is worked out.
   --  Whether learned/ holds an adapter trained on the model now loaded.
   function Learned_Fits (Home : String) return Boolean;

   procedure Apply_Learned (Home : String; Applied : out Boolean);
   function Learned_Applied return Boolean;

   --  Start aeterna_learn in the background on what the user has told it
   --  (aeterna_memory_lessons). Without Force, not when it has learned
   --  exactly these lessons already. With nothing told, the learned file
   --  is removed, so what was forgotten is unlearned too. One learner at a
   --  time: its process id is kept in Home/learned/learning.pid, and while
   --  it runs no other is started (Still_Learning).
   --  How a background learner is doing, from Home/learned/learning.progress
   --  (written by aeterna_learn) and whether its process still runs.
   type Learning_Phase is (Not_Learning, Preparing, Training, Finished, Stopped);
   type Learning_State is record
      Phase    : Learning_Phase := Not_Learning;
      Fraction : Float := 0.0;   --  of the whole run
      Seconds  : Float := 0.0;   --  since it started
   end record;
   function Learning_Status (Home : String) return Learning_State;

   --  Hear Text as something to remember (aeterna_memory_hear): its
   --  acknowledgement, or "" when it is not a fact it can keep.
   function Teach (Text : String) return String;

   --  Keep Text word for word, a sentence at a time (aeterna_memory_note):
   --  for what its rules cannot read as a fact, and for text files. Its
   --  acknowledgement, or "" when there was no sentence in it.
   function Keep_Text (Text : String) return String;

   type Learning_Start is (Learning_Started, Still_Learning, Nothing_To_Learn, Already_Learned, No_Model, Cannot_Start);
   function Learn_In_Background (Home : String; Force : Boolean) return Learning_Start;

   --  Unlearn it at once: end the learner, delete what it was given and
   --  what it made, and take what it added out of the model in memory. Not
   --  while a reply is worked out.
   procedure Forget_Learned (Home : String);

   --  What Intellectus made of the last question it read, or "".
   function Last_Reading return String;

   --  True when the last reply was Intellectus's retelling of the entry it
   --  was fetched from, in its own words: said only because it passed
   --  aeterna_retelling_ok/2 (no word, number or name the entry lacks, no
   --  list named in part). Otherwise the rules' wording was said.
   function Last_Retold return Boolean;

   --  How the last reply was come to, a line for each step: the rule that
   --  answered and its file, the entry or passage it came from, what
   --  Intellectus read, and whether its wording was said or refused (and
   --  what it was). "" when there was no reply.
   function Last_Evidence return String;

   --  What Aeterna thought before the last reply, a line for each step
   --  (aeterna_think.pl): every word of the turn looked up, then the words
   --  of what it found, and the facts read from them. "" when the turn had
   --  no word to think about, or the rules were off.
   function Last_Thoughts return String;

   --  How the last turn was read past its slips, to be shown: """whlae"" as
   --  ""whale""" (aeterna_typos.pl) or "that as ""What is a whale?"""
   --  (aeterna_grammar.pl). "" when it was answered as typed, or when only
   --  an apostrophe or the question mark was missing.
   function Last_Read_As return String;

   --  Seconds Intellectus has spent reading since the start, any reading
   --  still going on included; and the length of the last whole reading.
   --  May be called from any task.
   function Inference_Seconds return Duration;
   function Last_Inference return Duration;

   --  What it remembers of the user (aeterna_user.pl), for the save file:
   --  a name given as "My name is …" (Memory, kept across conversations) or
   --  in an introduction (Intro, this conversation's). "" when none.
   type Name_Kind is (Memory, Intro);
   function User_Name (Which : Name_Kind) return String;
   procedure Set_User_Name (Which : Name_Kind; Name : String);
   --  Forget the user: everything (the name and every fact told), or only
   --  this conversation's introduction.
   procedure Forget_User (Everything : Boolean);

   --  What the user told it (aeterna_memory.pl), for the save file: each
   --  fact as Subject, Relation, Value and its entry. Kept across
   --  conversations, as the name given as "My name is ..." is.
   type Fact is record
      Subject, Relation, Value, Said : Unbounded_String;
   end record;
   package Fact_Lists is new Ada.Containers.Vectors (Positive, Fact);
   function Facts return Fact_Lists.Vector;
   procedure Restore_Fact (F : Fact);

   --  The reply to a question about what it is, or "".
   function Identity_Reply (Input : String) return String;

   ------------------------------------------------------------- plans

   type Plan_Candidate is record
      Text  : Unbounded_String;
      Slots : Natural;   --  how many of its slots the turn filled
   end record;
   package Plan_Vectors is new Ada.Containers.Vectors (Positive, Plan_Candidate);

   --  Every plan built from the turn's words that fits it.
   function Candidates (Input : String) return Plan_Vectors.Vector;

   type Fit is record
      Fits : Boolean;
      Text : Unbounded_String;
   end record;
   package Fit_Vectors is new Ada.Containers.Vectors (Positive, Fit);

   --  Every template filled with every word of Input, and whether each
   --  fits (the oracle's "fit" lines).
   function Fit_Lines (Input : String) return Fit_Vectors.Vector;

   ---------------------------------------------------------- a turn

   --  The plans it would say, in order: the tier that carries the most of
   --  the turn, in the rules' own order.
   function Chosen (Input : String) return Plan_Vectors.Vector;

   --  By_Rounding: By_Calculation, and the value said was rounded.
   --  By_Document: from a text the user gave it (:read, :learn).
   type Reply_Kind is (By_Rule, By_Calculation, By_Rounding, By_Memory, By_Document, By_Intellectus, By_Reasoning, By_Thinking, By_Knowledge, By_Plan,
                       By_Model, Silent);

   --  With the rules off (:rules off), a turn is Intellectus alone: its
   --  reading of the turn, unchecked, and no rule, memory or guard runs
   --  (By_Model). A sentence the reading rules settle (an idiom, a figure
   --  of speech, a word's sense, who does what, whom a pronoun means) is
   --  read by rule first, By_Rule (aeterna_readings.pl), as it is with the
   --  rules on.
   --  "passage || question" gives it a passage to read. For
   --  testing the model; the rules are on at every start.
   procedure Set_Rules (On : Boolean);
   function Rules_On return Boolean;

   type Response is record
      Kind : Reply_Kind := Silent;
      Text : Unbounded_String;
   end record;

   --  What it is, else the first plan that fits (the plan machinery ported
   --  from Lexi's sermo_reply).
   function Respond (Input : String) return Response;

   --  What it says in a conversation (see the top of this file).
   --  Previous is its last reply, never said twice. Misses counts the
   --  questions it has admitted not knowing (start at 0).
   function Converse (Input, Previous : String; Misses : in out Natural) return Response;

   --  Where Converse is, for a progress display drawn by another task while
   --  it runs. Set only by Converse; read from any task.
   type Stage is (Idle, Thinking, Rules, Reading, Fetching, Reasoning, Done);
   function Current_Stage return Stage;
   procedure Set_Stage (S : Stage);
   function Stage_Label (S : Stage) return String is
     (case S is
        when Idle      => "Ready",
        when Thinking  => "Looking up the words and thinking",
        when Rules     => "Checking the rules",
        when Reading   => "Intellectus is reading the question",
        when Fetching  => "Fetching from the knowledge base",
        when Reasoning => "Reasoning over the taxonomy",
        when Done      => "Done");

end Aeterna;
