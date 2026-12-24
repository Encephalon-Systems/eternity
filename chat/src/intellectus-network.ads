--  Intellectus's weights and inference, as Encephalon's
--  lexi_test::intellectus::Model: a decoder-only transformer
--  (pre-LayerNorm, learned positions, causal multi-head
--  attention, tanh-GELU feed-forward, output tied to the token embedding),
--  half-precision weights expanded to single precision. Weights live in
--  Discere's arrays.
with Discere;
with Intellectus.Vocab; use Intellectus.Vocab;

package Intellectus.Network is

   type Config is record
      Vocab, D_Model, Layers, Heads, D_FF, Context : Natural := 0;
   end record;

   type Model is limited private;

   --  Read an Intellectus weight file (magic "INTELLECTUS1"). Raises
   --  Format_Error if it is not one.
   procedure Load (M : in out Model; Path : String);
   Format_Error : exception;

   function Shape (M : Model) return Config;
   function Vocabulary (M : Model) return Vocab.Vocabulary;

   --  Greedy decoding after Prompt: the most likely token each time (ties
   --  to the lower id), up to and not including Stop, at most Max tokens
   --  and never past the context. As Encephalon's
   --  lexi_test::intellectus::Model::greedy.
   function Greedy (M : Model; Prompt : Ids; Stop : Token_Id; Max : Positive) return Ids;

private

   type Log_Probs is array (Natural range <>) of Float;

   type Real_Access is access Discere.Real_Array;

   type Layer is record
      Ln1_G, Ln1_B, Wqkv, Bqkv, Wo, Bo, Ln2_G, Ln2_B, W1, B1, W2, B2 : Real_Access;
   end record;
   type Layer_Array is array (Natural range <>) of Layer;
   type Layer_Access is access Layer_Array;

   type Model is limited record
      C       : Config;
      V       : Vocab.Vocabulary;
      Tok_Emb : Real_Access;
      Pos_Emb : Real_Access;
      Layers  : Layer_Access;
      Lnf_G   : Real_Access;
      Lnf_B   : Real_Access;
   end record;

end Intellectus.Network;
