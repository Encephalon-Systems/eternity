--  Intellectus's tokenizer and prompt layout, and a reading: its own
--  vocabulary and weights, run by Intellectus.Network.
with Intellectus.Network;
with Intellectus.Vocab;

package Intellectus.Reader is
   --  Pieces: a run of letters and digits, or one other character; a piece
   --  after white space (or at the start) carries the mark U+2581. Each is
   --  encoded whole if known, else by its longest known prefixes in turn.
   function Encode (V : Intellectus.Vocab.Vocabulary; Text : String) return Intellectus.Vocab.Ids;

   --  Special tokens are skipped, marks become spaces, leading space goes.
   function Decode (V : Intellectus.Vocab.Vocabulary; T : Intellectus.Vocab.Ids) return String;

   --  [<ctx> Context] <in> Input <read>
   function Prompt (V : Intellectus.Vocab.Vocabulary; Context, Input : String) return Intellectus.Vocab.Ids;

   --  The greedy reading of Input (after Context, which may be empty); empty
   --  when the prompt does not fit the context.
   function Reading (M : Intellectus.Network.Model; Context, Input : String) return String;

end Intellectus.Reader;
