# Intellectus corpus: data sources, licences and changes

Each licensed source is kept in its own files (`data/<source>.*.tsv`), so its
licence travels with it. The downloads are pinned in
`sources/SHA256SUMS`; `sources/convert.py` is the only transformation.

## Original (`data/original.*`)

Written for this corpus: frames, word lists, idioms and readings in
`corpus/*.pl`. Nothing in it is copied from a dataset. Licence: GPLv3, as the
rest of Eternity.

The teacher's word table, `corpus/english_words.pl`, lists nouns, their
plurals and kinds, verbs and adjectives from Encephalon's own lexicon and
taxonomy (the same author's, GPLv3), not from any dataset.

`corpus/chat.pl` (2026-12-28) adds two families, written after a
conversation with Aeterna that Intellectus misread:

- `chat_questions`: what a person asks the listener in conversation. The
  person is "you" in the reading, Aeterna "the listener".
- `passage_people`: a short life story, asked about with the passage's
  pronoun ("What did she do?") and another form of its verb.

Each holds out whole wordings besides the held-out words. Every reading was
checked by Encephalon's grammar engine. Two fixed sentences shared with
older families ("It expects a yes or a no.", "It is not a question about
whether the listener is able to.") are refused by it; that is an engine gap,
and they are kept as the older families have them.

## SNLI (`data/snli.*`)

- Source: The Stanford Natural Language Inference Corpus, version 1.0,
  <https://nlp.stanford.edu/projects/snli/>. Downloaded as Parquet from the
  `stanfordnlp/snli` dataset on Hugging Face (the Stanford host was
  unreachable).
- Licence: Creative Commons Attribution-ShareAlike 4.0
  (<https://creativecommons.org/licenses/by-sa/4.0/>). Creative Commons
  declared BY-SA 4.0 one-way compatible with GPLv3 (8 October 2015).
- Citation: Samuel R. Bowman, Gabor Angeli, Christopher Potts and Christopher
  D. Manning. 2015. A large annotated corpus for learning natural language
  inference. EMNLP.
- Changes:
  - Each premise became the context and its hypothesis the input; the
    label became one of three fixed readings.
  - Pairs without a gold label were dropped.
  - Whitespace was normalised, the first letter capitalised and a final
    full stop added.
  - The training split was subsampled to about 180,000 pairs by hash.
  - The test split became the held-out set.

## PAWS (`data/paws.*`)

- Source: PAWS-Wiki Labeled (Final), <https://github.com/google-research-datasets/paws>,
  as Parquet from `google-research-datasets/paws` on Hugging Face.
- Terms: "The dataset may be freely used for any purpose, although
  acknowledgement of Google LLC ("Google") as the data source would be
  appreciated. The dataset is provided "AS IS" without any warranty, express
  or implied." **Acknowledgement: this data is from Google LLC.** The
  sentences come from Wikipedia.
- Citation: Yuan Zhang, Jason Baldridge and Luheng He. 2019. PAWS: Paraphrase
  Adversaries from Word Scrambling. NAACL.
- Changes:
  - sentence1 became the context and sentence2 the input; the label became
    one of two fixed readings.
  - The tokenisation was undone (spaces before punctuation and in "--").
  - The train and validation splits are used for training; the test split
    is held out.

## WinoGrande (`data/winogrande.*`)

- Source: WinoGrande (XL training set and validation set),
  <https://github.com/allenai/winogrande>, as Parquet from `allenai/winogrande`
  on Hugging Face.
- Licence: CC BY (stated in the repository; CC BY 4.0 on Hugging Face).
- Citation: Keisuke Sakaguchi, Ronan Le Bras, Chandra Bhagavatula and Yejin
  Choi. 2020. WinoGrande: An Adversarial Winograd Schema Challenge at Scale.
  AAAI.
- Changes:
  - The blank was replaced by a pronoun, but only where the grammar is
    unchanged by it: "they" for two named people (never a gendered pronoun
    guessed from a name), followed only by a past tense or a modal; and
    "it" for two things, in place of "the _".
  - Items where neither applies, or where the candidates are not both
    named before the blank, were dropped (about 58% of items).
  - The reading names the referent and restates the sentence with it.
  - The validation split is held out.

## AmbiEnt (`data/ambient.*`)

- Source: <https://github.com/alisawuffles/ambient>, files `AmbiEnt/test.jsonl`
  and `AmbiEnt/dev.jsonl`.
- Licence: Creative Commons Attribution 4.0
  (<https://creativecommons.org/licenses/by/4.0/>).
- Citation: Alisa Liu, Zhaofeng Wu, Julian Michael, Alane Suhr, Peter West,
  Alexander Koller, Swabha Swayamdipta, Noah A. Smith and Yejin Choi. 2023.
  We're Afraid Language Models Aren't Modeling Ambiguity. EMNLP.
- Changes:
  - An ambiguous sentence and its disambiguations became an `ambiguity`
    example that lists each interpretation.
  - Where the interpretations change the inference label, an `inference`
    example says how the answer depends on the reading.
  - Unambiguous items with one label became plain `inference` examples.
  - **AmbiEnt's test split is used for TRAINING** and its dev split is
    held out, so Intellectus's scores on AmbiEnt's own benchmark would
    mean nothing.

## Fig-QA (`data/figqa.*`)

- Source: <https://github.com/nightingal3/fig-qa>, as Parquet from
  `nightingal3/fig-qa` on Hugging Face.
- Licence: MIT (the repository's `LICENSE`; the paper's citation block
  mentions CC BY-SA 4.0, which is also GPLv3-compatible).
- Citation: Emmy Liu, Chenxuan Cui, Kenneth Zheng and Graham Neubig. 2022.
  Testing the Ability of Language Models to Interpret Figurative Language.
  NAACL.
- Changes:
  - Each metaphor became the input, and its correct interpretation the
    reading.
  - Items with a hidden label (the test split) were dropped.
  - The validation split is held out.

## SQuAD 2.0 (`data/squad.*`)

- Source: The Stanford Question Answering Dataset, version 2.0,
  <https://rajpurkar.github.io/SQuAD-explorer/>, as Parquet from
  `rajpurkar/squad_v2` on Hugging Face.
- Licence: Creative Commons Attribution-ShareAlike 4.0
  (<https://creativecommons.org/licenses/by-sa/4.0/>), one-way compatible
  with GPLv3, as SNLI. The passages come from Wikipedia.
- Citation: Pranav Rajpurkar, Robin Jia and Percy Liang. 2018. Know What You
  Don't Know: Unanswerable Questions for SQuAD. ACL.
- Changes:
  - Each question became the input, and a window of the passage around the
    answer the context.
  - The reading is the answer, then the sentences holding it, quoted as the
    evidence ("… The passage says: "…""). Evidence over the word limit was
    dropped.
  - An unanswerable question's reading is a fixed "the passage does not
    say", with a window chosen by a hash of the item's id.
  - Tabs and newlines became spaces; the question was given a final "?".
  - The validation split is held out; an input also in training is dropped
    from it.

## Wizard of Wikipedia (`data/wow.*`)

- Source: Wizard of Wikipedia, from ParlAI,
  <https://github.com/facebookresearch/ParlAI/tree/main/parlai/tasks/wizard_of_wikipedia>
  (`wizard_of_wikipedia.tgz`, pinned in `sources/fetch.sh`).
- Licence: Creative Commons Attribution 4.0
  (<https://creativecommons.org/licenses/by/4.0/>), compatible with GPLv3.
  The knowledge sentences come from Wikipedia.
- Citation: Emily Dinan, Stephen Roller, Kurt Shuster, Angela Fan, Michael
  Auli and Jason Weston. 2019. Wizard of Wikipedia: Knowledge-Powered
  Conversational Agents. ICLR.
- Changes:
  - `sources/wow_extract.py` keeps only each dialogue's topic, its turns,
    and the Wikipedia sentence a wizard marked as used
    (`sources/raw/wow/*.jsonl.xz`); the retrieved passages, personas and
    ratings are dropped.
  - `retelling`: a wizard turn that retells its sentence (most of its
    content words from it) with no claim about the speaker; the context is
    the sentence as `Entry: …`, the input the turn before. Kept only if it
    passes the same check Aeterna's guard makes (`passes_guard`).
  - `conversation`: a reply that is one question, at most 20 words, with no
    number, no "I" or "we", and no name the conversation had not used; the
    context is the turn before last.
  - "i" was capitalised; spacing before punctuation was removed; a final
    period was added where there was none.
  - The `test_random_split` dialogues are held out; train and
    `valid_random_split` are trained on.

## Cleaning (2026-12-28)

`sources/convert.py` cleans the TRAINING rows of every source it makes. The
held-out files are the benchmark a new model is measured on, so they stay
byte-identical to the uncleaned conversion. Their check that no held-out
input is also trained uses the uncleaned training rows.

- **Conflicting labels:** an input (with its context) given two different
  readings is label noise, and every row of it goes. That is 14 rows in
  figqa, 30 in paws, 61 in snli, 17 in squad, 10 in winogrande, and some in
  wow.
- **Spacing:** spaces a tokeniser left before punctuation (" ,", " .",
  " 's", "( ") are written away. That is 56 rows in boolq, 1 in figqa, 71
  in snli, 286 in squad, 170 in winogrande and 685 in wow.
- **wow `retelling`:** a retelling may say only what its entry says. Of its
  content words beyond the allowed list, at most one the entry lacks (a
  tenth in a long one), so a claim made of the question's words goes
  ("Yes, fur is different from human hair."). Reordering is allowed.
  5,419 rows became 5,226.
- **wow `conversation`:** a follow-up question must be well formed (it opens
  with a question word or an auxiliary, after at most a few words like "OK"
  or "So") and ask about something said: one of its content words is in the
  turn before or the one before that. Without this, the family taught a
  reply to anything; v6.4 said "What is the most popular about?" in other
  families. 10,177 rows became 4,870.

## Considered and left out

| Source | Why it was left out |
|---|---|
| BoolQ | CC BY-SA 3.0, which is not GPLv3-compatible. By the owner's decision (2026-12-23) Intellectus v3 is trained on it locally (`sources/convert.py` makes `data/boolq.*` from `sources/fetch.sh`'s download), but its files are not in this repository (`.gitignore`), and its rows are left out of `tokenized/` |
| MAGPIE | Its sentences are drawn from the British National Corpus |
| e-SNLI | Its licence could not be confirmed |
| MultiNLI | Mixed per-genre licences |
| DailyDialog, EmpatheticDialogues | Non-commercial licences |
| Blended Skill Talk | One side's turns were suggested by a model |
| BYU Chit-Chat | Its MIT licence covers the software, not the conversations |
