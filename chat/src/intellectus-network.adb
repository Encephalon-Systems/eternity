with Ada.Characters.Handling;
with Ada.Directories;
with Ada.Exceptions;
with Ada.Streams.Stream_IO;
with Ada.Unchecked_Conversion;
with Ada.Unchecked_Deallocation;
with GNAT.SHA256;
with Interfaces; use Interfaces;
with Interfaces.C;
with System.Multiprocessors;
with Ada.Environment_Variables;
with Weight_Format;

package body Intellectus.Network is

   use Ada.Streams;
   use type Ada.Exceptions.Exception_Id;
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

   --  IEEE half to single precision, as Encephalon's f16_to_f32.
   function F16_To_F32 (H : Unsigned_16) return Float is (To_Float (Weight_Format.Single_Bits (H)));

   function Bytes_Of (S : String) return Stream_Element_Array is
      Result : Stream_Element_Array (1 .. Stream_Element_Offset (S'Length));
   begin
      for I in S'Range loop
         Result (Stream_Element_Offset (I - S'First + 1)) := Character'Pos (S (I));
      end loop;
      return Result;
   end Bytes_Of;
   Intellectus_Magic : constant Stream_Element_Array := Bytes_Of ("INTELLECTUS1");
   --  Matrices in 8-bit groups (Weight_Format.Group), the rest as halves.
   Intellectus_Magic_8 : constant Stream_Element_Array := Bytes_Of ("INTELLECTUS2");

   Max_Token  : constant := 1_024;   --  bytes of one token

   --  Two passes. The first looks at every byte of the file and reserves
   --  nothing a number in it asks for; the second, which copies the weights,
   --  runs only on a file whose every size and value has been checked, so M
   --  is either replaced whole or left as it was.
   procedure Load (M : in out Model; Path : String) is
      use Ada.Streams.Stream_IO;
      type Bytes_Access is access Stream_Element_Array;
      procedure Free is new Ada.Unchecked_Deallocation (Stream_Element_Array, Bytes_Access);
      subtype Wide is Long_Long_Integer;
      Bytes : Bytes_Access;
      File  : File_Type;
      Size  : Stream_Element_Offset := 0;
      At_B  : Stream_Element_Offset := 1;
      C     : Config;
      V     : Vocab.Vocabulary;
      Eight : Boolean := False;

      procedure Refuse (Why : String) with No_Return is
      begin
         raise Format_Error with Path & ": " & Why;
      end Refuse;

      --  Written so that no N can overflow it.
      procedure Need (N : Wide) is
      begin
         if N > Wide (Size - At_B + 1) then
            Refuse ("truncated");
         end if;
      end Need;

      function U32 return Unsigned_32 is
         V : Unsigned_32 := 0;
      begin
         Need (4);
         for K in reverse 0 .. 3 loop
            V := Shift_Left (V, 8) or Unsigned_32 (Bytes (At_B + Stream_Element_Offset (K)));
         end loop;
         At_B := At_B + 4;
         return V;
      end U32;

      function Field (Name : String; Low, High : Natural) return Natural is
         V : constant Unsigned_32 := U32;
      begin
         if V < Unsigned_32 (Low) or else V > Unsigned_32 (High) then
            Refuse (Name & V'Image & " is out of range");
         end if;
         return Natural (V);
      end Field;

      --  <Path>.sha256, as sha256sum writes it, when there is one: the only
      --  way to see a changed weight that is still a plausible number.
      procedure Check_Sum is
         Sum_Path : constant String := Path & ".sha256";
         F        : File_Type;
         Text     : Stream_Element_Array (1 .. 64);
         Last     : Stream_Element_Offset;
         Want     : String (1 .. 64);
      begin
         if not Ada.Directories.Exists (Sum_Path) then
            return;
         end if;
         Open (F, In_File, Sum_Path);
         Ada.Streams.Stream_IO.Read (F, Text, Last);
         Close (F);
         if Last < 64 then
            Refuse ("its checksum file, " & Sum_Path & ", is not one");
         end if;
         for K in Want'Range loop
            Want (K) := Ada.Characters.Handling.To_Lower (Character'Val (Text (Stream_Element_Offset (K))));
         end loop;
         if Want /= GNAT.SHA256.Digest (Bytes.all) then
            Refuse ("does not match its checksum in " & Sum_Path);
         end if;
      exception
         when others =>
            if Is_Open (F) then
               Close (F);
            end if;
            raise;
      end Check_Sum;

      function Halves (N : Natural) return Real_Access is
         R : constant Real_Access := new Real_Array (0 .. N - 1);
      begin
         for K in 0 .. N - 1 loop
            R (K) := F16_To_F32
              (Unsigned_16 (Bytes (At_B)) or Shift_Left (Unsigned_16 (Bytes (At_B + 1)), 8));
            At_B := At_B + 2;
         end loop;
         return R;
      end Halves;

      --  N values in 8-bit groups: a half (the scale), then a signed byte
      --  per value, the value being byte x scale.
      function Grouped (N : Natural) return Real_Access is
         R : constant Real_Access := new Real_Array (0 .. N - 1);
         K : Natural := 0;
      begin
         while K < N loop
            declare
               Scale : constant Float := F16_To_F32
                 (Unsigned_16 (Bytes (At_B)) or Shift_Left (Unsigned_16 (Bytes (At_B + 1)), 8));
               G     : constant Natural := Natural'Min (Weight_Format.Group, N - K);
            begin
               At_B := At_B + 2;
               for J in 0 .. G - 1 loop
                  declare
                     B : constant Integer := Integer (Bytes (At_B + Stream_Element_Offset (J)));
                  begin
                     R (K + J) := Float (if B >= 128 then B - 256 else B) * Scale;
                  end;
               end loop;
               At_B := At_B + Stream_Element_Offset (G);
               K := K + G;
            end;
         end loop;
         return R;
      end Grouped;

      --  A matrix, in the file's format.
      function Matrix (N : Natural) return Real_Access is (if Eight then Grouped (N) else Halves (N));
   begin
      Open (File, In_File, Path);
      Size := Stream_Element_Offset (Ada.Streams.Stream_IO.Size (File));
      if Size < 12 then
         Refuse ("not an Intellectus weight file");
      end if;
      Bytes := new Stream_Element_Array (1 .. Size);
      declare
         Last : Stream_Element_Offset;
      begin
         Ada.Streams.Stream_IO.Read (File, Bytes.all, Last);   --  not Intellectus.READ
         Close (File);
         if Last /= Size then
            Refuse ("could not be read whole");
         end if;
      end;
      if Bytes (1 .. 12) = Intellectus_Magic_8 then
         Eight := True;
      elsif Bytes (1 .. 12) /= Intellectus_Magic then
         Refuse ("not an Intellectus weight file");
      end if;
      Check_Sum;
      At_B := 13;
      C.Vocab := Field ("vocabulary size", Specials, Weight_Format.Max_Vocab);
      C.D_Model := Field ("model width", 1, Weight_Format.Max_Width);
      C.Layers := Field ("number of layers", 1, Weight_Format.Max_Layers);
      C.Heads := Field ("number of heads", 1, Weight_Format.Max_Width);
      C.D_FF := Field ("feed-forward width", 1, 4 * Weight_Format.Max_Width);
      C.Context := Field ("context length", 1, Weight_Format.Max_Vocab);
      if C.D_Model mod C.Heads /= 0 then
         Refuse ("heads do not divide the model width");
      end if;
      --  The weights need this many bytes, whatever the vocabulary's text.
      declare
         Weights : constant Wide :=
           (if Eight then Weight_Format.Weight_Bytes_8 (C.Vocab, C.D_Model, C.Layers, C.D_FF, C.Context)
            else Weight_Format.Weight_Bytes (C.Vocab, C.D_Model, C.Layers, C.D_FF, C.Context));
      begin
         Need (Weights + 4 * Wide (C.Vocab));
         for K in 1 .. C.Vocab loop
            declare
               N : constant Natural := Field ("token length", 0, Max_Token);
               S : String (1 .. N);
            begin
               Need (Wide (N));
               for J in S'Range loop
                  S (J) := Character'Val (Bytes (At_B + Stream_Element_Offset (J) - 1));
               end loop;
               At_B := At_B + Stream_Element_Offset (N);
               --  To_Wide replaces a malformed byte; the Rust refuses it.
               if To_UTF8 (To_Wide (S)) /= S then
                  Refuse ("token" & Natural'Image (K - 1) & " is not UTF-8");
               end if;
               Add (V, To_Wide (S));
            end;
         end loop;
         Need (Weights);
         if Weights < Wide (Size - At_B + 1) then
            Refuse ("trailing bytes");
         end if;
      end;
      --  No infinity or not-a-number: one would spread to every answer.
      --  Every half is checked (in the 8-bit file, each group's scale and
      --  every tensor that is not a matrix) before the model is touched.
      declare
         B : Stream_Element_Offset := At_B;
         D : constant Natural := C.D_Model;
         F : constant Natural := C.D_FF;

         procedure Halves_Ok (N : Natural) is
         begin
            for K in 1 .. N loop
               if (Bytes (B + 1) and 16#7C#) = 16#7C# then
                  Refuse ("a weight is not a number");
               end if;
               B := B + 2;
            end loop;
         end Halves_Ok;

         procedure Matrix_Ok (N : Natural) is
            K : Natural := 0;
         begin
            if not Eight then
               Halves_Ok (N);
               return;
            end if;
            while K < N loop
               Halves_Ok (1);
               B := B + Stream_Element_Offset (Natural'Min (Weight_Format.Group, N - K));
               K := K + Weight_Format.Group;
            end loop;
         end Matrix_Ok;
      begin
         Matrix_Ok (C.Vocab * D);
         Matrix_Ok (C.Context * D);
         for L in 1 .. C.Layers loop
            Halves_Ok (2 * D);
            Matrix_Ok (D * 3 * D);
            Halves_Ok (3 * D);
            Matrix_Ok (D * D);
            Halves_Ok (3 * D);
            Matrix_Ok (D * F);
            Halves_Ok (F);
            Matrix_Ok (F * D);
            Halves_Ok (D);
         end loop;
         Halves_Ok (2 * D);
         pragma Assert (B = Size + 1);
      end;

      M.C := C;
      M.V := V;
      declare
         D : constant Natural := C.D_Model;
         F : constant Natural := C.D_FF;
      begin
         M.Tok_Emb := Matrix (C.Vocab * D);
         M.Pos_Emb := Matrix (C.Context * D);
         M.Layers := new Layer_Array (0 .. C.Layers - 1);
         for L of M.Layers.all loop
            L.Ln1_G := Halves (D);
            L.Ln1_B := Halves (D);
            L.Wqkv := Matrix (D * 3 * D);
            L.Bqkv := Halves (3 * D);
            L.Wo := Matrix (D * D);
            L.Bo := Halves (D);
            L.Ln2_G := Halves (D);
            L.Ln2_B := Halves (D);
            L.W1 := Matrix (D * F);
            L.B1 := Halves (F);
            L.W2 := Matrix (F * D);
            L.B2 := Halves (D);
         end loop;
         M.Lnf_G := Halves (D);
         M.Lnf_B := Halves (D);
      end;
      pragma Assert (At_B = Size + 1);
      Free (Bytes);
   exception
      when E : others =>
         if Is_Open (File) then
            Close (File);
         end if;
         Free (Bytes);
         if Ada.Exceptions.Exception_Identity (E) = Format_Error'Identity then
            raise;
         end if;
         raise Format_Error with Path & ": could not be read (" & Ada.Exceptions.Exception_Name (E) & ")";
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

   ------------------------------------------------------------- the workers

   --  The large products split their OUTPUTS among a few worker tasks and
   --  the caller. Each output is still summed by one thread in the same
   --  order, so the results are bit for bit those of one thread (and of
   --  the Rust model). Decoding is limited by memory bandwidth, which
   --  several cores share better than one.

   type Range_Work is access procedure (First, Last : Natural);

   function Parts_Wanted return Positive is
      Env : constant String := Ada.Environment_Variables.Value ("INTELLECTUS_THREADS", "");
   begin
      if Env /= "" then
         return Positive'Max (1, Integer'Value (Env));
      end if;
      return Positive'Min (4, Positive (System.Multiprocessors.Number_Of_CPUs));
   exception
      when Constraint_Error => return 1;
   end Parts_Wanted;

   Parts : constant Positive := Parts_Wanted;

   protected Pool is
      procedure Expect (N : Natural);
      procedure Finished;
      entry Wait_All;
   private
      Remaining : Natural := 0;
   end Pool;

   protected body Pool is
      procedure Expect (N : Natural) is
      begin
         Remaining := N;
      end Expect;
      procedure Finished is
      begin
         Remaining := Remaining - 1;
      end Finished;
      entry Wait_All when Remaining = 0 is
      begin
         null;
      end Wait_All;
   end Pool;

   --  A slice of a whole prompt's products is accumulated on the stack.
   task type Worker with Storage_Size => 64 * 1024 * 1024 is
      entry Run (Work : Range_Work; First, Last : Natural);
   end Worker;

   task body Worker is
      W    : Range_Work;
      F, L : Natural;
   begin
      loop
         select
            accept Run (Work : Range_Work; First, Last : Natural) do
               W := Work;
               F := First;
               L := Last;
            end Run;
         or
            terminate;
         end select;
         W (F, L);
         Pool.Finished;
      end loop;
   end Worker;

   Workers : array (2 .. Parts) of Worker;

   --  Work (First, Last) over 0 .. Total - 1, in Parts slices; the caller
   --  does the first. Small jobs run on the caller alone.
   procedure Share (Work : Range_Work; Total : Natural; Cost : Natural) is
      Size : constant Natural := (Total + Parts - 1) / Parts;
   begin
      if Parts = 1 or else Cost < 200_000 or else Size = 0 then
         Work (0, Total - 1);
         return;
      end if;
      Pool.Expect (Parts - 1);
      for P in Workers'Range loop
         Workers (P).Run (Work, Natural'Min ((P - 1) * Size, Total),
                          Natural'Min (P * Size, Total) - 1);
      end loop;
      Work (0, Natural'Min (Size, Total) - 1);
      Pool.Wait_All;
   end Share;

   --  Rows * W + Bias, W stored [D_In, D_Out] row-major: each output sums
   --  over the inputs in order, starting from its bias, as the Rust matmul.
   function Matmul (Rows : Matrix; W, Bias : Real_Access; D_Out : Positive) return Matrix is
      pragma Suppress (Index_Check);
      pragma Suppress (Overflow_Check);
      D_In   : constant Natural := Rows'Length (2);
      Result : Matrix (Rows'Range (1), 0 .. D_Out - 1);

      --  One slice of the outputs, summed in a local the compiler can see
      --  does not alias the weights, so the inner loop vectorizes.
      procedure Columns (First, Last : Natural) is
         WA  : Real_Array renames W.all;
         Acc : array (Rows'Range (1), First .. Last) of Float;
      begin
         for R in Rows'Range (1) loop
            for J in First .. Last loop
               Acc (R, J) := Bias (J);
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
                        for J in First .. Last loop
                           Acc (R, J) := Acc (R, J) + Xi * WA (Base + J);
                        end loop;
                     end if;
                  end;
               end loop;
            end;
         end loop;
         for R in Rows'Range (1) loop
            for J in First .. Last loop
               Result (R, J) := Acc (R, J);
            end loop;
         end loop;
      end Columns;
   begin
      Share (Columns'Unrestricted_Access, D_Out, Rows'Length (1) * D_In * D_Out);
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
   procedure Free is new Ada.Unchecked_Deallocation (Discere.Real_Array, Real_Access);

   --  Log-softmax of the tied output layer for one row of H.
   function Log_Probs_Of (M : Model; H : Matrix; R : Positive) return LP_Access is
      pragma Suppress (Index_Check);
      D      : constant Natural := M.C.D_Model;
      Result : constant LP_Access := new Log_Probs (0 .. M.C.Vocab - 1);
      Max    : Float := Float'First;
      Sum    : Float;
      Z      : Float;

      procedure Words (First, Last : Natural) is
      begin
         for V in First .. Last loop
            declare
               Base : constant Natural := V * D;
               S    : Float := M.Tok_Emb (Base) * H (R, 0);
            begin
               for I in 1 .. D - 1 loop
                  S := S + M.Tok_Emb (Base + I) * H (R, I);
               end loop;
               Result (V) := S;
            end;
         end loop;
      end Words;
   begin
      Share (Words'Unrestricted_Access, M.C.Vocab, M.C.Vocab * D);
      for V in Result'Range loop
         Max := Float'Max (Max, Result (V));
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
   --
   --  A cache may appear in several rows: they are consecutive tokens of
   --  that sequence, in row order, so a whole prompt goes through in one
   --  pass and the weights are read once instead of once per token. Each
   --  row's arithmetic is exactly that of feeding its token alone. With
   --  Only_Last, only the last row gets log-probabilities (the output
   --  layer is the largest matrix in the model).
   --
   --  With Stream, only layers 0 .. Last_Layer run and their output, the
   --  residual stream, is copied to Stream (row R at (R - 1) * D); no
   --  log-probabilities are made and the caches' lengths do not move.
   procedure Step (M : Model; Caches : Cache_List; Steps : Token_List;
                   Result : out LP_List; Ok : out Boolean;
                   Only_Last : Boolean := False;
                   Last_Layer : Integer := Integer'Last;
                   Stream : Real_Access := null) is
      D     : constant Natural := M.C.D_Model;
      Heads : constant Natural := M.C.Heads;
      HD    : constant Natural := D / Heads;
      Ctx   : constant Natural := M.C.Context;
      N     : constant Positive := Caches'Length;
      X     : Matrix (1 .. N, 0 .. D - 1);
      Normed : Matrix (1 .. N, 0 .. D - 1);
      Scale : constant Float := 1.0 / Sqrtf (Float (HD));
      --  Row R's position: its cache's length plus the earlier rows that
      --  feed the same cache.
      Pos   : array (1 .. N) of Natural;
   begin
      Ok := False;
      Result := [others => null];
      for R in 1 .. N loop
         Pos (R) := Caches (R).Len;
         for Q in 1 .. R - 1 loop
            if Caches (Q) = Caches (R) then
               Pos (R) := Pos (R) + 1;
            end if;
         end loop;
         if Pos (R) >= Ctx or else Steps (R) >= M.C.Vocab then
            return;
         end if;
      end loop;
      for R in 1 .. N loop
         for I in 0 .. D - 1 loop
            X (R, I) := M.Tok_Emb (Steps (R) * D + I) + M.Pos_Emb (Pos (R) * D + I);
         end loop;
      end loop;
      for LI in M.Layers'Range loop
         exit when LI > Last_Layer;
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
                     Len    : constant Positive := Pos (R) + 1;
                     Scores : array (0 .. Len - 1) of Float;
                  begin
                     for I in 0 .. D - 1 loop
                        C.Keys (Base + Pos (R) * D + I + 1) := QKV (R, D + I);
                        C.Values (Base + Pos (R) * D + I + 1) := QKV (R, 2 * D + I);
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
      if Stream /= null then
         for R in 1 .. N loop
            for I in 0 .. D - 1 loop
               Stream ((R - 1) * D + I) := X (R, I);
            end loop;
         end loop;
         Ok := True;
         return;
      end if;
      for R in 1 .. N loop
         Caches (R).Len := Caches (R).Len + 1;
         if not Only_Last or else R = N then
            Layer_Norm (X, R, M.Lnf_G, M.Lnf_B, Normed);
            Result (R) := Log_Probs_Of (M, Normed, R);
         end if;
      end loop;
      Ok := True;
   end Step;

   --  Run a prompt into a fresh cache.
   procedure Prefill (M : Model; P : Ids; C : out Cache_Access; Next : out LP_Access; Ok : out Boolean) is
   begin
      C := Empty_Cache (M);
      Next := null;
      Ok := not P.Is_Empty;
      if not Ok then
         return;
      end if;
      --  The whole prompt in one pass; only the last token's prediction
      --  is used.
      declare
         N    : constant Positive := Natural (P.Length);
         Rows : constant Cache_List (1 .. N) := [others => C];
         Toks : Token_List (1 .. N);
         Outs : LP_List (1 .. N);
      begin
         for I in 1 .. N loop
            Toks (I) := P (I);
         end loop;
         Step (M, Rows, Toks, Outs, Ok, Only_Last => True);
         if Ok then
            Next := Outs (N);
         end if;
      end;
   end Prefill;

   function Greedy (M : Model; Prompt : Ids; Stop : Token_Id; Max : Positive) return Ids is
      C      : Cache_Access;
      LP     : LP_Access;
      Ok     : Boolean;
      Result : Ids;
      Out_L  : LP_List (1 .. 1);
   begin
      Prefill (M, Prompt, C, LP, Ok);
      if not Ok then
         Free (C);
         Free (LP);
         return Result;
      end if;
      while Natural (Result.Length) < Max
        and then Natural (Prompt.Length) + Natural (Result.Length) < M.C.Context
      loop
         declare
            Best : Token_Id := 0;
         begin
            for V in 1 .. LP'Last loop
               if LP (V) > LP (Best) then
                  Best := V;
               end if;
            end loop;
            exit when Best = Stop;
            Result.Append (Best);
            exit when Natural (Prompt.Length) + Natural (Result.Length) >= M.C.Context;
            Free (LP);
            Step (M, [1 => C], [1 => Best], Out_L, Ok);
            exit when not Ok;
            LP := Out_L (1);
         end;
      end loop;
      Free (C);
      Free (LP);
      return Result;
   end Greedy;

   function Residual (M : Model; Tokens : Ids; Layers : Natural) return Discere.Real_Array is
      N : constant Natural := Natural (Tokens.Length);
      D : constant Natural := M.C.D_Model;
   begin
      if N = 0 or else N > M.C.Context then
         return [1 .. 0 => 0.0];
      end if;
      declare
         C      : Cache_Access := Empty_Cache (M);
         Rows   : constant Cache_List (1 .. N) := [others => C];
         Toks   : Token_List (1 .. N);
         Outs   : LP_List (1 .. N);
         Stream : Real_Access := new Discere.Real_Array (0 .. N * D - 1);
         Ok     : Boolean;
      begin
         for I in 1 .. N loop
            Toks (I) := Tokens (I);
         end loop;
         Step (M, Rows, Toks, Outs, Ok, Last_Layer => Layers - 1, Stream => Stream);
         Free (C);
         declare
            Result : constant Discere.Real_Array := (if Ok then Stream.all else [1 .. 0 => 0.0]);
         begin
            Free (Stream);
            return Result;
         end;
      end;
   end Residual;

   function Next_Log_Probs (M : Model; Tokens : Ids) return Discere.Real_Array is
      C  : Cache_Access;
      LP : LP_Access;
      Ok : Boolean;
   begin
      if Natural (Tokens.Length) > M.C.Context then
         return [1 .. 0 => 0.0];
      end if;
      Prefill (M, Tokens, C, LP, Ok);
      Free (C);
      if not Ok then
         Free (LP);
         return [1 .. 0 => 0.0];
      end if;
      declare
         Result : Discere.Real_Array (0 .. LP'Length - 1);
      begin
         for V in LP'Range loop
            Result (V) := LP (V);
         end loop;
         Free (LP);
         return Result;
      end;
   end Next_Log_Probs;

end Intellectus.Network;
