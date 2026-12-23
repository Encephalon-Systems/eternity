with Prolog.Atoms;  use Prolog.Atoms;
with Prolog.Engine;
with Prolog.Terms;  use Prolog.Terms;
with Intellectus;
with Sermo.Vocab;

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

   function Names_Itself (Reply : String) return Boolean is
     (Holds ("aeterna_names_itself", [1 => Atom (Reply)]));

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

   function Plan_Of (Reply : String) return String is
      Result : Unbounded_String;
      procedure Keep (Written : Cell) is
      begin
         Result := To_Unbounded_String (Text (Written));
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      --  aeterna_plan_of gives the plan; aeterna_write its text.
      Run ("aeterna_plan_text", [1 => Atom (Reply)], Found);
      return To_String (Result);
   end Plan_Of;

   function Plan_Said (Input, Reply : String) return String is
     (Answer ("aeterna_plan_said", [Atom (Input), Atom (Reply)]));

   function Free_Fits (Input, Reply : String) return Boolean is
     (Holds ("aeterna_free_fits", [Atom (Input), Atom (Reply)]));

   function Free_Guard (Input, Reply : String) return Boolean is
     (Holds ("aeterna_free_guard_ok", [Atom (Input), Atom (Reply)]));

   function Free_Refusal (Input, Reply : String) return String is
     (Answer ("aeterna_free_refusal", [Atom (Input), Atom (Reply)]));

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

   function Chosen (M : Model; Input, Previous : String) return Scored_Vectors.Vector is
      Cands  : constant Plan_Vectors.Vector := Candidates (Input);
      Result : Scored_Vectors.Vector;
   begin
      if not Has_Sermo then
         --  The rules' own order within the fullest tier.
         for Tier in reverse 0 .. 2 loop
            for C of Cands loop
               if C.Slots = Tier then
                  Result.Append (Scored'(C.Text, 0.0));
               end if;
            end loop;
            exit when not Result.Is_Empty;
         end loop;
         return Result;
      end if;
      declare
         P : constant Sermo.Vocab.Ids := Prompt (M, Previous, Input);
      begin
      --  The plans that carry the most of the turn first; within a tier,
      --  by Sermo's likelihood, above the tier's floor.
      for Tier in reverse 0 .. 2 loop
         declare
            N : Natural := 0;
         begin
            for C of Cands loop
               if C.Slots = Tier then
                  N := N + 1;
               end if;
            end loop;
            if N > 0 then
               declare
                  Texts : Reply_List (1 .. N);
                  K     : Natural := 0;
                  Floor : constant Float := PLAN_FLOOR - SLOT_CREDIT * Float (Tier);
                  Kept  : Scored_Vectors.Vector;
               begin
                  for C of Cands loop
                     if C.Slots = Tier then
                        K := K + 1;
                        Texts (K) := C.Text;
                     end if;
                  end loop;
                  declare
                     S : constant Score_List := Score_All (M, P, Texts);
                  begin
                     for J in S'Range loop
                        if S (J) >= Floor then
                           --  Insert keeping best first; equal scores keep order.
                           declare
                              At_K : Positive := Natural (Kept.Length) + 1;
                           begin
                              while At_K > 1 and then S (J) > Kept (At_K - 1).Score loop
                                 At_K := At_K - 1;
                              end loop;
                              Kept.Insert (At_K, Scored'(Texts (J), S (J)));
                           end;
                        end if;
                     end loop;
                  end;
                  Result.Append_Vector (Kept);
               end;
            end if;
         end;
      end loop;
      end;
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

   function Respond (M : Model; Input, Previous : String) return Response is
      Rule : constant String := Identity_Reply (Input);
   begin
      if Rule'Length > 0 then
         return (By_Rule, To_Unbounded_String (Rule), 0.0);
      end if;
      declare
         Plans : constant Scored_Vectors.Vector := Chosen (M, Input, Previous);
      begin
         if not Plans.Is_Empty then
            return (By_Plan, Plans.First_Element.Text, Plans.First_Element.Score);
         end if;
      end;
      if not Has_Sermo then
         return (Silent, Null_Unbounded_String, 0.0);
      end if;
      for C of Replies (M, Prompt (M, Previous, Input), WIDTH, MAX_TOKENS) loop
         exit when C.Score < FLOOR;
         declare
            Reply   : constant String := To_String (C.Text);
            Written : constant String := Plan_Of (Reply);
         begin
            if Written'Length > 0 then
               declare
                  Said : constant String := Plan_Said (Input, Reply);
               begin
                  if Said'Length > 0 then
                     return (By_Plan, To_Unbounded_String (Said), C.Score);
                  end if;
               end;
            elsif Guards = Off
              or else (not Has_Question (Input)
                       and then not Names_Itself (Reply)
                       and then Free_Fits (Input, Reply))
            then
               return (By_Sermo, C.Text, C.Score);
            end if;
         end;
      end loop;
      return (Silent, Null_Unbounded_String, 0.0);
   end Respond;

   function Knowledge (Input, Previous : String) return Reply_List is
      Result : Scored_Vectors.Vector;
      procedure Keep (L : Cell) is
      begin
         for C of List_Items (L) loop
            Result.Append (Scored'(To_Unbounded_String (Text (C)), 0.0));
         end loop;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_followup_replies", [Atom (Previous), Atom (Input)], Found);
      if not Found then
         Run ("aeterna_knowledge_replies", [1 => Atom (Input)], Found);
      end if;
      return List : Reply_List (1 .. Natural (Result.Length)) do
         for I in List'Range loop
            List (I) := Result (I).Text;
         end loop;
      end return;
   end Knowledge;

   I_Model   : Sermo.Models.Model;
   I_Loaded  : Boolean := False;
   I_Reading : Unbounded_String;

   procedure Load_Intellectus (Path : String) is
   begin
      Sermo.Models.Load (I_Model, Path);
      I_Loaded := True;
      --  Who she says she is names Intellectus only when it is loaded.
      if not Holds ("aeterna_set_intellectus", [1 => Atom ("on")]) then
         raise Program_Error with "aeterna_set_intellectus/1 failed";
      end if;
   end Load_Intellectus;

   function Has_Intellectus return Boolean is (I_Loaded);

   S_Loaded : Boolean := True;

   procedure Set_Sermo (On : Boolean) is
   begin
      S_Loaded := On;
      if not Holds ("aeterna_set_sermo", [1 => Atom (if On then "on" else "off")]) then
         raise Program_Error with "aeterna_set_sermo/1 failed";
      end if;
   end Set_Sermo;

   function Has_Sermo return Boolean is (S_Loaded);
   function Last_Reading return String is (To_String (I_Reading));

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
      I_Reading := To_Unbounded_String (Intellectus.Reading (I_Model, "", Input));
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

   function Converse_Staged
     (M : Model; Input, Previous : String; Misses : in out Natural) return Response;

   function Converse
     (M : Model; Input, Previous : String; Misses : in out Natural) return Response
   is
      R : Response;
   begin
      Set_Stage (Rules);
      --  "Hello. Do you remember my name?": the greeting is a move of its
      --  own, as in Lexi (aeterna_turns.pl): "Hello!", then the rest
      --  answered. When the rest draws nothing, the whole turn is answered.
      declare
         Rest : constant String := Answer ("aeterna_greeting_split", [1 => Atom (Input)]);
      begin
         if Rest'Length > 0 then
            R := Converse_Staged (M, Rest, Previous, Misses);
            if R.Kind /= Silent and then Length (R.Text) > 0 then
               R.Text := "Hello! " & R.Text;
               Set_Stage (Done);
               return R;
            end if;
            Set_Stage (Rules);
         end if;
      end;
      R := Converse_Staged (M, Input, Previous, Misses);
      Set_Stage (Done);
      return R;
   exception
      when others =>
         Set_Stage (Done);
         raise;
   end Converse;

   function Converse_Staged
     (M : Model; Input, Previous : String; Misses : in out Natural) return Response
   is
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
   begin
      pragma Assert (Heard);
      if Sum'Length > 0 then
         return (By_Calculation, To_Unbounded_String (Sum), 0.0);
      end if;
      if Mine'Length > 0 then
         return (By_Memory, To_Unbounded_String (Mine), 0.0);
      end if;
      if Taste'Length > 0 then
         return (By_Rule, To_Unbounded_String (Taste), 0.0);
      end if;
      if Rule'Length > 0 then
         return (By_Rule, To_Unbounded_String (Rule), 0.0);
      end if;
      declare
         Read : constant String := Understood (Input, Previous);
      begin
         if Read'Length > 0 then
            return (By_Intellectus, To_Unbounded_String (Read), 0.0);
         end if;
      end;
      Set_Stage (Reasoning);
      declare
         Verdict : constant String := Answer ("aeterna_isa_reply", [1 => Atom (Input)]);
      begin
         if Verdict'Length > 0 then
            return (By_Reasoning, To_Unbounded_String (Verdict), 0.0);
         end if;
      end;
      Set_Stage (Fetching);
      declare
         Known : constant Reply_List := Knowledge (Input, Previous);
      begin
         if Known'Length > 0 and then not Has_Sermo then
            return (By_Knowledge, Known (Known'First), 0.0);
         elsif Known'Length > 0 then
            --  Every wording states the same facts; Sermo picks the likeliest.
            Set_Stage (Wording);
            declare
               S    : constant Score_List := Score_All (M, Prompt (M, Previous, Input), Known);
               Best : Positive := S'First;
            begin
               for J in S'Range loop
                  if S (J) > S (Best) then
                     Best := J;
                  end if;
               end loop;
               return (By_Knowledge, Known (Best), S (Best));
            end;
         end if;
      end;
      Set_Stage (if Has_Sermo then Wording else Rules);
      declare
         R : constant Response := Respond (M, Input, Previous);
      begin
         if R.Kind /= Silent and then To_String (R.Text) /= Previous then
            return R;
         end if;
      end;
      if not Has_Sermo then
         --  No model to word small talk: a plain reply by rule.
         declare
            Stock : constant String := Answer ("aeterna_social_stock", [1 => Atom (Input)]);
         begin
            if Stock'Length > 0 and then Stock /= Previous then
               return (By_Rule, To_Unbounded_String (Stock), 0.0);
            end if;
         end;
      end if;
      if not Has_Question (Input) or else Guards = Off then
         return (Silent, Null_Unbounded_String, 0.0);
      end if;
      if Guards = Targeted then
         if Holds ("aeterna_social_question", [1 => Atom (Input)]) then
            if not Has_Sermo then
               return (Silent, Null_Unbounded_String, 0.0);
            end if;
            for C of Replies (M, Prompt (M, Previous, Input), WIDTH, MAX_TOKENS) loop
               exit when C.Score < FLOOR;
               if To_String (C.Text) /= Previous
                 and then Plan_Of (To_String (C.Text))'Length = 0
                 and then Holds ("aeterna_social_fits", [Atom (Input), Atom (To_String (C.Text))])
               then
                  return (By_Sermo, C.Text, C.Score);
               end if;
            end loop;
            return (Silent, Null_Unbounded_String, 0.0);
         elsif not Holds ("aeterna_info_question", [1 => Atom (Input)]) then
            return (Silent, Null_Unbounded_String, 0.0);
         end if;
      end if;
      Misses := Misses + 1;
      return (By_Rule,
              To_Unbounded_String
                (Answer ("aeterna_dont_know", [1 => Mk_Int (Long_Long_Integer (Misses))])),
              0.0);
   end Converse_Staged;

end Aeterna;
