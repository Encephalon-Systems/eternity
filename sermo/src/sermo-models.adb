with Ada.Directories;
with Ada.Streams.Stream_IO;
with Ada.Unchecked_Conversion;
with Ada.Unchecked_Deallocation;
with Interfaces; use Interfaces;
with Interfaces.C;

package body Sermo.Models is

   use Ada.Streams;
   subtype Real_Array is Discere.Real_Array;

   ----------------------------------------------------- the C library's maths
   --  The functions Rust's f32::exp, ln and tanh call; sqrt is exact anyway.

   function Expf (X : Float) return Float with Import, Convention => C, External_Name => "expf";
   function Logf (X : Float) return Float with Import, Convention => C, External_Name => "logf";
   function Tanhf (X : Float) return Float with Import, Convention => C, External_Name => "tanhf";
   function Sqrtf (X : Float) return Float with Import, Convention => C, External_Name => "sqrtf";
   pragma Compile_Time_Error (Float'Size /= Interfaces.C.C_float'Size, "Float is not C's float");

   function To_Float is new Ada.Unchecked_Conversion (Unsigned_32, Float);

   ------------------------------------------------------------- the weights

   --  IEEE half to single precision, as lexi::sermo::f16_to_f32.
   function F16_To_F32 (H : Unsigned_16) return Float is
      Sign : constant Unsigned_32 := Shift_Left (Unsigned_32 (Shift_Right (H, 15)), 31);
      Exp  : constant Unsigned_32 := Unsigned_32 (Shift_Right (H, 10) and 16#1F#);
      Frac : constant Unsigned_32 := Unsigned_32 (H and 16#3FF#);
      Bits : Unsigned_32;
   begin
      if Exp = 0 and then Frac = 0 then
         Bits := Sign;
      elsif Exp = 0 then
         declare
            E : Unsigned_32 := 127 - 15 + 1;
            F : Unsigned_32 := Frac;
         begin
            while (F and 16#400#) = 0 loop
               F := Shift_Left (F, 1);
               E := E - 1;
            end loop;
            Bits := Sign or Shift_Left (E, 23) or Shift_Left (F and 16#3FF#, 13);
         end;
      elsif Exp = 16#1F# then
         Bits := Sign or (if Frac = 0 then 16#7F80_0000# else 16#7FC0_0000#);
      else
         Bits := Sign or Shift_Left (Exp + 127 - 15, 23) or Shift_Left (Frac, 13);
      end if;
      return To_Float (Bits);
   end F16_To_F32;

   Magic : constant Stream_Element_Array :=
     [Character'Pos ('S'), Character'Pos ('E'), Character'Pos ('R'), Character'Pos ('M'),
      Character'Pos ('O'), 0, 1, 0];

   procedure Load (M : in out Model; Path : String) is
      use Ada.Streams.Stream_IO;
      type Bytes_Access is access Stream_Element_Array;
      procedure Free is new Ada.Unchecked_Deallocation (Stream_Element_Array, Bytes_Access);
      Size  : constant Stream_Element_Offset := Stream_Element_Offset (Ada.Directories.Size (Path));
      Bytes : Bytes_Access := new Stream_Element_Array (1 .. Size);
      File  : File_Type;
      Last  : Stream_Element_Offset;
      At_B  : Stream_Element_Offset := 1;

      procedure Need (N : Stream_Element_Offset) is
      begin
         if At_B + N - 1 > Size then
            raise Format_Error with Path & ": truncated";
         end if;
      end Need;

      function U32 return Natural is
         V : Unsigned_32 := 0;
      begin
         Need (4);
         for K in reverse 0 .. 3 loop
            V := Shift_Left (V, 8) or Unsigned_32 (Bytes (At_B + Stream_Element_Offset (K)));
         end loop;
         At_B := At_B + 4;
         return Natural (V);
      end U32;

      function Halves (N : Natural) return Real_Access is
         R : constant Real_Access := new Real_Array (0 .. N - 1);
      begin
         Need (Stream_Element_Offset (2 * N));
         for K in 0 .. N - 1 loop
            R (K) := F16_To_F32
              (Unsigned_16 (Bytes (At_B)) or Shift_Left (Unsigned_16 (Bytes (At_B + 1)), 8));
            At_B := At_B + 2;
         end loop;
         return R;
      end Halves;
   begin
      Open (File, In_File, Path);
      Read (File, Bytes.all, Last);
      Close (File);
      if Last /= Size or else Size < 8 or else Bytes (1 .. 8) /= Magic then
         Free (Bytes);
         raise Format_Error with Path & ": not a Sermo weight file";
      end if;
      At_B := 9;
      M.C.Vocab := U32;
      M.C.D_Model := U32;
      M.C.Layers := U32;
      M.C.Heads := U32;
      M.C.D_FF := U32;
      M.C.Context := U32;
      if M.C.Heads = 0 or else M.C.D_Model mod M.C.Heads /= 0 then
         raise Format_Error with Path & ": heads do not divide the model width";
      end if;
      for K in 1 .. M.C.Vocab loop
         declare
            N : constant Stream_Element_Offset := Stream_Element_Offset (U32);
            S : String (1 .. Natural (N));
         begin
            Need (N);
            for J in S'Range loop
               S (J) := Character'Val (Bytes (At_B + Stream_Element_Offset (J) - 1));
            end loop;
            At_B := At_B + N;
            Add (M.V, To_Wide (S));
         end;
      end loop;
      declare
         D : constant Natural := M.C.D_Model;
         F : constant Natural := M.C.D_FF;
      begin
         M.Tok_Emb := Halves (M.C.Vocab * D);
         M.Pos_Emb := Halves (M.C.Context * D);
         M.Layers := new Layer_Array (0 .. M.C.Layers - 1);
         for L of M.Layers.all loop
            L.Ln1_G := Halves (D);
            L.Ln1_B := Halves (D);
            L.Wqkv := Halves (D * 3 * D);
            L.Bqkv := Halves (3 * D);
            L.Wo := Halves (D * D);
            L.Bo := Halves (D);
            L.Ln2_G := Halves (D);
            L.Ln2_B := Halves (D);
            L.W1 := Halves (D * F);
            L.B1 := Halves (F);
            L.W2 := Halves (F * D);
            L.B2 := Halves (D);
         end loop;
         M.Lnf_G := Halves (D);
         M.Lnf_B := Halves (D);
      end;
      if At_B /= Size + 1 then
         raise Format_Error with Path & ": trailing bytes";
      end if;
      Free (Bytes);
   end Load;

   function Shape (M : Model) return Config is (M.C);
   function Vocabulary (M : Model) return Vocab.Vocabulary is (M.V);

   --------------------------------------------------------------- arithmetic

   --  Rows of activations: a beam's hypotheses, side by side.
   type Matrix is array (Positive range <>, Natural range <>) of Float;

   procedure Layer_Norm (X : Matrix; R : Positive; G, B : Real_Access; Result : in out Matrix) is
      N    : constant Float := Float (X'Length (2));
      Sum  : Float := X (R, 0);
      Mean, Var, Inv : Float;
   begin
      for I in 1 .. X'Last (2) loop
         Sum := Sum + X (R, I);
      end loop;
      Mean := Sum / N;
      Sum := (X (R, 0) - Mean) * (X (R, 0) - Mean);
      for I in 1 .. X'Last (2) loop
         Sum := Sum + (X (R, I) - Mean) * (X (R, I) - Mean);
      end loop;
      Var := Sum / N;
      Inv := 1.0 / Sqrtf (Var + 1.0E-5);
      for I in X'Range (2) loop
         Result (R, I) := (X (R, I) - Mean) * Inv * G (I) + B (I);
      end loop;
   end Layer_Norm;

   function Gelu (X : Float) return Float is
      C : constant Float := 0.797_884_6;   --  sqrt (2 / pi)
   begin
      return 0.5 * X * (1.0 + Tanhf (C * (X + 0.044_715 * X * X * X)));
   end Gelu;

   --  Rows * W + Bias, W stored [D_In, D_Out] row-major: each output sums
   --  over the inputs in order, starting from its bias, as the Rust matmul.
   function Matmul (Rows : Matrix; W, Bias : Real_Access; D_Out : Positive) return Matrix is
      pragma Suppress (Index_Check);
      pragma Suppress (Overflow_Check);
      D_In   : constant Natural := Rows'Length (2);
      Result : Matrix (Rows'Range (1), 0 .. D_Out - 1);
   begin
      for R in Rows'Range (1) loop
         for J in 0 .. D_Out - 1 loop
            Result (R, J) := Bias (J);
         end loop;
      end loop;
      for I in 0 .. D_In - 1 loop
         declare
            Base : constant Natural := I * D_Out;
         begin
            for R in Rows'Range (1) loop
               declare
                  Xi : constant Float := Rows (R, I);
               begin
                  if Xi /= 0.0 then
                     for J in 0 .. D_Out - 1 loop
                        Result (R, J) := Result (R, J) + Xi * W (Base + J);
                     end loop;
                  end if;
               end;
            end loop;
         end;
      end loop;
      return Result;
   end Matmul;

   --------------------------------------------------------------- the cache

   --  Keys and values of one sequence, per layer, position-major.
   type Cache (Size : Natural) is record
      Keys, Values : Real_Array (1 .. Size);
      Len          : Natural := 0;
   end record;
   type Cache_Access is access Cache;
   procedure Free is new Ada.Unchecked_Deallocation (Cache, Cache_Access);

   function Empty_Cache (M : Model) return Cache_Access is
     (new Cache (M.C.Layers * M.C.Context * M.C.D_Model));

   type Cache_List is array (Positive range <>) of Cache_Access;
   type Token_List is array (Positive range <>) of Token_Id;

   type LP_Access is access Log_Probs;
   procedure Free is new Ada.Unchecked_Deallocation (Log_Probs, LP_Access);

   --  Log-softmax of the tied output layer for one row of H.
   function Log_Probs_Of (M : Model; H : Matrix; R : Positive) return LP_Access is
      pragma Suppress (Index_Check);
      D      : constant Natural := M.C.D_Model;
      Result : constant LP_Access := new Log_Probs (0 .. M.C.Vocab - 1);
      Max    : Float := Float'First;
      Sum    : Float;
      Z      : Float;
   begin
      for V in Result'Range loop
         declare
            Base : constant Natural := V * D;
            S    : Float := M.Tok_Emb (Base) * H (R, 0);
         begin
            for I in 1 .. D - 1 loop
               S := S + M.Tok_Emb (Base + I) * H (R, I);
            end loop;
            Result (V) := S;
            Max := Float'Max (Max, S);
         end;
      end loop;
      Sum := Expf (Result (0) - Max);
      for V in 1 .. Result'Last loop
         Sum := Sum + Expf (Result (V) - Max);
      end loop;
      Z := Logf (Sum) + Max;
      for V in Result'Range loop
         Result (V) := Result (V) - Z;
      end loop;
      return Result;
   end Log_Probs_Of;

   type LP_List is array (Positive range <>) of LP_Access;

   --  Feed Steps (K) to Caches (K); Result (K) the next-token log-
   --  probabilities after it (newly allocated). Ok is False, and nothing
   --  changed, if a cache is full or a token unknown.
   procedure Step (M : Model; Caches : Cache_List; Steps : Token_List;
                   Result : out LP_List; Ok : out Boolean) is
      D     : constant Natural := M.C.D_Model;
      Heads : constant Natural := M.C.Heads;
      HD    : constant Natural := D / Heads;
      Ctx   : constant Natural := M.C.Context;
      N     : constant Positive := Caches'Length;
      X     : Matrix (1 .. N, 0 .. D - 1);
      Normed : Matrix (1 .. N, 0 .. D - 1);
      Scale : constant Float := 1.0 / Sqrtf (Float (HD));
   begin
      Ok := False;
      Result := [others => null];
      for R in 1 .. N loop
         if Caches (R).Len >= Ctx or else Steps (R) >= M.C.Vocab then
            return;
         end if;
         for I in 0 .. D - 1 loop
            X (R, I) := M.Tok_Emb (Steps (R) * D + I) + M.Pos_Emb (Caches (R).Len * D + I);
         end loop;
      end loop;
      for LI in M.Layers'Range loop
         declare
            L   : Layer renames M.Layers (LI);
         begin
            for R in 1 .. N loop
               Layer_Norm (X, R, L.Ln1_G, L.Ln1_B, Normed);
            end loop;
            declare
               QKV : constant Matrix := Matmul (Normed, L.Wqkv, L.Bqkv, 3 * D);
               Att : Matrix (1 .. N, 0 .. D - 1) := [others => [others => 0.0]];
            begin
               for R in 1 .. N loop
                  declare
                     C      : Cache renames Caches (R).all;
                     Base   : constant Natural := LI * Ctx * D;   --  this layer's rows, less 1
                     Len    : constant Positive := C.Len + 1;
                     Scores : array (0 .. Len - 1) of Float;
                  begin
                     for I in 0 .. D - 1 loop
                        C.Keys (Base + C.Len * D + I + 1) := QKV (R, D + I);
                        C.Values (Base + C.Len * D + I + 1) := QKV (R, 2 * D + I);
                     end loop;
                     for H in 0 .. Heads - 1 loop
                        declare
                           Max : Float := Float'First;
                           Z   : Float;
                        begin
                           for Pos in Scores'Range loop
                              declare
                                 K : constant Natural := Base + Pos * D + H * HD + 1;
                                 S : Float := QKV (R, H * HD) * C.Keys (K);
                              begin
                                 for J in 1 .. HD - 1 loop
                                    S := S + QKV (R, H * HD + J) * C.Keys (K + J);
                                 end loop;
                                 Scores (Pos) := S * Scale;
                                 Max := Float'Max (Max, Scores (Pos));
                              end;
                           end loop;
                           Z := 0.0;
                           for Pos in Scores'Range loop
                              Scores (Pos) := Expf (Scores (Pos) - Max);
                              Z := Z + Scores (Pos);
                           end loop;
                           for Pos in Scores'Range loop
                              declare
                                 W : constant Float := Scores (Pos) / Z;
                                 K : constant Natural := Base + Pos * D + H * HD + 1;
                              begin
                                 for J in 0 .. HD - 1 loop
                                    Att (R, H * HD + J) := Att (R, H * HD + J) + W * C.Values (K + J);
                                 end loop;
                              end;
                           end loop;
                        end;
                     end loop;
                  end;
               end loop;
               declare
                  Proj : constant Matrix := Matmul (Att, L.Wo, L.Bo, D);
               begin
                  for R in 1 .. N loop
                     for I in 0 .. D - 1 loop
                        X (R, I) := X (R, I) + Proj (R, I);
                     end loop;
                  end loop;
               end;
            end;
            for R in 1 .. N loop
               Layer_Norm (X, R, L.Ln2_G, L.Ln2_B, Normed);
            end loop;
            declare
               Hidden : Matrix := Matmul (Normed, L.W1, L.B1, M.C.D_FF);
            begin
               for V of Hidden loop
                  V := Gelu (V);
               end loop;
               declare
                  FF : constant Matrix := Matmul (Hidden, L.W2, L.B2, D);
               begin
                  for R in 1 .. N loop
                     for I in 0 .. D - 1 loop
                        X (R, I) := X (R, I) + FF (R, I);
                     end loop;
                  end loop;
               end;
            end;
         end;
      end loop;
      for R in 1 .. N loop
         Caches (R).Len := Caches (R).Len + 1;
         Layer_Norm (X, R, M.Lnf_G, M.Lnf_B, Normed);
         Result (R) := Log_Probs_Of (M, Normed, R);
      end loop;
      Ok := True;
   end Step;

   ------------------------------------------------------------ the prompt

   function Prompt (M : Model; Previous : String; Input : String) return Ids is
      Result : Ids;
      Room   : constant Natural := (if M.C.Context > 40 then M.C.Context - 40 else 0);
   begin
      --  A previous reply that is only white space is no context.
      if not Pieces (To_Wide (Previous)).Is_Empty then
         Result.Append (LEXI);
         Result.Append_Vector (Encode (M.V, Previous));
      end if;
      Result.Append (USER);
      Result.Append_Vector (Encode (M.V, Input));
      Result.Append (LEXI);
      if Natural (Result.Length) > Room then
         Result.Delete_First (Ada.Containers.Count_Type (Natural (Result.Length) - Room));
      end if;
      return Result;
   end Prompt;

   --  Run a prompt into a fresh cache.
   procedure Prefill (M : Model; P : Ids; C : out Cache_Access; Next : out LP_Access; Ok : out Boolean) is
      Out_L : LP_List (1 .. 1);
   begin
      C := Empty_Cache (M);
      Next := null;
      Ok := not P.Is_Empty;
      for T of P loop
         Free (Next);
         Step (M, [1 => C], [1 => T], Out_L, Ok);
         exit when not Ok;
         Next := Out_L (1);
      end loop;
   end Prefill;

   function Next (M : Model; Prompt : Ids) return Log_Probs is
      C  : Cache_Access;
      LP : LP_Access;
      Ok : Boolean;
   begin
      Prefill (M, Prompt, C, LP, Ok);
      Free (C);
      if not Ok then
         Free (LP);
         raise Constraint_Error with "Sermo: prompt does not fit the context";
      end if;
      declare
         Result : constant Log_Probs := LP.all;
      begin
         Free (LP);
         return Result;
      end;
   end Next;

   ------------------------------------------------------------- scoring

   function Log_Sum_Exp (A, B : Float) return Float is
      Max : constant Float := Float'Max (A, B);
   begin
      return Max + Logf (Expf (A - Max) + Expf (B - Max));
   end Log_Sum_Exp;

   function Score_From (M : Model; C0 : Cache_Access; Next0 : LP_Access; Reply : String) return Float is
      C     : Cache_Access := new Cache'(C0.all);
      Next  : LP_Access := new Log_Probs'(Next0.all);
      T     : Ids := Encode (M.V, Reply);
      Total : Float := 0.0;
      Out_L : LP_List (1 .. 1);
      Ok    : Boolean;
   begin
      T.Append (USER);
      for I in 1 .. Natural (T.Length) loop
         --  The reply may end with any turn boundary, not just <user>.
         Total := Total + (if I = Natural (T.Length) then Log_Sum_Exp (Next (USER), Next (EOT))
                           else Next (T (I)));
         if I < Natural (T.Length) then
            Step (M, [1 => C], [1 => T (I)], Out_L, Ok);
            if not Ok then
               Free (C);
               Free (Next);
               raise Constraint_Error with "Sermo: reply does not fit the context";
            end if;
            Free (Next);
            Next := Out_L (1);
         end if;
      end loop;
      Free (C);
      Free (Next);
      return Total / Float (T.Length);
   end Score_From;

   function Score_All (M : Model; Prompt : Ids; Replies : Reply_List) return Score_List is
      C      : Cache_Access;
      LP     : LP_Access;
      Ok     : Boolean;
      Result : Score_List (Replies'Range);
   begin
      Prefill (M, Prompt, C, LP, Ok);
      if not Ok then
         Free (C);
         Free (LP);
         raise Constraint_Error with "Sermo: prompt does not fit the context";
      end if;
      for K in Replies'Range loop
         Result (K) := Score_From (M, C, LP, To_String (Replies (K)));
      end loop;
      Free (C);
      Free (LP);
      return Result;
   end Score_All;

   ---------------------------------------------------------- beam search

   type Beam is record
      C       : Cache_Access;
      Tokens  : Ids;
      Logprob : Float := 0.0;
      Next    : LP_Access;
   end record;
   package Beam_Vectors is new Ada.Containers.Vectors (Positive, Beam);

   type Option is record
      B   : Positive;
      Tok : Token_Id;
      LP  : Float;
   end record;
   package Option_Vectors is new Ada.Containers.Vectors (Positive, Option);

   function Repeats_Trigram (T : Ids; Next : Token_Id) return Boolean is
      N : constant Natural := Natural (T.Length);
   begin
      if N < 2 then
         return False;
      end if;
      for K in 1 .. N - 2 loop
         if T (K) = T (N - 1) and then T (K + 1) = T (N) and then T (K + 2) = Next then
            return True;
         end if;
      end loop;
      return False;
   end Repeats_Trigram;

   function Replies (M : Model; Prompt : Ids; Width : Positive; Max_Tokens : Positive)
      return Candidate_Vectors.Vector
   is
      Beams : Beam_Vectors.Vector;
      Done  : Candidate_Vectors.Vector;
      C0    : Cache_Access;
      LP0   : LP_Access;
      Ok    : Boolean;

      procedure Free_All (V : in out Beam_Vectors.Vector) is
      begin
         for B of V loop
            Free (B.C);
            Free (B.Next);
         end loop;
         V.Clear;
      end Free_All;
   begin
      Prefill (M, Prompt, C0, LP0, Ok);
      if not Ok then
         Free (C0);
         Free (LP0);
         return Done;
      end if;
      Beams.Append (Beam'(C => C0, Tokens => <>, Logprob => 0.0, Next => LP0));
      for Step_No in 1 .. Max_Tokens loop
         declare
            Options : Option_Vectors.Vector;
            Kept    : Option_Vectors.Vector;
         begin
            for B in 1 .. Natural (Beams.Length) loop
               declare
                  Next : Log_Probs renames Beams (B).Next.all;
                  Top  : array (1 .. 2 * Width) of Token_Id := [others => 0];
                  Have : Natural := 0;
               begin
                  --  The 2 * Width likeliest tokens, best first (ties by id).
                  for Tok in Next'Range loop
                     if Have < Top'Last or else Next (Tok) > Next (Top (Have)) then
                        declare
                           P : Natural := (if Have < Top'Last then Have + 1 else Have);
                        begin
                           while P > 1 and then Next (Tok) > Next (Top (P - 1)) loop
                              Top (P) := Top (P - 1);
                              P := P - 1;
                           end loop;
                           Top (P) := Tok;
                           Have := Natural'Min (Have + 1, Top'Last);
                        end;
                     end if;
                  end loop;
                  for K in 1 .. Have loop
                     if not Repeats_Trigram (Beams (B).Tokens, Top (K)) then
                        Options.Append (Option'(B, Top (K), Beams (B).Logprob + Next (Top (K))));
                     end if;
                  end loop;
               end;
            end loop;
            --  Best first; equal scores keep their order.
            for K in 2 .. Natural (Options.Length) loop
               declare
                  O : constant Option := Options (K);
                  P : Natural := K;
               begin
                  while P > 1 and then O.LP > Options (P - 1).LP loop
                     Options.Replace_Element (P, Options (P - 1));
                     P := P - 1;
                  end loop;
                  Options.Replace_Element (P, O);
               end;
            end loop;
            for O of Options loop
               exit when Natural (Kept.Length) >= Width;
               if O.Tok = USER or else O.Tok = LEXI or else O.Tok = EOT then
                  if not Beams (O.B).Tokens.Is_Empty then
                     Done.Append
                       (Candidate'(Text  => To_Unbounded_String (Decode (M.V, Beams (O.B).Tokens)),
                         Score => O.LP / Float (Natural (Beams (O.B).Tokens.Length) + 1)));
                  end if;
               elsif O.Tok >= Specials then
                  Kept.Append (O);
               end if;
            end loop;
            exit when Kept.Is_Empty or else Natural (Done.Length) >= Width;
            declare
               New_Beams : Beam_Vectors.Vector;
               Caches    : Cache_List (1 .. Natural (Kept.Length));
               Toks      : Token_List (1 .. Natural (Kept.Length));
               Nexts     : LP_List (1 .. Natural (Kept.Length));
            begin
               for K in 1 .. Natural (Kept.Length) loop
                  declare
                     Old : constant Beam := Beams (Kept (K).B);
                     NB  : Beam := (C => new Cache'(Old.C.all), Tokens => Old.Tokens,
                                    Logprob => Kept (K).LP, Next => null);
                  begin
                     NB.Tokens.Append (Kept (K).Tok);
                     New_Beams.Append (NB);
                     Caches (K) := NB.C;
                     Toks (K) := Kept (K).Tok;
                  end;
               end loop;
               Step (M, Caches, Toks, Nexts, Ok);
               if not Ok then
                  Free_All (New_Beams);
                  exit;
               end if;
               for K in 1 .. Natural (Kept.Length) loop
                  New_Beams (K).Next := Nexts (K);
               end loop;
               Free_All (Beams);
               Beams := New_Beams;
            end;
         end;
      end loop;
      Free_All (Beams);
      --  Best first (a stable sort), then repeated texts dropped where they
      --  are neighbours, as Vec::sort_by and Vec::dedup_by.
      declare
         Result : Candidate_Vectors.Vector;
      begin
         for K in 2 .. Natural (Done.Length) loop
            declare
               C : constant Candidate := Done (K);
               P : Natural := K;
            begin
               while P > 1 and then C.Score > Done (P - 1).Score loop
                  Done.Replace_Element (P, Done (P - 1));
                  P := P - 1;
               end loop;
               Done.Replace_Element (P, C);
            end;
         end loop;
         for C of Done loop
            if Result.Is_Empty or else Result.Last_Element.Text /= C.Text then
               Result.Append (C);
            end if;
         end loop;
         return Result;
      end;
   end Replies;

end Sermo.Models;
