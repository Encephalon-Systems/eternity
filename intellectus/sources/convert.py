"""Convert the licensed datasets into Intellectus's corpus format.

    python3 -I intellectus/sources/convert.py SRC OUT [SOURCE...]

SRC is the directory fetch.sh filled; OUT receives <source>.train.tsv and
<source>.heldout.tsv, one example per line:

    family TAB context TAB input TAB reading

The conversion is deterministic: the same SRC gives byte-identical files.
Each dataset's licence and the changes made here are listed in ../DATA.md.
Readings use Intellectus's voice (neutral, impersonal, explicit about
uncertainty) and say nothing the dataset's label does not support.
Requires pyarrow for the Parquet files.
"""
import hashlib
import json
import lzma
import re
import sys


# Largest SNLI share kept for training: keeps every file under GitHub's 50 MB
# warning size. Chosen by a hash of the pair, so it is stable and unbiased.
SNLI_TRAIN_MAX = 180_000


def rows(path):
    import pyarrow.parquet as pq   # only the Parquet sources need it
    return pq.read_table(path).to_pylist()


def clean(s):
    s = " ".join(s.replace("\t", " ").split())
    return s


def sentence(s):
    s = clean(s)
    if s and s[0].islower():
        s = s[0].upper() + s[1:]
    if s and s[-1] not in ".!?\"'":
        s += "."
    return s


def keep(key, fraction_num, fraction_den):
    h = int(hashlib.sha256(key.encode()).hexdigest()[:12], 16)
    return h % fraction_den < fraction_num


# --------------------------------------------------------------------------
# SNLI: an earlier statement, and whether the new one follows from it.
# --------------------------------------------------------------------------
NLI = {
    "entailment": "This follows from the earlier statement: if the earlier "
                  "statement is true, this is true as well.",
    "neutral": "This neither follows from nor contradicts the earlier "
               "statement. The earlier statement does not settle whether it is true.",
    "contradiction": "This contradicts the earlier statement: both cannot be "
                     "true of the same situation.",
}
SNLI_LABEL = {0: "entailment", 1: "neutral", 2: "contradiction"}


def snli(src):
    out = {"train": [], "heldout": []}
    for split, dest in (("train", "train"), ("test", "heldout")):
        for r in rows(f"{src}/snli/{split}.parquet"):
            if r["label"] not in SNLI_LABEL:
                continue  # no annotator consensus
            p, h = sentence(r["premise"]), sentence(r["hypothesis"])
            if not p or not h or p == h:
                continue
            out[dest].append(("inference", p, h, NLI[SNLI_LABEL[r["label"]]]))
    # Stable subsample of training pairs.
    train = sorted(set(out["train"]))
    if len(train) > SNLI_TRAIN_MAX:
        n = len(train)
        train = [t for t in train if keep(t[1] + "\t" + t[2], SNLI_TRAIN_MAX, n)]
    out["train"] = train
    return out


# --------------------------------------------------------------------------
# PAWS: the same words, the same meaning or not.
# --------------------------------------------------------------------------
def detok(s):
    s = clean(s)
    s = s.replace(" -- ", "-").replace(" --", "-").replace("-- ", "-")
    s = re.sub(r" ([,.;:!?%)\]])", r"\1", s)
    s = re.sub(r"([(\[$]) ", r"\1", s)
    s = re.sub(r" ('s|'re|'ve|'ll|'d|n't)\b", r"\1", s)
    s = s.replace(" '' ", '" ').replace("`` ", '"').replace(" ''", '"')
    return sentence(s)


PARA = {
    1: "This says the same thing as the earlier sentence, in different words.",
    0: "This does not say the same thing as the earlier sentence, although it "
       "uses almost the same words.",
}


def paws(src):
    out = {"train": [], "heldout": []}
    for split, dest in (("train", "train"), ("validation", "train"), ("test", "heldout")):
        for r in rows(f"{src}/paws/{split}.parquet"):
            a, b = detok(r["sentence1"]), detok(r["sentence2"])
            if a == b:
                continue
            out[dest].append(("paraphrase", a, b, PARA[r["label"]]))
    return out


# --------------------------------------------------------------------------
# WinoGrande: the blank becomes a pronoun where the grammar allows it.
# --------------------------------------------------------------------------
# After "they" (a person) only a past tense or a modal agrees with no change.
OK_AFTER = {"would", "could", "will", "can", "had", "did", "should", "might",
            "must", "didn't", "couldn't", "wouldn't", "won't", "can't", "had",
            "felt", "knew", "thought", "took", "got", "made", "went", "came",
            "saw", "said", "told", "gave", "kept", "left", "lost", "found",
            "won", "ate", "ran", "began", "bought", "brought", "chose", "drove",
            "fell", "forgot", "grew", "held", "heard", "hid", "paid", "put",
            "read", "sat", "sold", "spent", "stood", "taught", "understood",
            "wore", "wrote", "spoke", "slept", "needed", "wanted", "decided"}
# After "it" (a thing) a singular verb agrees as well.
OK_AFTER_IT = OK_AFTER | {"is", "was", "has", "does", "isn't", "wasn't",
                          "hasn't", "doesn't", "seems", "seemed", "looks",
                          "looked", "needs", "fits", "fit", "costs", "cost"}


def winogrande(src):
    out = {"train": [], "heldout": []}
    for split, dest in (("train", "train"), ("validation", "heldout")):
        for r in rows(f"{src}/winogrande/{split}.parquet"):
            s, o1, o2 = clean(r["sentence"]), clean(r["option1"]), clean(r["option2"])
            if r["answer"] not in ("1", "2") or s.count("_") != 1:
                continue
            ans = o1 if r["answer"] == "1" else o2
            pre, post = s.split("_")
            if post.startswith("'") or not post.startswith(" "):
                continue  # a possessive or a glued word
            nxt = post.split()[0].strip(".,;!?").lower() if post.split() else ""
            people = o1[:1].isupper() and o2[:1].isupper()
            things = o1[:1].islower() and o2[:1].islower()
            # Both candidates must be named before the blank.
            if o1 not in pre or o2 not in pre:
                continue
            if people and nxt in OK_AFTER:
                pron, quote, ref = "they", "'They'", ans
                head = pre
            elif things and pre.endswith("the ") and nxt in OK_AFTER_IT:
                pron, quote, ref = "it", "'It'", f"the {ans}"
                head = pre[: -len("the ")]
            else:
                continue
            if head == "" or head.endswith(". "):
                pron = pron.capitalize()
            sent = sentence(head + pron + post)
            meant = sentence(head + ref + post)
            reading = f"{quote} refers to {ref}. The sentence means: {meant}"
            out[dest].append(("pronoun_reference", "", sent, reading))
    return out


# --------------------------------------------------------------------------
# AmbiEnt: what an ambiguous sentence may mean, and what depends on it.
# --------------------------------------------------------------------------
def quoted(s):
    return '"' + sentence(s) + '"'


def ambient(src):
    out = {"train": [], "heldout": []}
    for split, dest in (("test", "train"), ("dev", "heldout")):
        for line in open(f"{src}/ambient/{split}.jsonl", encoding="utf-8"):
            r = json.loads(line)
            p, h = sentence(r["premise"]), sentence(r["hypothesis"])
            dis = r.get("disambiguations") or []
            if r["premise_ambiguous"] and not r["hypothesis_ambiguous"]:
                side, amb = "premise", p
            elif r["hypothesis_ambiguous"] and not r["premise_ambiguous"]:
                side, amb = "hypothesis", h
            else:
                side, amb = None, None
            readings = []
            for d in dis:
                rd = sentence(d[side]) if side else None
                if rd and rd != amb and rd not in [x for x, _ in readings]:
                    readings.append((rd, d["label"]))
            if side and len(readings) >= 2:
                n = {2: "two", 3: "three", 4: "four"}.get(len(readings), str(len(readings)))
                alts = " Or it may mean: ".join(quoted(x) for x, _ in readings)
                out[dest].append(("ambiguity", "", amb,
                                  f"The sentence has {n} possible interpretations. "
                                  f"It may mean: {alts} The intended meaning is unclear."))
                parts = []
                for x, lab in readings:
                    verdict = {"entailment": "this follows from it",
                               "contradiction": "this contradicts it",
                               "neutral": "it does not settle whether this is true"}[lab]
                    if side == "premise":
                        parts.append(f"if the earlier statement means {quoted(x)}, {verdict}")
                    else:
                        v2 = {"entailment": "it follows from the earlier statement",
                              "contradiction": "it contradicts the earlier statement",
                              "neutral": "the earlier statement does not settle it"}[lab]
                        parts.append(f"if this means {quoted(x)}, {v2}")
                if len({lab for _, lab in readings}) > 1:
                    body = "; ".join(parts)
                    out[dest].append(("inference", p, h,
                                      "The answer depends on how the "
                                      + ("earlier statement" if side == "premise" else "sentence")
                                      + " is read: " + body + "."))
            elif not r["premise_ambiguous"] and not r["hypothesis_ambiguous"]:
                labs = [x.strip() for x in r["labels"].split(",")]
                if len(labs) == 1 and labs[0] in NLI:
                    out[dest].append(("inference", p, h, NLI[labs[0]]))
    return out


# --------------------------------------------------------------------------
# Fig-QA: a creative metaphor and what it means.
# --------------------------------------------------------------------------
def figqa(src):
    out = {"train": [], "heldout": []}
    for split, dest in (("train", "train"), ("validation", "heldout")):
        for r in rows(f"{src}/figqa/{split}.parquet"):
            if r["labels"] not in (0, 1) or r.get("valid") == 0:
                continue
            meaning = sentence(r["ending1"] if r["labels"] == 0 else r["ending2"])
            out[dest].append(("figurative", "", sentence(r["startphrase"]),
                              "This is a figure of speech, not a literal description. "
                              f"It means: {meaning}"))
    return out


# --------------------------------------------------------------------------
# Reading tests: a passage, a question about it, and the answer.
# --------------------------------------------------------------------------
# Intellectus reads at most 256 tokens (passage, question and answer
# together), so a SQuAD paragraph is cut to a window of whole sentences
# around the answer, and a BoolQ passage that is too long is dropped (cutting
# it could cut away what the answer rests on). Counted in words.
READ_WORDS = 150        # passage + question + reading
EVIDENCE_WORDS = 45     # the quoted sentence
SQUAD_TRAIN_MAX = 36_000
NOT_SAID = "The passage does not say."


def words(s):
    return len(s.split())


def sentence_spans(text):
    """(start, end) of each sentence: a break after . ! or ? followed by a
    space and a capital, digit or quotation mark."""
    spans, start = [], 0
    for m in re.finditer(r'[.!?]["\')\]]?\s+(?=[A-Z0-9"(])', text):
        spans.append((start, m.end()))
        start = m.end()
    spans.append((start, len(text)))
    return [(a, b) for a, b in spans if text[a:b].strip()]


def answer_text(a):
    a = clean(a).rstrip(",;:")
    if a and a[0].islower():
        a = a[0].upper() + a[1:]
    if a and a[-1] not in ".!?":
        a += "."
    return a


def window(text, spans, lo, hi, budget, seed):
    """Sentences lo..hi plus neighbours, alternately before and after
    (which first by seed), while the passage stays within budget words."""
    take_before = seed % 2 == 0
    while True:
        grew = False
        for side in ((0, 1) if take_before else (1, 0)):
            if side == 0 and lo > 0 and words(text[spans[lo - 1][0]:spans[hi][1]]) <= budget:
                lo -= 1
                grew = True
            elif side == 1 and hi + 1 < len(spans) and words(text[spans[lo][0]:spans[hi + 1][1]]) <= budget:
                hi += 1
                grew = True
        if not grew:
            return clean(text[spans[lo][0]:spans[hi][1]])


def squad(src):
    out = {"train": [], "heldout": []}
    for split, dest in (("train", "train"), ("validation", "heldout")):
        for r in rows(f"{src}/squad/{split}.parquet"):
            text = r["context"].replace("\t", " ").replace("\n", " ")
            q = sentence(r["question"])
            if not q.endswith("?"):
                q = q.rstrip(".") + "?"
            spans = sentence_spans(text)
            seed = int(hashlib.sha256(r["id"].encode()).hexdigest()[:8], 16)
            answers = r["answers"]
            if answers["text"]:
                a0 = answers["answer_start"][0]
                a1 = a0 + len(answers["text"][0])
                lo = next((i for i, (x, y) in enumerate(spans) if x <= a0 < y), None)
                hi = next((i for i, (x, y) in enumerate(spans) if x < a1 <= y), None)
                if lo is None or hi is None:
                    continue
                evidence = clean(text[spans[lo][0]:spans[hi][1]])
                if words(evidence) > EVIDENCE_WORDS:
                    continue
                reading = f'{answer_text(answers["text"][0])} The passage says: "{evidence}"'
            else:
                lo = hi = seed % len(spans)
                reading = NOT_SAID
            budget = READ_WORDS - words(q) - words(reading)
            if words(text[spans[lo][0]:spans[hi][1]]) > budget:
                continue
            passage = window(text, spans, lo, hi, budget, seed)
            out[dest].append(("reading", passage, q, reading))
    train = sorted(set(out["train"]))
    if len(train) > SQUAD_TRAIN_MAX:
        n = len(train)
        train = [t for t in train if keep(t[1] + "\t" + t[2], SQUAD_TRAIN_MAX, n)]
    out["train"] = train
    return out


def boolq(src):
    out = {"train": [], "heldout": []}
    for split, dest in (("train", "train"), ("validation", "heldout")):
        for r in rows(f"{src}/boolq/{split}.parquet"):
            passage = clean(r["passage"])
            q = sentence(r["question"]).rstrip(".") + "?"
            reading = ("Yes" if r["answer"] else "No") + ", according to the passage."
            if words(passage) + words(q) + words(reading) > READ_WORDS:
                continue
            out[dest].append(("reading", passage, q, reading))
    return out


# Wizard of Wikipedia (wow_extract.py keeps the parts used, in raw/wow).
WOW_STOP = set("""a an the of and or to in on at for with by is are was were be been it its it's this
that these those as from but so if then than you he she they them his her their do does did have
has had not no yes very just also really there here what which who when where how about into over
can could would should will may might like one some more most much many""".split())
# A claim about the speaker: Aeterna must not invent a life.
FIRST_PERSON = re.compile(r"\b(i|i'm|im|i've|i'd|i'll|me|my|mine|myself|we|we're|our|us)\b", re.I)


def content_words(s):
    return [w for w in re.findall(r"[a-z0-9']+", s.lower()) if w not in WOW_STOP]


def faithful(reply, sentence):
    """At least 60% of the reply's content words come from the sentence."""
    c = content_words(reply)
    s = set(content_words(sentence))
    return len(c) >= 3 and sum(w in s for w in c) >= 0.6 * len(c)


# The words a retelling may add to its entry and question (the same list
# as Aeterna's guard, prolog/aeterna_ext.pl, and score_talk.py in Encephalon).
RETELL_ALLOWED = set("""kind kinds type sort called known name named also find found lives live living eats eat
eating belongs belong family order simply put every all both thing things one ones mostly usually
often generally actually basically means mean refers refer word part group member members
other another such same either well indeed fact course sure yes true being""".split())


def norm(w):
    w = w.lower().strip("'")
    for suffix in ("'s", "ies", "es", "s", "ed", "ing"):
        if w.endswith(suffix) and len(w) - len(suffix) >= 3:
            stem = w[: -len(suffix)]
            if suffix == "es" and not stem.endswith(("s", "x", "z", "ch", "sh")):
                continue   # "lakes" is "lake" + s
            return stem + ("y" if suffix == "ies" else "")
    return w


def passes_guard(reply, entry, question):
    """What Aeterna's guard accepts: no number or name the entry and the
    question lack, and every content word from them or RETELL_ALLOWED."""
    source = entry + " " + question
    known = {norm(w) for w in re.findall(r"[A-Za-z0-9']+", source)}
    words_ = re.findall(r"[A-Za-z0-9']+", reply)
    for i, w in enumerate(words_):
        if any(c.isdigit() for c in w) and w not in source:
            return False
        if (i > 0 and w[0].isupper() and w not in source and w.lower() not in WOW_STOP and w != "I"
                and norm(w) not in known and w.lower() not in RETELL_ALLOWED):
            return False   # a name the entry lacks (a capital that starts a sentence is a word)
    return all(norm(w) in known or w.lower() in RETELL_ALLOWED
               for w in words_ if w.lower() not in WOW_STOP)


def from_the_entry(reply, entry):
    """A retelling says what the entry says: of its content words (beyond
    RETELL_ALLOWED), at most one the entry lacks, or a tenth of them in a
    long one. "Yes, fur is different from human hair. Fur is also used ..."
    adds a claim made of the question's words, which the entry does not make
    (2026-12-28). Reordering is allowed: "It drains to the Atlantic Ocean."
    answers from "... the Baltic Sea drains ... into the Atlantic"."""
    e = {norm(w) for w in content_words(entry)}
    r = [norm(w) for w in content_words(reply) if w not in RETELL_ALLOWED]
    extra = sum(w not in e for w in r)
    return bool(r) and extra <= max(1, len(r) // 10)


# The words a follow-up question opens with.
QUESTION_OPENERS = set("""what which who whom whose when where why how is are was were do does did can could
would will should have has had may might shall""".split())


# Words a reply may open with before its question.
DISCOURSE = set("ok okay so oh well and but wow cool interesting nice great really hmm yes no".split())


def asks_about(question, before):
    """A follow-up question is well formed (it opens with a question word
    or an auxiliary) and asks about something the other speaker said: one
    of its content words is theirs (in their turn or the one before it).
    Without it, the family taught a reply
    to anything ("What is the most popular about?", 2026-12-28)."""
    ws = re.findall(r"[a-z']+", question.lower())
    while ws and ws[0] in DISCOURSE:   # "OK, when ...", "So what ..."
        ws = ws[1:]
    if not ws or ws[0] not in QUESTION_OPENERS:
        return False
    said = {norm(w) for w in content_words(before)}
    return any(norm(w) in said for w in content_words(question))


def casual(s):
    s = clean(s)
    s = re.sub(r"\bi\b", "I", s)
    return sentence(s)


def wow_dialogues(src, split):
    with lzma.open(f"{src}/wow/{split}.jsonl.xz", "rt", encoding="utf-8") as f:
        for line in f:
            yield json.loads(line)


def wow(src):
    """Two families. retelling: a wizard's turn that retells the Wikipedia
    sentence it used, faithfully and with no claim about the wizard; the
    context is that sentence as an entry, the input the turn before.
    conversation: a reply that asks the other speaker something (one
    question, no claim about the speaker, no number)."""
    out = {"train": [], "heldout": [], "train_all": []}
    for split, dest in (("train", "train"), ("valid", "train"), ("test", "heldout")):
        for d in wow_dialogues(src, split):
            turns = d["turns"]
            for i, t in enumerate(turns):
                text = casual(t["text"])
                if i == 0:
                    before, earlier = f"Tell me about {d['topic']}.", ""
                else:
                    before = casual(turns[i - 1]["text"])
                    earlier = casual(turns[i - 2]["text"]) if i >= 2 else ""
                if FIRST_PERSON.search(text) or FIRST_PERSON.search(t["sentence"]):
                    continue
                if (t["wizard"] and t["sentence"] and faithful(text, t["sentence"]) and not text.endswith("?")
                        and passes_guard(text, t["sentence"], before)):
                    entry = "Entry: " + sentence(t["sentence"])
                    if words(entry) + words(before) + words(text) <= READ_WORDS:
                        row = ("retelling", entry, before, text)
                        if dest == "train":
                            out["train_all"].append(row)
                        if dest == "heldout" or from_the_entry(text, t["sentence"]):
                            out[dest].append(row)
                elif (i > 0 and text.endswith("?") and text.count("?") == 1 and 3 <= words(text) <= 20
                      and not re.search(r"[0-9]", text) and len(re.findall(r"[.!]", text[:-1])) == 0
                      and all(w.strip("?,.!") in before + " " + earlier
                              for j, w in enumerate(text.split()) if j > 0 and w[:1].isupper())
                      ):
                    context = ("Earlier: " + earlier) if earlier else ""
                    if words(context) + words(before) + words(text) <= READ_WORDS:
                        row = ("conversation", context, before, text)
                        if dest == "train":
                            out["train_all"].append(row)
                        if dest == "heldout" or asks_about(text, before + " " + earlier):
                            out[dest].append(row)
    return out


# Spaces a tokeniser left before punctuation (" ,", " .", " 's"): written
# away in TRAINING rows only. The held-out files are the benchmark a new
# model is measured on, and stay as they were (2026-12-28).
def tidy(s):
    s = re.sub(r" ([,.;:!?])(?=\s|$|\")", r"\1", s)
    s = re.sub(r" ('s|'re|'ve|'ll|'d|n't)\b", r"\1", s)
    s = re.sub(r"\( ", "(", s)
    s = re.sub(r" \)", ")", s)
    return s


def without_conflicts(rows):
    """An input (with its context) given two different readings is label
    noise: every row of it goes."""
    readings = {}
    for f, c, i, r in rows:
        readings.setdefault((f, c, i), set()).add(r)
    return [t for t in rows if len(readings[(t[0], t[1], t[2])]) == 1]


def write(outdir, name, out):
    train = sorted(set(without_conflicts(sorted({tuple(tidy(x) for x in t) for t in out["train"]}))))
    held = sorted(set(out["heldout"]))
    #  What training held before the cleaning, so the held-out set stays the
    #  benchmark it was.
    seen = {(c, i) for _, c, i, _ in out["train"]} | {(c, i) for _, c, i, _ in out.get("train_all", [])}
    held = [t for t in held if (t[1], t[2]) not in seen]  # never test on a trained input
    for split, data in (("train", train), ("heldout", held)):
        with open(f"{outdir}/{name}.{split}.tsv", "w", encoding="utf-8", newline="\n") as f:
            for t in data:
                assert all("\t" not in x and "\n" not in x for x in t), t
                f.write("\t".join(t) + "\n")
        print(f"{name:11} {split:8} {len(data):7d}")


def main():
    src, outdir = sys.argv[1], sys.argv[2]
    for name, fn in (("snli", snli), ("paws", paws), ("winogrande", winogrande),
                     ("ambient", ambient), ("figqa", figqa), ("squad", squad), ("boolq", boolq),
                     ("wow", wow)):
        if len(sys.argv) > 3 and name not in sys.argv[3:]:
            continue   # only the sources named
        write(outdir, name, fn(src))


if __name__ == "__main__":
    main()
