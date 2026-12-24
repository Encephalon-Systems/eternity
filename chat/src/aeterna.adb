with Prolog.Atoms;  use Prolog.Atoms;
with Prolog.Engine;
with Prolog.Terms;  use Prolog.Terms;
with Intellectus.Network;
with Intellectus.Reader;

package body Aeterna is

   --------------------------------------------------- calling Prolog

   function Atom (S : String) return Cell is (Mk_Atom (Intern (S)));

   function Text (C : Cell) return String is
      D : constant Cell := Deref (C);
   begin
      return (if D.T = Atm then Prolog.Atoms.Name (D.Atom) else "");
   end Text;

   --  Run Pred (Args..., Result) once. Found is False if it failed. Holds
   --  what Result was bound to only while Use_Result runs; then the
   --  bindings and the cells made are undone.
   generic
      with procedure Use_Result (Result : Cell);
   procedure Query (Pred : String; Args : Cell_Array; Found : out Boolean);

   procedure Query (Pred : String; Args : Cell_Array; Found : out Boolean) is
      Heap  : constant Prolog.Terms.Index := Heap_Top;
      Trail : constant Natural := Trail_Top;
      R     : constant Cell := New_Var;
      Goal  : constant Cell := Mk_Struct (Intern (Pred), Args & R);
   begin
      Found := Prolog.Engine.Solve_Once (Goal);
      if Found then
         Use_Result (Deref (R));
      end if;
      Undo_To (Trail);
      Reset_Heap (Heap);
   end Query;

   --  Pred (Args...) holds; nothing is kept.
   function Holds (Pred : String; Args : Cell_Array) return Boolean is
      Heap  : constant Prolog.Terms.Index := Heap_Top;
      Trail : constant Natural := Trail_Top;
      Ok    : constant Boolean := Prolog.Engine.Solve_Once (Mk_Struct (Intern (Pred), Args));
   begin
      Undo_To (Trail);
      Reset_Heap (Heap);
      return Ok;
   end Holds;

   --  An atom answer, or "".
   function Answer (Pred : String; Args : Cell_Array) return String is
      Result : Unbounded_String;
      procedure Keep (C : Cell) is
      begin
         Result := To_Unbounded_String (Text (C));
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run (Pred, Args, Found);
      return To_String (Result);
   end Answer;

   Started : Boolean := False;

   procedure Start (Prolog_Dir : String) is
   begin
      if Started then
         return;
      end if;
      Prolog.Engine.Initialize;
      Prolog.Engine.Consult (Prolog_Dir & "/unicode.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_data.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_knowledge.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_definitions.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_concepts.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_reason.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_intellectus.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_intellectus_rules.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_ext.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_math.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_user.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_turns.pl");
      Started := True;
   end Start;

   function Identity_Reply (Input : String) return String is
     (Answer ("aeterna_identity", [1 => Atom (Input)]));

   function Candidates (Input : String) return Plan_Vectors.Vector is
      Result : Plan_Vectors.Vector;
      procedure Keep (L : Cell) is
      begin
         for C of List_Items (L) loop
            declare
               D : constant Cell := Deref (C);
               N : constant Cell := Deref (Arg (D, 2));
            begin
               Result.Append (Plan_Candidate'(To_Unbounded_String (Text (Arg (D, 1))), Natural (N.Ival)));
            end;
         end loop;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_candidates", [1 => Atom (Input)], Found);
      return Result;
   end Candidates;

   function Fit_Lines (Input : String) return Fit_Vectors.Vector is
      Result : Fit_Vectors.Vector;
      procedure Keep (L : Cell) is
      begin
         for C of List_Items (L) loop
            declare
               D : constant Cell := Deref (C);
            begin
               Result.Append (Fit'(Text (Arg (D, 1)) = "yes", To_Unbounded_String (Text (Arg (D, 2)))));
            end;
         end loop;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_fit_lines", [1 => Atom (Input)], Found);
      return Result;
   end Fit_Lines;

   ------------------------------------------------------------ a turn

   function Chosen (Input : String) return Plan_Vectors.Vector is
      Cands  : constant Plan_Vectors.Vector := Candidates (Input);
      Result : Plan_Vectors.Vector;
   begin
      --  The fullest tier, in the rules' own order.
      for Tier in reverse 0 .. 2 loop
         for C of Cands loop
            if C.Slots = Tier then
               Result.Append (C);
            end if;
         end loop;
         exit when not Result.Is_Empty;
      end loop;
      return Result;
   end Chosen;

   function Has_Question (S : String) return Boolean is
   begin
      for C of S loop
         if C = '?' then
            return True;
         end if;
      end loop;
      return False;
   end Has_Question;

   function Respond (Input : String) return Response is
      Rule : constant String := Identity_Reply (Input);
   begin
      if Rule'Length > 0 then
         return (By_Rule, To_Unbounded_String (Rule));
      end if;
      declare
         Plans : constant Plan_Vectors.Vector := Chosen (Input);
      begin
         if not Plans.Is_Empty then
            return (By_Plan, Plans.First_Element.Text);
         end if;
      end;
      return (Silent, Null_Unbounded_String);
   end Respond;

   --  What she knows about the thing the turn asks about: the first of the
   --  rules' wordings of the facts, or "".
   function Knowledge (Input, Previous : String) return String is
      Result : Unbounded_String;
      procedure Keep (L : Cell) is
         Items : constant Cell_Array := List_Items (L);
      begin
         if Items'Length > 0 then
            Result := To_Unbounded_String (Text (Items (Items'First)));
         end if;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_followup_replies", [Atom (Previous), Atom (Input)], Found);
      if not Found then
         Run ("aeterna_knowledge_replies", [1 => Atom (Input)], Found);
      end if;
      return To_String (Result);
   end Knowledge;

   I_Model   : Intellectus.Network.Model;
   I_Loaded  : Boolean := False;
   I_Reading : Unbounded_String;

   procedure Load_Intellectus (Path : String) is
   begin
      Intellectus.Network.Load (I_Model, Path);
      I_Loaded := True;
      --  Who she says she is names Intellectus only when it is loaded.
      if not Holds ("aeterna_set_intellectus", [1 => Atom ("on")]) then
         raise Program_Error with "aeterna_set_intellectus/1 failed";
      end if;
   end Load_Intellectus;

   function Has_Intellectus return Boolean is (I_Loaded);

   function Last_Reading return String is (To_String (I_Reading));

   I_Retold : Boolean := False;
   function Last_Retold return Boolean is (I_Retold);

   --  Reply, or Intellectus's retelling of the entry it came from when the
   --  retelling passes Aeterna's check. Rules first: the rules worked out
   --  Reply; Intellectus only says it again, in other words, or is not heard.
   function Own_Words (Input, Reply : String) return String is
   begin
      if not I_Loaded then
         return Reply;
      end if;
      declare
         Entry_Text : constant String := Answer ("aeterna_retelling_entry", [Atom (Input), Atom (Reply)]);
      begin
         if Entry_Text'Length = 0 then
            return Reply;
         end if;
         Set_Stage (Reading);
         declare
            Retold : constant String :=
              Intellectus.Reader.Reading (I_Model, "Entry: " & Entry_Text, Input);
         begin
            Set_Stage (Fetching);
            if Retold'Length > 0
              and then Holds ("aeterna_retelling_ok", [Atom (Entry_Text), Atom (Retold)])
            then
               I_Retold := True;
               return Retold;
            end if;
         end;
         return Reply;
      end;
   end Own_Words;

   function User_Name (Which : Name_Kind) return String is
     (Answer ("aeterna_user_saved", [1 => Atom (if Which = Memory then "memory" else "intro")]));

   procedure Set_User_Name (Which : Name_Kind; Name : String) is
      Ok : constant Boolean :=
        Holds ("aeterna_user_set", [Atom (if Which = Memory then "memory" else "intro"), Atom (Name)]);
   begin
      pragma Assert (Ok);
   end Set_User_Name;

   procedure Forget_User (Everything : Boolean) is
      Ok : constant Boolean := Holds ("aeterna_user_clear", [1 => Atom (if Everything then "all" else "intro")]);
   begin
      pragma Assert (Ok);
   end Forget_User;

   --  Intellectus reads the question; the rules answer what the reading
   --  names, in their own words. Intellectus only understands: it does not
   --  word answers (note_to_claude.md 4.3). "" unless every step held.
   function Understood (Input, Previous : String) return String is
   begin
      I_Reading := Null_Unbounded_String;
      if not I_Loaded or else not Holds ("aeterna_intellectus_worth_reading", [1 => Atom (Input)]) then
         return "";
      end if;
      Set_Stage (Reading);
      I_Reading := To_Unbounded_String (Intellectus.Reader.Reading (I_Model, "", Input));
      Set_Stage (Fetching);
      declare
         Said : constant String :=
           Answer ("aeterna_intellectus_reply", [Atom (To_String (I_Reading)), Atom (Input)]);
      begin
         if Said'Length > 0 and then Said /= Previous then
            return Said;
         end if;
         return "";
      end;
   end Understood;

   protected Progress is
      procedure Set (S : Stage);
      function Get return Stage;
   private
      Now : Stage := Idle;
   end Progress;

   protected body Progress is
      procedure Set (S : Stage) is
      begin
         Now := S;
      end Set;
      function Get return Stage is (Now);
   end Progress;

   function Current_Stage return Stage is (Progress.Get);
   procedure Set_Stage (S : Stage) is
   begin
      Progress.Set (S);
   end Set_Stage;

   function Converse_Staged (Input, Previous : String; Misses : in out Natural) return Response;

   function Converse (Input, Previous : String; Misses : in out Natural) return Response is
      R : Response;
      --  "By the way, what is 8 times 7?": the opener says nothing.
      Plain : constant String := Answer ("aeterna_opener_split", [1 => Atom (Input)]);
   begin
      if Plain'Length > 0 then
         return Converse (Plain, Previous, Misses);
      end if;
      Set_Stage (Rules);
      --  "Hello. Do you remember my name?": the greeting is a move of its
      --  own, as in Lexi (aeterna_turns.pl): "Hello!", then the rest
      --  answered. When the rest draws nothing, the whole turn is answered.
      declare
         Rest : constant String := Answer ("aeterna_greeting_split", [1 => Atom (Input)]);
      begin
         if Rest'Length > 0 then
            R := Converse_Staged (Rest, Previous, Misses);
            if R.Kind /= Silent and then Length (R.Text) > 0 then
               R.Text := "Hello! " & R.Text;
               Set_Stage (Done);
               return R;
            end if;
            Set_Stage (Rules);
         end if;
      end;
      R := Converse_Staged (Input, Previous, Misses);
      Set_Stage (Done);
      return R;
   exception
      when others =>
         Set_Stage (Done);
         raise;
   end Converse;

   function Converse_Staged (Input, Previous : String; Misses : in out Natural) return Response is
      --  Arithmetic first, as Lexi's answer does: worked out exactly by
      --  aeterna_math.pl, never worded by a model.
      --  Every turn is heard for a name the user gives ("My name is Joey.").
      Heard : constant Boolean := Holds ("aeterna_user_hear", [1 => Atom (Input)]);
      Sum  : constant String := Answer ("aeterna_math_reply", [1 => Atom (Input)]);
      Mine : constant String :=
        (if Sum'Length > 0 then "" else Answer ("aeterna_user_reply", [1 => Atom (Input)]));
      --  A question about her tastes ("Is there any kind of music you like?").
      Taste : constant String :=
        (if Sum'Length > 0 or else Mine'Length > 0 then ""
         else Answer ("aeterna_taste_reply", [1 => Atom (Input)]));
      Rule : constant String :=
        (if Sum'Length > 0 or else Mine'Length > 0 or else Taste'Length > 0 then ""
         else Answer ("aeterna_rule_reply", [1 => Atom (Input)]));
      --  "What types of bears are there?": the kinds she knows.
      Kinds : constant String :=
        (if Sum'Length > 0 or else Mine'Length > 0 or else Taste'Length > 0 or else Rule'Length > 0 then ""
         else Answer ("aeterna_kinds_reply", [1 => Atom (Input)]));
   begin
      pragma Assert (Heard);
      I_Retold := False;
      if Sum'Length > 0 then
         return (By_Calculation, To_Unbounded_String (Sum));
      end if;
      if Mine'Length > 0 then
         return (By_Memory, To_Unbounded_String (Mine));
      end if;
      if Taste'Length > 0 then
         return (By_Rule, To_Unbounded_String (Taste));
      end if;
      if Rule'Length > 0 then
         return (By_Rule, To_Unbounded_String (Rule));
      end if;
      if Kinds'Length > 0 then
         return (By_Knowledge, To_Unbounded_String (Kinds));
      end if;
      declare
         Read : constant String := Understood (Input, Previous);
      begin
         if Read'Length > 0 then
            return (By_Intellectus, To_Unbounded_String (Own_Words (Input, Read)));
         end if;
      end;
      Set_Stage (Reasoning);
      declare
         Verdict : constant String := Answer ("aeterna_isa_reply", [1 => Atom (Input)]);
      begin
         if Verdict'Length > 0 then
            return (By_Reasoning, To_Unbounded_String (Verdict));
         end if;
      end;
      Set_Stage (Fetching);
      declare
         Known : constant String := Knowledge (Input, Previous);
      begin
         if Known'Length > 0 then
            return (By_Knowledge, To_Unbounded_String (Own_Words (Input, Known)));
         end if;
      end;
      --  However the question is worded: anything she knows that it names
      --  (aeterna_topic_reply/2), before plans and before "I don't know".
      declare
         Topic : constant String := Answer ("aeterna_topic_reply", [1 => Atom (Input)]);
      begin
         if Topic'Length > 0 and then Topic /= Previous then
            return (By_Knowledge, To_Unbounded_String (Own_Words (Input, Topic)));
         end if;
      end;
      Set_Stage (Rules);
      declare
         R : constant Response := Respond (Input);
      begin
         if R.Kind /= Silent and then To_String (R.Text) /= Previous then
            return R;
         end if;
      end;
      --  A plain reply to a social question ("How are you?").
      declare
         Stock : constant String := Answer ("aeterna_social_stock", [1 => Atom (Input)]);
      begin
         if Stock'Length > 0 and then Stock /= Previous then
            return (By_Rule, To_Unbounded_String (Stock));
         end if;
      end;
      --  A question asking for information that nothing answered is
      --  admitted; any other turn (a statement, a request, an offer, a
      --  social question with no stock reply) gets no reply.
      if not Has_Question (Input)
        or else not Holds ("aeterna_info_question", [1 => Atom (Input)])
      then
         return (Silent, Null_Unbounded_String);
      end if;
      Misses := Misses + 1;
      return (By_Rule,
              To_Unbounded_String
                (Answer ("aeterna_dont_know", [1 => Mk_Int (Long_Long_Integer (Misses))])));
   end Converse_Staged;

end Aeterna;
