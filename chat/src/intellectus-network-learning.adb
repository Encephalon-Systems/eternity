with Ada.Numerics.Elementary_Functions;
with Ada.Unchecked_Deallocation;
with Ada.Streams.Stream_IO;
with Interfaces;
with Discere.Shapes; use Discere.Shapes;
with Discere.Graph;  use Discere.Graph;
with Discere.NN;
with Discere.Optim;
with Discere.Persist;

package body Intellectus.Network.Learning is

   use Discere;

   procedure Free is new Ada.Unchecked_Deallocation (Discere.Real_Array, Real_Access);

   function Dims (M : Model; K : Mat_Kind) return Discere.Shapes.Shape is
     (case K is
         when QKV  => (Rows => M.C.D_Model, Cols => 3 * M.C.D_Model),
         when O    => (Rows => M.C.D_Model, Cols => M.C.D_Model),
         when Up   => (Rows => M.C.D_Model, Cols => M.C.D_FF),
         when Down => (Rows => M.C.D_FF, Cols => M.C.D_Model));

   function Weight (L : Layer; K : Mat_Kind) return Real_Access is
     (case K is when QKV => L.Wqkv, when O => L.Wo, when Up => L.W1, when Down => L.W2);

   function Bias (L : Layer; K : Mat_Kind) return Real_Access is
     (case K is when QKV => L.Bqkv, when O => L.Bo, when Up => L.B1, when Down => L.B2);

   procedure Create (A : in out Adapter; M : Model) is
      Gen : Discere.NN.Generator;
   begin
      A.St := (others => <>);
      A.First := M.C.Layers - Top;
      for LI in A.P'Range loop
         for K in Mat_Kind loop
            declare
               S     : constant Discere.Shapes.Shape := Dims (M, K);
               SA    : constant Discere.Shapes.Shape := (Rows => S.Rows, Cols => Rank);
               SB    : constant Discere.Shapes.Shape := (Rows => Rank, Cols => S.Cols);
               Bound : constant Real := 1.0 / Ada.Numerics.Elementary_Functions.Sqrt (Real (S.Rows));
               Init  : Real_Array (0 .. Numel (SA) - 1);
            begin
               for V of Init loop
                  V := Discere.NN.Uniform (Gen, Bound);
               end loop;
               A.P (LI) (K).A := Discere.Params.Add (A.St, SA, Init);
               A.P (LI) (K).B := Discere.Params.Add (A.St, SB, [0 .. Numel (SB) - 1 => 0.0]);
            end;
         end loop;
      end loop;
   end Create;

   procedure Save (A : Adapter; Path : String) is
   begin
      Discere.Persist.Save (A.St, Path);
   end Save;

   procedure Load (A : in out Adapter; M : Model; Path : String) is
   begin
      Create (A, M);
      Discere.Persist.Load (A.St, Path);
   exception
      when Discere.Persist.Format_Error =>
         raise Format_Error with Path & ": not an adapter for this model";
   end Load;

   function Fingerprint (Path : String) return String is
      use Ada.Streams, Ada.Streams.Stream_IO, Interfaces;
      F    : File_Type;
      Buf  : Stream_Element_Array (1 .. 1_048_576);
      Last : Stream_Element_Offset;
      H    : Unsigned_64 := 16#CBF2_9CE4_8422_2325#;
      Hex  : constant String := "0123456789abcdef";
      Out_S : String (1 .. 16);
   begin
      Open (F, In_File, Path);
      while not End_Of_File (F) loop
         Ada.Streams.Stream_IO.Read (F, Buf, Last);
         for I in Buf'First .. Last loop
            H := (H xor Unsigned_64 (Buf (I))) * 16#100_0000_01B3#;
         end loop;
      end loop;
      Close (F);
      for I in reverse Out_S'Range loop
         Out_S (I) := Hex (Natural (H and 15) + 1);
         H := Shift_Right (H, 4);
      end loop;
      return Out_S;
   end Fingerprint;

   procedure Merge (M : in out Model; A : Adapter; Sign : Float := 1.0) is
   begin
      for LI in A.P'Range loop
         for K in Mat_Kind loop
            declare
               S  : constant Discere.Shapes.Shape := Dims (M, K);
               AV : constant Real_Array := Discere.Params.Value (A.St, A.P (LI) (K).A);
               BV : constant Real_Array := Discere.Params.Value (A.St, A.P (LI) (K).B);
               W  : Real_Array renames Weight (M.Layers (A.First + LI - 1), K).all;
            begin
               for I in 0 .. S.Rows - 1 loop
                  for J in 0 .. S.Cols - 1 loop
                     declare
                        Acc : Real := 0.0;
                     begin
                        for R in 0 .. Rank - 1 loop
                           Acc := Acc + AV (I * Rank + R) * BV (R * S.Cols + J);
                        end loop;
                        W (I * S.Cols + J) := W (I * S.Cols + J) + Sign * Scale * Acc;
                     end;
                  end loop;
               end loop;
            end;
         end loop;
      end loop;
   end Merge;

   function Prepare (M : Model; E : Example) return Prepared is
      Tokens : Ids := E.Prompt;
      Result : Prepared;
   begin
      if E.Prompt.Is_Empty or else E.Reply.Is_Empty then
         return Result;
      end if;
      for I in 1 .. Natural (E.Reply.Length) - 1 loop
         Tokens.Append (E.Reply (I));
      end loop;
      declare
         S : constant Real_Array := Residual (M, Tokens, M.C.Layers - Top);
      begin
         if S'Length = 0 then
            return Result;
         end if;
         Result.Stream := new Real_Array'(S);
         Result.T := Natural (Tokens.Length);
         Result.Targets := E.Reply;
      end;
      return Result;
   end Prepare;

   function Usable (P : Prepared) return Boolean is (P.Stream /= null);

   function Rows (P : Prepared) return Natural is (P.T);

   procedure Release (P : in out Prepared) is
   begin
      Free (P.Stream);
      P.T := 0;
      P.Targets.Clear;
   end Release;

   --  The adapted layers, the final norm and the tied output over the last
   --  Rows rows of P's stream: logits, Rows x Vocab.
   function Forward (G : in out Tape; A : Adapter; M : Model; P : Prepared; Rows : Positive) return Tensor is
      D   : constant Positive := M.C.D_Model;
      HD  : constant Positive := D / M.C.Heads;
      T   : constant Positive := P.T;
      X   : Tensor := Input (G, (Rows => T, Cols => D), P.Stream.all);

      function Vec (V : Real_Access) return Tensor is
        (Input (G, (Rows => 1, Cols => V'Length), V.all));

      function Norm (X : Tensor; Gain, B : Real_Access) return Tensor is
        (Add_Row (G, Mul_Row (G, Normalize (G, X), Vec (Gain)), Vec (B)));

      function Linear (X : Tensor; L : Layer; K : Mat_Kind; Pr : Pair) return Tensor is
         Base : constant Tensor :=
           Add_Row (G, Matmul (G, X, Input (G, Dims (M, K), Weight (L, K).all)), Vec (Bias (L, K)));
         Low  : constant Tensor :=
           Matmul (G, Matmul (G, X, Var (G, A.St, Pr.A)), Var (G, A.St, Pr.B));
      begin
         return Add (G, Base, Graph.Scale (G, Low, Learning.Scale));
      end Linear;

      Mask : Real_Array (0 .. T * T - 1);
   begin
      for R in 0 .. T - 1 loop
         for C in 0 .. T - 1 loop
            Mask (R * T + C) := (if C <= R then 0.0 else -1.0E9);
         end loop;
      end loop;
      declare
         Causal : constant Tensor := Input (G, (Rows => T, Cols => T), Mask);
         Inv    : constant Real := 1.0 / Ada.Numerics.Elementary_Functions.Sqrt (Real (HD));
      begin
         for LI in A.P'Range loop
            declare
               L   : Layer renames M.Layers (A.First + LI - 1);
               QKV : constant Tensor := Linear (Norm (X, L.Ln1_G, L.Ln1_B), L, Learning.QKV, A.P (LI) (Learning.QKV));
               Att : Tensor;
            begin
               for H in 0 .. M.C.Heads - 1 loop
                  declare
                     Q : constant Tensor := Slice_Cols (G, QKV, H * HD, HD);
                     K : constant Tensor := Slice_Cols (G, QKV, D + H * HD, HD);
                     V : constant Tensor := Slice_Cols (G, QKV, 2 * D + H * HD, HD);
                     S : constant Tensor :=
                       Softmax (G, Add (G, Graph.Scale (G, Matmul (G, Q, Transpose (G, K)), Inv), Causal));
                     O : constant Tensor := Matmul (G, S, V);
                  begin
                     Att := (if H = 0 then O else Concat_Cols (G, Att, O));
                  end;
               end loop;
               X := Add (G, X, Linear (Att, L, Learning.O, A.P (LI) (Learning.O)));
               X := Add (G, X, Linear (Gelu (G, Linear (Norm (X, L.Ln2_G, L.Ln2_B), L, Up, A.P (LI) (Up))),
                                       L, Down, A.P (LI) (Down)));
            end;
         end loop;
      end;
      declare
         V    : constant Positive := M.C.Vocab;
         EmbT : Real_Access := new Real_Array (0 .. D * V - 1);
         Out_T : Tensor;
      begin
         for W in 0 .. V - 1 loop
            for I in 0 .. D - 1 loop
               EmbT (I * V + W) := M.Tok_Emb (W * D + I);
            end loop;
         end loop;
         Out_T := Input (G, (Rows => D, Cols => V), EmbT.all);
         Free (EmbT);
         return Matmul (G, Norm (Slice_Rows (G, X, T - Rows, Rows), M.Lnf_G, M.Lnf_B), Out_T);
      end;
   end Forward;

   function Loss (A : in out Adapter; M : Model; P : Prepared; Learn : Boolean) return Float is
      G       : Tape;
      R       : constant Positive := Natural (P.Targets.Length);
      Targets : Index_Array (0 .. R - 1);
   begin
      for I in Targets'Range loop
         Targets (I) := P.Targets (I + 1);
      end loop;
      declare
         L : constant Tensor := Cross_Entropy (G, Forward (G, A, M, P, R), Targets);
         V : constant Float := Item (G, L);
      begin
         if Learn then
            Backward (G, L, A.St);
         end if;
         Clear (G);
         return V;
      end;
   end Loss;

   function Last_Log_Probs (A : in out Adapter; M : Model; P : Prepared) return Discere.Real_Array is
      G : Tape;
   begin
      declare
         L : constant Tensor := Log_Softmax (G, Forward (G, A, M, P, 1));
         V : constant Real_Array := Value (G, L);
      begin
         Clear (G);
         return V;
      end;
   end Last_Log_Probs;

   procedure Step (A : in out Adapter; Learning_Rate : Float; Count : Positive) is
      Opt : constant Discere.Optim.AdamW := (Learning_Rate => Learning_Rate, Weight_Decay => 0.0, others => <>);
   begin
      for It of A.St.Items loop
         for V of It.Grad.all loop
            V := V / Real (Count);
         end loop;
      end loop;
      Discere.Optim.Step (Opt, A.St);
      Discere.Params.Zero_Grad (A.St);
   end Step;

end Intellectus.Network.Learning;
