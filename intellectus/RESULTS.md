# Intellectus weights

`intellectus.bin` is Intellectus v6.6: the English-comprehension model of
Eternity, Encephalon's port to Prolog and Ada (84.2M parameters, 24
layers, d_model 512, 8 heads, a 16,384-piece vocabulary, a 256-token
context; 8-bit, magic `INTELLECTUS2`, groups of 64 with an f16 scale:
87 MB). It is v6.4 fine-tuned in 16 bits (2,500 steps of 3,000 at
1e-5, from v6.4's f16 weights) with a new family, **combining**: several
facts given as one entry, answered in one sentence that says all of
them and nothing else (`eternity_aeterna.rs`, `add_combined`; rows whose
reading drops a fact are refused). Rounded to 8 bits once, to ship; at
every step the 8-bit file scored level with the 16-bit one.

It does **not** pass the shipping rule (above v6.4): it ships by the
owner's decision, 2026-12-29, for combining. On combining's 88
held-out entries v6.4 reads 0% exactly and v6.6 18.2% (31.8% verdict).
Eternity's retellings already give it entries of several facts (a
definition, its kind, what every member of the class is); in a 19-turn
conversation v6.4 and v6.6 said the same, and where they differed (a
koala) the check refused both wordings. v6.6 reads questions worse than
v6.4 (the questions family 76% to 52%; with the rules off it repeated
itself on "Who wrote the letter?", which v6.4 read). v6.4 is the
previous commit of this file. Lexi does not use it: Lexi's
language model is Sermo (`experiments/sermo/`).

Intellectus reads; it never answers. Given a question it says what the
question asks ("The question asks what a koala eats."), and Aeterna's rules
answer it. Given a passage and a question, it answers with the passage's
words and quotes them as evidence.

- Trainer, evaluator and data: `crates/lexi_test` (`train_intellectus`,
  `evaluate_intellectus`, `intellectus_data`); the corpus, its sources and
  licences are in Eternity's `intellectus/` (README.md, DATA.md).
- Reading tests are scored by `crates/lexi_test/tools/score_reading.py`.
- Eternity's Ada port (`chat/tests/intellectus_parity.sh`) reproduces the
  Rust token for token on these weights: 211 readings, all identical.

## Results

Exact readings on the held-out set, the same 3,336 questions for v6.1,
v6.1.1, v6.3, v6.4 and v6.6 (verdict in brackets), all as 8-bit:

| | v6.1 | v6.1.1 | v6.3 | v6.4 | v6.6 |
|---|---|---|---|---|---|
| all families | 65.3% (72.1%) | 67.8% (74.4%) | 68.7% (75.5%) | 69.3% (75.3%) | 68.9% (74.9%) |
| outside the five the rules read | | | | 72.4% | 71.9% |
| combining (88 held out) | | | | 0% | 18.2% (31.8%) |
| questions | 42% | 30% | 68% | 76% | 52% |
| idioms | 73% | 67% | 77% | 66% | 62% |
| BoolQ | 66% | 68% | 72% | 64% | 63% |
| technical instructions | 23% | 93% | 94% | 86% | 95% |
| comparatives | | 85% | 78% | 89% | 83% |
| relative clauses | 90% | 99% | 94% | 98% | 100% |
| contradictions | 90% | 97% | 93% | 94% | 94% |
| pronoun reference | | 51% | 45% | 59% | 64% |
| control | 38% | 36% | 33% | 38% | 37% |
| paraphrase (PAWS) | | 57% | 53% | 50% | 51% |
| prepositional attachment | | | | 67% | 72% |
| passive | 91% | 88% | 88% | 91% | 91% |
| SQuAD 2.0 | 49% | 51% | 51% | 47% | 50% |

("Outside the five" leaves out the families Eternity's rules now read,
all their sources; v6.4's figure of 69.7% below counted only the
original ones.)

Against v6.1.1, v6.3 reads 112 questions it missed and misses 82 it read.
Without the questions family the two are level (69.2% against 69.0%
exact on the rest). In one recall check after `:learn`, with the rules off,
v6.3 lost what it was told of Mira ("Mira works in Leeds. She works in
Leeds." for "What is Mira's job?"), which v6.1.1 kept; with the rules on,
Aeterna answers from memory and the model is not asked. Idioms, figurative
language, word senses, control and pronoun reference are to move into
Eternity's rules (the owner's decision, 2026-12-28).

v6.4 leaves those five out of its training. On the 2,872 held-out
questions outside them it reads 69.7% exactly (v6.3 68.9%, v6.1.1
67.9%); it gains questions (+8), comparatives (+11), relative clauses and
contradictions, and loses technical instructions (-8), BoolQ (-8), SQuAD
(-4) and PAWS (-3). With the rules reading the five first, the held-out
set scores 73.9%. The five's held-out rows come from the same templates
as the rules' tables, so that figure flatters the rules; on 85 fresh
sentences written for the purpose, the rules then the model read 85% of
the test half, against 32% for v6.3 alone. Recall after `:learn` with
the rules off kept Mira's job again ("Mira is a nurse. She works in
Leeds.").

Earlier:
The v2/v3 table below is history.


Exact readings on the held-out set (100 lines per family; reading tests
1,000 per source), v2 against v3:

| | v2 | v3 |
|---|---|---|
| all families | 29.9% | 56.0% | 69.3% (75.3%) |
| question reading | 76% | 81% |
| reading tests, original passages (answers) | 0% | 94.0% |
| reading tests, SQuAD 2.0 (answers) | 0% | 0% |
| BoolQ yes/no (always "yes": 59.5%) | 0% | 61.6% |
| original technical instructions | 100% | 75% |

Limits: on SQuAD it says "The passage does not say" to 99% of questions
(about half are unanswerable, so abstaining was the cheap way to lower the
loss); it does not copy rare words (names in its evidence quotes, "back up"
in instructions); BoolQ is barely above the majority answer. See
`docs/ENGINEERING_NOTES.md`.
