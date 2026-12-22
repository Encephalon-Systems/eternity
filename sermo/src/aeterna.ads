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

   type Reply_Kind is (By_Rule, By_Plan, By_Sermo, Silent);

   type Response is record
      Kind  : Reply_Kind := Silent;
      Text  : Unbounded_String;
      Score : Float := 0.0;
   end record;

   function Respond (M : Model; Input, Previous : String) return Response;

end Aeterna;
