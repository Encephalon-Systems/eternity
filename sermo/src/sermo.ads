--  Sermo, the conversational language model, in Ada: the Eternity
--  Edition's port of lexi::sermo (crates/lexi/src/sermo/ in Encephalon).
--  Lexi speaks through it in Encephalon; Aeterna, here.
--
--  It reads the same weight file (experiments/sermo/sermo.bin) and must
--  produce the same numbers: tests/parity.sh compares every token id,
--  log-probability and beam reply, bit for bit, with the Rust runtime.
--  To make that possible the arithmetic follows the Rust code operation for
--  operation (summation order, no fused multiply-add), and exp, log and
--  tanh are the C library's single-precision functions, which Rust's f32
--  methods call too.
--
--  Sermo.Unicode    Rust's is_alphanumeric / is_whitespace (generated)
--  Sermo.Vocab      the tokenizer: pieces, greedy longest match
--  Sermo.Models     weights, the transformer step, scoring, beam search
package Sermo with Pure is

   --  Special tokens, by id.
   PAD  : constant := 0;
   UNK  : constant := 1;
   USER : constant := 2;
   LEXI : constant := 3;
   EOT  : constant := 4;   --  <end>
   Specials : constant := 5;

end Sermo;
