--  Intellectus, the English-comprehension model, in Ada: the Eternity
--  Edition's port of Encephalon's lexi_test::intellectus. Given a sentence
--  (and, for some questions, an earlier one) it writes a READING: what the
--  sentence says, who a pronoun refers to, whether it follows from the
--  earlier sentence, whether it is ambiguous.
--
--  The network is Sermo's (Sermo.Models runs both); Intellectus has its own
--  weights, vocabulary, tokenizer and prompt layout, here. Independent of
--  Sermo by design: nothing of Sermo's vocabulary or weights is used.
--  tests/intellectus_parity.sh compares every token with the Rust.
with Sermo.Models;
with Sermo.Vocab;

package Intellectus is

   --  Special tokens, by id.
   PAD  : constant := 0;
   UNK  : constant := 1;
   CTX  : constant := 2;   --  <ctx>: the earlier sentence follows
   INP  : constant := 3;   --  <in>: the sentence to read follows
   READ : constant := 4;   --  <read>: the reading follows
   STOP : constant := 5;   --  <end>
   Specials : constant := 6;

   --  Pieces: a run of letters and digits, or one other character; a piece
   --  after white space (or at the start) carries the mark U+2581. Each is
   --  encoded whole if known, else by its longest known prefixes in turn.
   function Encode (V : Sermo.Vocab.Vocabulary; Text : String) return Sermo.Vocab.Ids;

   --  Special tokens are skipped, marks become spaces, leading space goes.
   function Decode (V : Sermo.Vocab.Vocabulary; T : Sermo.Vocab.Ids) return String;

   --  [<ctx> Context] <in> Input <read>
   function Prompt (V : Sermo.Vocab.Vocabulary; Context, Input : String) return Sermo.Vocab.Ids;

   --  The greedy reading of Input (after Context, which may be empty); empty
   --  when the prompt does not fit the context.
   function Reading (M : Sermo.Models.Model; Context, Input : String) return String;

end Intellectus;
