# Encephalon: Eternity Edition

The Eternity Edition rewrites Encephalon for durability. Its assistant is
**Aeterna**, as Encephalon's is Lexi. Its rules:

- **Prolog wherever practical.** Logic, rules, parsing of fixed phrases, and
  bookkeeping are written in ISO Prolog. The code must run the same on two
  independent systems, [Scryer Prolog](https://github.com/mthom/scryer-prolog)
  and [ada-prolog](https://github.com/Encephalon-Systems/ada-prolog).
- **SPARK, or Ada where SPARK is not practical, for the rest.** This covers
  numerical work, I/O, the clock, persistence and the host.
- **Ported, not reimagined.** Each port must answer exactly as the
  [Encephalon](https://github.com/Encephalon-Systems/Encephalon) Rust it
  replaces. An oracle in the Rust crate (`crates/<crate>/examples/eternity_cases.rs`)
  runs the Rust over a wide set of inputs and writes every answer as a
  Prolog fact. `tests/run.sh` requires the port to reproduce all of them on
  both Prolog systems. Extensions beyond the Rust are kept in separate files
  with their own tests.

## Status

| Component | Rust it replaces | Here | Cases (each on Scryer and ada-prolog) |
|---|---|---|---|
| Chronos | `lexicon_chronos` (dates, intervals, agenda, time ranges) | `prolog/chronos.pl` | 20,980 from the oracle, all passing |
| Chronos, extended | (new) | `prolog/chronos_ext.pl` | Calendar functions are checked against chrono inside the oracle's 20,980; 82 hand-written English cases |
| Arithmetica | `lexicon_arithmetica` (checked i64 sums, exact scaling) | `prolog/arithmetica.pl` | 6,339, all passing |
| Cosmos | `lexicon_cosmos` (placements, containment, doors, routes) | `prolog/cosmos.pl` | 3,306 random scripts, all passing |
| Unicode tables | Rust's `char::to_lowercase`, `char::is_whitespace` | `prolog/unicode.pl` (generated) | Used by the ports above |
| Discere | Burn, as used by `lexi_test` (training) | its own project, [`../discere`](https://github.com/Encephalon-Systems/discere) (Ada; shapes proved in SPARK) | 34 tests: gradient checks for every op, XOR, next-token, saving and resuming exactly |
| Sermo | `lexi::sermo` (the language model's runtime: tokenizer, transformer, scoring, beam search) | [`sermo/`](sermo/) (Ada, on Discere; chat on [Fenestra](https://github.com/Encephalon-Systems/fenestra)) | Bit-exact with Rust: 184 lines of ids, log-probabilities, beam replies and scores, floats compared as bits |
| Aeterna's plans | `lexi::answer::sermo_reply` + `speech` (plans, plan fit, free-text guards, slot words) | [`prolog/aeterna.pl`](prolog/aeterna.pl), host in `sermo/` | Exact on 477 turns: every template × every word (fit verdicts) and every plan reading of Sermo's replies; same on Scryer. Slot words and the free-text grammar check need the grammar engine: measured, [`tests/aeterna`](tests/aeterna/) |
| Aeterna, extended | `lexi::answer` (who she is, what she can do, "I don't know", `dictionary::explain`) | [`prolog/aeterna_ext.pl`](prolog/aeterna_ext.pl); what she knows: [`aeterna_definitions.pl`](prolog/aeterna_definitions.pl) (4,380 of Lexi's definitions, exported by Encephalon) and [`aeterna_knowledge.pl`](prolog/aeterna_knowledge.pl) (the zoology pack, by [`tools/knowledge.sh`](tools/knowledge.sh)) | 31 hand-written cases; the parity test fails if the definitions are stale |
| Aeterna's reasoner | `lexicon_logos::reasoning::Reasoner::is_a`, the `ConceptGraph` walks, `WordNet::exclusive_witness`, `lexi::answer::thinking` (is X a Y?) | [`prolog/aeterna_reason.pl`](prolog/aeterna_reason.pl) over [`aeterna_concepts.pl`](prolog/aeterna_concepts.pl) (Lexi's concept graph, exported by Encephalon) | About 16,800 from the oracle: every pair of the taxonomy's categories and a sample of everything else, each verdict's exact sentence |

The oracle checks catch real bugs. For each component, a bug was planted
on purpose and the cases caught it:

- Chronos: a five-digit year, and an off-by-one in counting weekdays.
- Cosmos: a missing loop check, and a wrong tie order in route search.
- Discere: a wrong tanh derivative.

### Chronos

`chronos.pl` follows `lexicon_chronos` exactly. That includes chrono's
parsing rules:

- leading Unicode whitespace is skipped before each number;
- an unsigned year has at most 4 digits, while a signed year may have any
  number;
- dates must fall between −262143 and 262142;
- Rust's `u64` parsing applies, so "in +3 days" is accepted.

Counts too large for 64 bits are read as digit lists rather than evaluated,
so Scryer (bignums) and ada-prolog (64-bit) agree. The clock (`today`) and
saving an agenda are left to the Ada host.

`chronos_ext.pl` adds the following:

- **Calendar functions:** ISO week, day of the year, adding months (clamped to
  the month's end, as in chrono), the display form, days between two dates,
  and month lengths.
- **English phrases:** yesterday, last friday, this friday, three days ago,
  in a fortnight, in two months, next month, last year, two weeks from now,
  march 5, the 5th of march, and march 5, 2025.
- **Clock times and ranges:** 12-hour times, noon and midnight; for example
  "9am to 10:30am", "from 9 am until noon" and "10pm to midnight".
- **Wording for replies:** "Friday, 1 March 2024", "in 5 days".

### Discere

Discere, the learning library, is its own project in `../discere`, next to
ada-prolog. See its README.

## Running

```sh
tests/run.sh                              # Prolog ports against the Rust, on both systems
```

`tests/run.sh` needs the following:

- the Encephalon workspace, at `../../rust/Lexicon-Grammaticae` or set by
  `ENCEPHALON`, to run the oracles;
- `scryer-prolog` (or `SCRYER`);
- `adaprolog` (or `ADAPROLOG`).

## Not yet ported

In dependency order:

- `lexicon_dialogos`, `lexicon_semantica`, `lexicon_memoria`
- `lexicon_disciplina`, `lexicon_logos`
- the engine: `lexicon-grammaticae`, about 158,000 lines, much of it a
  lexicon that belongs in Prolog as facts
- `lexi`

## Licence

Eternity is licensed under the **GNU General Public License v3.0**, as
Encephalon is. See [LICENSE](LICENSE).
