with Prolog.Atoms;  use Prolog.Atoms;
with Prolog.Engine;
with Prolog.Terms;  use Prolog.Terms;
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
      P      : constant Sermo.Vocab.Ids := Prompt (M, Previous, Input);
      Result : Scored_Vectors.Vector;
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
            elsif not Has_Question (Input)
              and then not Names_Itself (Reply)
              and then Free_Fits (Input, Reply)
            then
               return (By_Sermo, C.Text, C.Score);
            end if;
         end;
      end loop;
      return (Silent, Null_Unbounded_String, 0.0);
   end Respond;

end Aeterna;
