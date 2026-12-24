--  What Intellectus learns from Aeterna's conversations, kept apart from
--  the model: a low-rank adapter (LoRA) on the top layers' four weight
--  matrices, trained with Discere and saved in its own file. The model's
--  weight file is never written. Each adapted matrix W gains Scale * A * B,
--  A (In x Rank) and B (Rank x Out); B starts at zero, so a new adapter
--  changes nothing.
--
--  Training reads the model's lower layers frozen (Network.Residual, once
--  per example) and runs only the adapted layers on Discere's tape, so a
--  step costs a few of the model's layers, not all twelve.
with Discere.Params;
package Intellectus.Network.Learning is

   Top   : constant := 2;     --  layers adapted, the last ones
   Rank  : constant := 8;
   Scale : constant := 2.0;   --  alpha / rank, alpha 16

   type Adapter is limited private;

   --  A new adapter for M, B zero; deterministic.
   procedure Create (A : in out Adapter; M : Model);

   --  Save to Path (Discere.Persist's format, written atomically), and
   --  restore from it into an adapter Created for the same model shape.
   --  Load raises Format_Error if the file does not fit M.
   procedure Save (A : Adapter; Path : String);
   procedure Load (A : in out Adapter; M : Model; Path : String);

   --  A fingerprint of a model file (FNV-1a over its bytes, in hex): an
   --  adapter is kept beside the fingerprint of the model it was trained
   --  on, and is not applied to any other.
   function Fingerprint (Path : String) return String;

   --  Add the adapter's products into M's weights, in memory only; with
   --  Sign -1.0, take them out again (to replace one adapter by another).
   procedure Merge (M : in out Model; A : Adapter; Sign : Float := 1.0);

   --  One example: the prompt (Reader.Prompt's tokens) and the reply it
   --  should continue with, the stop token included.
   type Example is record
      Prompt, Reply : Ids;
   end record;

   --  The frozen part of an example, computed once: the residual stream
   --  below the adapted layers over Prompt & Reply minus its last token.
   type Prepared is private;
   function Prepare (M : Model; E : Example) return Prepared;
   function Usable (P : Prepared) return Boolean;   --  fits the context
   procedure Release (P : in out Prepared);
   function Rows (P : Prepared) return Natural;   --  tokens a step runs over

   --  Mean cross-entropy of the reply's tokens; with Learn, the gradient
   --  is added to the adapter's (see Step).
   function Loss (A : in out Adapter; M : Model; P : Prepared; Learn : Boolean) return Float;

   --  The log-probabilities after the whole of P's tokens, through the
   --  adapter (for the parity check against Network.Next_Log_Probs).
   function Last_Log_Probs (A : in out Adapter; M : Model; P : Prepared) return Discere.Real_Array;

   --  An AdamW step over the gradients Loss gathered since the last Step,
   --  averaged over Count examples; then the gradients are zeroed.
   procedure Step (A : in out Adapter; Learning_Rate : Float; Count : Positive);

private

   type Mat_Kind is (QKV, O, Up, Down);

   type Pair is record
      A, B : Discere.Params.Param_Id := 1;
   end record;

   type Pairs is array (Mat_Kind) of Pair;
   type Layer_Pairs is array (1 .. Top) of Pairs;

   type Adapter is limited record
      St    : Discere.Params.Store;
      P     : Layer_Pairs;
      First : Natural := 0;   --  the first adapted layer
   end record;

   type Prepared is record
      Stream  : Real_Access;   --  T x D
      Targets : Ids;           --  the tokens to predict, the reply
      T       : Natural := 0;  --  rows of Stream
   end record;

end Intellectus.Network.Learning;
