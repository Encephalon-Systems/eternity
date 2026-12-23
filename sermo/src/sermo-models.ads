--  Sermo's weights and inference, as lexi::sermo::Model: a decoder-only
--  transformer (pre-LayerNorm, learned positions, causal multi-head
--  attention, tanh-GELU feed-forward, output tied to the token embedding),
--  half-precision weights expanded to single precision. Weights live in
--  Discere's arrays.
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Discere;
with Sermo.Vocab; use Sermo.Vocab;

package Sermo.Models is

   type Config is record
      Vocab, D_Model, Layers, Heads, D_FF, Context : Natural := 0;
   end record;

   type Model is limited private;

   --  Read a weight file: Sermo's, or Intellectus's (the same network and
   --  layout under its own magic; Intellectus has its own tokenizer, in
   --  the package Intellectus). Raises Format_Error if it is neither.
   procedure Load (M : in out Model; Path : String);
   Format_Error : exception;

   function Shape (M : Model) return Config;
   function Vocabulary (M : Model) return Vocab.Vocabulary;

   --  The token sequence for a turn: the assistant's previous reply (if
   --  any), the user's turn, then the assistant's mark (<lexi>, the token's
   --  name in the weight file); the end kept when it is too long.
   function Prompt (M : Model; Previous : String; Input : String) return Ids;

   type Log_Probs is array (Natural range <>) of Float;

   --  Log-probabilities of the token after Prompt.
   function Next (M : Model; Prompt : Ids) return Log_Probs;

   --  Mean log-probability per token of each reply (and its end) after Prompt.
   type Reply_List is array (Positive range <>) of Unbounded_String;
   type Score_List is array (Positive range <>) of Float;
   function Score_All (M : Model; Prompt : Ids; Replies : Reply_List) return Score_List;

   --  Beam search, as Model::replies: finished replies, best first, with
   --  their mean log-probability per token; a 3-gram never repeats.
   type Candidate is record
      Text  : Unbounded_String;
      Score : Float;
   end record;
   package Candidate_Vectors is new Ada.Containers.Vectors (Positive, Candidate);

   function Replies (M : Model; Prompt : Ids; Width : Positive; Max_Tokens : Positive)
      return Candidate_Vectors.Vector;

   --  Greedy decoding after Prompt: the most likely token each time (ties
   --  to the lower id), up to and not including Stop, at most Max tokens
   --  and never past the context. As Encephalon's
   --  lexi_test::intellectus::Model::greedy.
   function Greedy (M : Model; Prompt : Ids; Stop : Token_Id; Max : Positive) return Ids;

private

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

end Sermo.Models;
