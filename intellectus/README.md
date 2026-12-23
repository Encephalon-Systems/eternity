# Intellectus: the corpus

Intellectus is the Eternity Edition's English-comprehension model. Its one
job is to understand English and to say, in plain English, what an input
means: which interpretations it allows, what a pronoun refers to, what an
idiom stands for, whether an instruction is complete, and whether statements
contradict each other. It does not answer questions, calculate, or act as a
conversational assistant. Those jobs belong to other components.

This directory holds its training corpus. The model itself, its
configuration and its training are still to come. It is independent of
Sermo, so nothing here comes from Sermo's data (SODA, Topical-Chat, OASST1).

## Format

Every file in `data/` is tab-separated, one example per line:

    family    context    input    reading

- **family** names the phenomenon (for example `pronoun_reference` or
  `instructions`).
- **context** is what was said before, which the input may refer to. It is
  empty when there is none.
- **input** is the English to be understood.
- **reading** is what Intellectus should say about it. The voice is neutral,
  impersonal and concise. It says when something is uncertain ("most
  likely", "the intended meaning is unclear"), and it never claims more
  than the input supports. "I" in an input is the person who wrote it and
  is read as "you"; "you" in an input is the listener.

Each source has a `.train.tsv` and a `.heldout.tsv`. No held-out input
(with its context) occurs in training.

## Sources

| Files | What | Licence |
|---|---|---|
| `original.*` | Written for this corpus: ISO Prolog frames and word lists in `corpus/` | GPLv3, as Eternity |
| `snli.*` | Whether a statement follows from, contradicts, or is independent of an earlier one | CC BY-SA 4.0 |
| `paws.*` | Whether two sentences built from almost the same words mean the same thing | Free use; acknowledge Google |
| `winogrande.*` | Pronoun reference decided by meaning | CC BY |
| `ambient.*` | Ambiguous sentences, each with its possible interpretations | CC BY 4.0 |
| `figqa.*` | Creative metaphors and what they mean | MIT |

Attribution, exact versions and the changes made to each source are in
[DATA.md](DATA.md).

## Everything training reads is kept here

Nothing Intellectus is trained on lives only on one computer:

| Folder | What | Size |
|---|---|---|
| `data/` | The corpus: every example, train and held-out | 73 MB |
| `sources/raw/` | The licensed sets exactly as downloaded, so the corpus can be rebuilt even if a host removes them (`cd sources/raw && sha256sum -c ../SHA256SUMS`) | 34 MB |
| `tokenized/` | What the trainer actually reads, made from `data/` by Encephalon's `lexi_test` example `intellectus_data`: the tokenizer (`vocab.txt`, which the weights depend on), the training and validation rows, and the held-out set, compressed with xz | 12 MB |

`tokenized/SHA256SUMS` holds the checksums of the uncompressed files.
`tokenized/restore.sh` puts them back in Encephalon's
`crates/lexi_test/data/intellectus/` and checks every one.

## The original part

`corpus/*.pl` is ISO Prolog. `build.sh` runs it on **both** Scryer Prolog
and ada-prolog and fails unless the two outputs are byte-identical. It also
fails if any input has two different readings, if a held-out input occurs
in training, or if a file passes 48 MB (GitHub warns at 50 MB and refuses
100 MB).

The families cover the phenomena the design lists for Intellectus:

| Family | Example input | Reading (abridged) |
|---|---|---|
| `pp_attachment` | I saw the man with the telescope. | two interpretations; unclear |
| `pronoun_reference` | Ana thanked Tom because she had been so helpful. | 'She' refers to Tom |
| `instructions` | Move it over there. | incomplete: object and destination not identified |
| `control` | Ana asked Tom to close the window. | Tom is the one expected to close it |
| `passive` | The window was broken. | an event or a state; who did it is not said |
| `relative_clauses` | The dog the cat chased hid. | the cat chased the dog, and the dog hid |
| `ellipsis`, `comparatives` | Ana trusts Ravi more than Tom. | two interpretations |
| `questions` | Do you know why Ana sold the car? | asks for the reason; assumes she sold it |
| `indirect_requests` | Can you pass me the salt? | a polite request, not a question about ability |
| `contradictions` | Ana has never been to Oslo. Ana visited Oslo last year. | the statements contradict each other |
| `scope`, `coordination` | All the guests did not leave early. | two interpretations |
| `idioms`, `figurative` | Tom spilled the beans. | revealed a secret, most likely; could be literal |
| `word_senses` | Ana went to the bank. | two possible meanings |
| `technical` | Merge the branch after you run the tests. | run the tests first, then merge |
| `garden_paths` | The old man the boat. | 'man' is a verb here |
| `time_references` | Let's meet next Friday. | the coming Friday or the one after |
| `missing_reference`, `intent` | Did Tom finish it? | 'It' has not been identified |

Who a pronoun refers to is never inferred from a name. It is settled by
what the sentence says, or reported as unclear.

Held-out examples test generalisation in three ways:

- **Unseen names.** Two names (Priya, Felix) occur only in held-out examples.
- **Unseen words.** A few nouns and verbs occur only in held-out examples
  (`ic_heldout_word/1` in `corpus/lexicon.pl`).
- **Unseen wordings.** Some phrasings are held out ("I need you to …",
  "Using the telescope, I saw …", "The dog which …").

## Rebuilding

```sh
intellectus/build.sh                         # original.* from corpus/*.pl
intellectus/sources/fetch.sh /tmp/src        # the datasets, SHA-256 checked
python3 -I intellectus/sources/convert.py /tmp/src intellectus/data   # needs pyarrow
# or, without downloading, from the copies kept here:
python3 -I intellectus/sources/convert.py intellectus/sources/raw intellectus/data
```

Both steps are deterministic, and `data/SHA256SUMS` records the result.

## Size

The corpus (`data/`) comes to under 80 MB, and every file is under 48 MB.
With the raw sources and the tokenized data, the folder is about 120 MB.
SNLI is subsampled to 180,000 training pairs; the sample is chosen by a
hash of each pair, so it is stable across runs.

## Known limitations

- The original frames are templates. They teach the phenomena, but they
  are less varied than real text, and the licensed sets supply most of the
  natural English.
- Some PAWS pairs are deliberately scrambled and ungrammatical. Their
  reading ("does not say the same thing") is still correct.
- The data is kept as the sources wrote it, without filtering.
