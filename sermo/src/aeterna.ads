--  Aeterna: the Eternity Edition's assistant (Encephalon's is Lexi).
--
--  Her rules are Prolog (eternity/prolog/aeterna.pl, run in-process by
--  ada-prolog); her voice is Sermo (Sermo.Models). As in Lexi, the rules
--  decide and Sermo proposes:
--
--  1. who she is is answered by rule (Sermo was never taught a name);
--  2. else the PLANS that fit the turn, built from its own words, are
--     scored by Sermo, the plans carrying most of the turn first, and the
--     likeliest above its floor is said (sermo_reply::chosen_plans);
--  3. else Sermo's own replies, best first: a reply that reads back as a
--     plan is said if that plan fits; free text only past every guard;
--  4. else nothing (in Lexi the rules' reply would stand).
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Sermo.Models;          use Sermo.Models;

package Aeterna is

   Name : constant String := "Aeterna";

   --  Load her rules: unicode.pl, aeterna_data.pl and aeterna.pl from
   --  Prolog_Dir (eternity/prolog). Call once.
   procedure Start (Prolog_Dir : String);

   --  Intellectus, her comprehension model (eternity/sermo/src/intellectus.ads):
   --  load its weights to make it her first resort for questions. It reads
   --  the question; her rules fetch the facts it names (aeterna_intellectus_rules.pl);
   --  it words the answer from them, and the rules judge that answer.
   procedure Load_Intellectus (Path : String);

   --  Without Sermo (no weights loaded): every choice Sermo makes falls to
   --  the rules. The first wording of a fact, the first plan of the tier
   --  that carries the most of the turn, and no free text. Intellectus and
   --  the reasoner answer as before. The Model passed to Converse is then
   --  never read.
   procedure Set_Sermo (On : Boolean);   --  after Start
   function Has_Sermo return Boolean;
   function Has_Intellectus return Boolean;
   --  What Intellectus made of the last question it read, or "".
   function Last_Reading return String;

   --  What she remembers of the user (aeterna_user.pl), for the save file:
   --  a name given as "My name is …" (Memory, kept across conversations) or
   --  in an introduction (Intro, this conversation's). "" when none.
   type Name_Kind is (Memory, Intro);
   function User_Name (Which : Name_Kind) return String;
   procedure Set_User_Name (Which : Name_Kind; Name : String);
   --  Forget the user: everything, or only this conversation's introduction.
   procedure Forget_User (Everything : Boolean);

   --  The reply to a question about who she is, or "".
   function Identity_Reply (Input : String) return String;

   --  Whether a reply gives its speaker a name other than hers.
   function Names_Itself (Reply : String) return Boolean;

   ------------------------------------------------------------- plans

   type Plan_Candidate is record
      Text  : Unbounded_String;
      Slots : Natural;   --  how many of its slots the turn filled
   end record;
   package Plan_Vectors is new Ada.Containers.Vectors (Positive, Plan_Candidate);

   --  Every plan built from the turn's words that fits it.
   function Candidates (Input : String) return Plan_Vectors.Vector;

   --  The text the plan Reply reads back as, or "" if it is no plan.
   function Plan_Of (Reply : String) return String;

   --  The text to say for Reply if it is a plan that fits Input, or "".
   function Plan_Said (Input, Reply : String) return String;

   --  Whether Sermo's own words Reply may be said after Input.
   function Free_Fits (Input, Reply : String) return Boolean;

   --  Whether Reply passes Lexi's guards on the words alone (Free_Fits
   --  adds the stand-in for the engine's reading).
   function Free_Guard (Input, Reply : String) return Boolean;

   --  How Sermo's own words are guarded (AETERNA_GUARDS: on, targeted, off).
   --    Full      Lexi's guards: no answer to any question, no other name for
   --              herself, and Free_Fits. Every unanswered question gets
   --              "I don't know". The oracle's default, which is Lexi's.
   --    Targeted  Full for statements. A SOCIAL question ("How are you?")
   --              Sermo may answer, past aeterna_social_fits/2; an
   --              INFORMATION question nothing answered gets "I don't know";
   --              any other question (a request, an offer) no reply. The
   --              chat's default.
   --    Off       The first of Sermo's replies above FLOOR, unchecked.
   --  In every mode she never says her previous reply again, and her rules,
   --  plans and knowledge come first.
   type Guard_Mode is (Full, Targeted, Off);
   Guards : Guard_Mode := Full;

   --  The first guard that refuses Reply, or "".
   function Free_Refusal (Input, Reply : String) return String;

   type Fit is record
      Fits : Boolean;
      Text : Unbounded_String;
   end record;
   package Fit_Vectors is new Ada.Containers.Vectors (Positive, Fit);

   --  Every template filled with every word of Input, and whether each
   --  fits (the oracle's "fit" lines).
   function Fit_Lines (Input : String) return Fit_Vectors.Vector;

   ---------------------------------------------------------- a turn

   PLAN_FLOOR  : constant Float := -2.5;    --  sermo_reply::PLAN_FLOOR
   SLOT_CREDIT : constant Float := 1.25;    --  sermo_reply::SLOT_CREDIT
   FLOOR       : constant Float := -1.6;    --  sermo_reply::FLOOR
   WIDTH       : constant := 4;
   MAX_TOKENS  : constant := 32;

   type Scored is record
      Text  : Unbounded_String;
      Score : Float;
   end record;
   package Scored_Vectors is new Ada.Containers.Vectors (Positive, Scored);

   --  The plans she would say, best first (sermo_reply::chosen_plans).
   function Chosen (M : Model; Input, Previous : String) return Scored_Vectors.Vector;

   type Reply_Kind is (By_Rule, By_Calculation, By_Memory, By_Intellectus, By_Reasoning, By_Knowledge, By_Plan, By_Sermo, Silent);

   type Response is record
      Kind  : Reply_Kind := Silent;
      Text  : Unbounded_String;
      Score : Float := 0.0;
   end record;

   --  The plan machinery ported from Lexi (sermo_reply), as the parity
   --  test compares it.
   function Respond (M : Model; Input, Previous : String) return Response;

   --  What she says in a conversation: Respond, with aeterna_ext.pl's rules
   --  around it. Who she is and what she can do, by rule; what she knows
   --  (aeterna_knowledge.pl), worded by Sermo choosing among rule-written
   --  wordings of the same facts; then Respond; and a question that nothing
   --  answered is admitted. Misses counts those admissions (start at 0).
   function Converse
     (M : Model; Input, Previous : String; Misses : in out Natural) return Response;

   --  Where Converse is, for a progress display drawn by another task while
   --  it runs. Set only by Converse; read from any task.
   type Stage is (Idle, Rules, Reading, Fetching, Reasoning, Wording, Done);
   function Current_Stage return Stage;
   procedure Set_Stage (S : Stage);
   function Stage_Label (S : Stage) return String is
     (case S is
        when Idle      => "Ready",
        when Rules     => "Checking her rules",
        when Reading   => "Intellectus is reading the question",
        when Fetching  => "Fetching from the knowledge base",
        when Reasoning => "Reasoning over the taxonomy",
        when Wording   => "Sermo is choosing the words",
        when Done      => "Done");

end Aeterna;
