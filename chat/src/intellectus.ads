--  Intellectus, the English-comprehension model, in Ada: the Eternity
--  Edition's port of Encephalon's lexi_test::intellectus. Given a sentence
--  (and, for some questions, an earlier one) it writes a READING: what the
--  sentence says, who a pronoun refers to, whether it follows from the
--  earlier sentence, whether it is ambiguous.
--
--  It must produce the numbers Encephalon's Rust produces from the same
--  weight file: tests/intellectus_parity.sh compares every token id with
--  the Rust runtime. So the arithmetic follows the Rust operation for
--  operation (summation order, no fused multiply-add), and exp, log and
--  tanh are the C library's single-precision functions, which Rust's f32
--  methods call too.
--
--  Intellectus.Unicode   Rust's is_alphanumeric / is_whitespace (generated)
--  Intellectus.Vocab     the vocabulary table and UTF-8 handling
--  Intellectus.Network   the weights and the transformer: a key/value cache
--                        and greedy decoding
--  Intellectus.Reader    the tokenizer, the prompt, and a reading
package Intellectus with Pure is

   --  Special tokens, by id.
   PAD  : constant := 0;
   UNK  : constant := 1;
   CTX  : constant := 2;   --  <ctx>: the earlier sentence follows
   INP  : constant := 3;   --  <in>: the sentence to read follows
   READ : constant := 4;   --  <read>: the reading follows
   STOP : constant := 5;   --  <end>
   Specials : constant := 6;

end Intellectus;
