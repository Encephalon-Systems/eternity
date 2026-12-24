--  Aeterna: the Eternity Edition's assistant (Encephalon's is Lexi).
--
--  Her rules are Prolog (eternity/prolog/*.pl, run in-process by
--  ada-prolog), and they decide and word every reply. Intellectus, her
--  comprehension model, reads questions; it never words an answer. In
--  order:
--
--  1. arithmetic, what she remembers of the user, her tastes, who she is
--     and what she can do, by rule;
--  2. a question Intellectus reads, answered by the rules from what the
--     reading names;
--  3. the is-a reasoner, then what she knows (the zoology pack and Lexi's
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

   --  Load her rules: unicode.pl, aeterna_data.pl and aeterna.pl from
   --  Prolog_Dir (eternity/prolog). Call once.
   procedure Start (Prolog_Dir : String);

   --  Intellectus, her comprehension model (chat/src/intellectus.ads): load
   --  its weights to make it read her questions. The rules answer what its
   --  reading names (aeterna_intellectus_rules.pl).
   procedure Load_Intellectus (Path : String);

   function Has_Intellectus return Boolean;
   --  What Intellectus made of the last question it read, or "".
   function Last_Reading return String;

   --  True when the last reply was Intellectus's retelling of the entry it
   --  was fetched from, in its own words: said only because it passed
   --  aeterna_retelling_ok/2 (no word, number or name the entry lacks, no
   --  list named in part). Otherwise the rules' wording was said.
   function Last_Retold return Boolean;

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

   --  The plans she would say, in order: the tier that carries the most of
   --  the turn, in the rules' own order.
   function Chosen (Input : String) return Plan_Vectors.Vector;

   type Reply_Kind is (By_Rule, By_Calculation, By_Memory, By_Intellectus, By_Reasoning, By_Knowledge, By_Plan, Silent);

   type Response is record
      Kind : Reply_Kind := Silent;
      Text : Unbounded_String;
   end record;

   --  Who she is, else the first plan that fits (the plan machinery ported
   --  from Lexi's sermo_reply).
   function Respond (Input : String) return Response;

   --  What she says in a conversation (see the top of this file).
   --  Previous is her last reply, never said twice. Misses counts the
   --  questions she has admitted not knowing (start at 0).
   function Converse (Input, Previous : String; Misses : in out Natural) return Response;

   --  Where Converse is, for a progress display drawn by another task while
   --  it runs. Set only by Converse; read from any task.
   type Stage is (Idle, Rules, Reading, Fetching, Reasoning, Done);
   function Current_Stage return Stage;
   procedure Set_Stage (S : Stage);
   function Stage_Label (S : Stage) return String is
     (case S is
        when Idle      => "Ready",
        when Rules     => "Checking her rules",
        when Reading   => "Intellectus is reading the question",
        when Fetching  => "Fetching from the knowledge base",
        when Reasoning => "Reasoning over the taxonomy",
        when Done      => "Done");

end Aeterna;
