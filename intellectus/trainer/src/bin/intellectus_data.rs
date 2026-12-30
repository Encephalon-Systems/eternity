//! Build Intellectus's vocabulary and training rows from its corpus.
//!
//!     cargo run --release --bin intellectus_data
//!
//! Reads `intellectus/data/<source>.{train,heldout}.tsv` (INTELLECTUS_CORPUS
//! overrides). Writes into
//! `intellectus/work/` (ignored by git):
//!
//! - `vocab.txt`: one token per line (MARK starts a word);
//! - `train.u16` and `valid.u16`: rows of CONTEXT little-endian u16, each one
//!   example padded with 0, preceded by a u16 giving the `<read>` index;
//! - `heldout.tsv`: every held-out example, for `evaluate_intellectus`.
//!
//! The small sources are repeated (REPEAT) so the large ones do not drown
//! them; the vocabulary is built from training text only; the shuffle is
//! deterministic.
//!
//! INTELLECTUS_DATA_OUT=<dir> writes there instead.
//!
//! INTELLECTUS_VOCAB=<vocab.txt> keeps an existing vocabulary instead of
//! building one, so a trained checkpoint can go on learning from new data
//! (INTELLECTUS_RESUME): its embedding rows keep their tokens.
//!
//! INTELLECTUS_FOCUS=<source/family,...> with INTELLECTUS_FOCUS_SHARE=<f>
//! (default 0.3) is for a fine-tune (v6.2, 2026-12-27): the named families'
//! rows are repeated until they make up that share of the training rows,
//! split evenly between the families, and everything else stays as it was,
//! so what the model already knows keeps being seen.
//!
//! INTELLECTUS_DROP=<source/family,...> (v6.4, 2026-12-28) leaves the named
//! families out of training and validation, reworded and drilled rows
//! included: Eternity's rules read them now, not the model (the owner's
//! decision). They stay in `heldout.tsv`, so they are still scored.

use std::collections::{HashMap, HashSet};
use std::io::Write;
use std::path::PathBuf;

use intellectus::{pieces, sequence, Vocab, MARK, SPECIALS};

const CONTEXT: usize = 256;
const VOCAB: usize = 16_384;
const WORDS: usize = 12_000;
const MIN_WORD: usize = 8;
/// Repeats per source in training.
const REPEAT: &[(&str, usize)] =
    &[("original", 3), ("snli", 1), ("paws", 1), ("winogrande", 2), ("ambient", 1), ("figqa", 2), ("knowledge", 2),
      ("squad", 1), ("boolq", 2), ("wow", 2)];

/// AmbiEnt was repeated 4 times until v4.2: v4 answered comparatives in its
/// format ("It may mean: ..."), the inputs being alike in shape.
///
/// Extra repeats for a row, on top of its source's (Intellectus v4). v3
/// answered 99% of SQuAD with "The passage does not say": abstaining was
/// the cheap way down when copying a span is hard, so an answerable row
/// counts three times. The technical instructions, which v3 lost (100% to
/// 75%) while v2 had them, count three times too.
fn weight(source: &str, e: &Example) -> usize {
    match source {
        // v4.5.1: four (v4.5 lost three points of SQuAD to v3).
        "squad" if e.reading != "The passage does not say." => 4,
        "original" if e.family == "technical" => 3,
        // v4 copied names badly in these (comparatives 93% -> 29%, "Julia
        // stole the bicycle" for "stolen by Arjun"); the follow-up round
        // (v4.1) leans on them. Reading is already the largest family.
        // v4.2 showed weighting them cannot help: it repeats the same names.
        // v4.3 drills them with swapped names instead (`DRILL`).
        "original" if matches!(e.family.as_str(), "comparatives" | "contradictions" | "passive" | "control") => 1,
        "original" if e.family == "reading" => 2,
        _ => 1,
    }
}
/// The name-swap drill (v4.3). The corpus already replaces every trained
/// name by one of ~180 pool names (`ic_name_pool`, Eternity's
/// `intellectus/corpus/lexicon.pl`), and the held-out set uses names never
/// trained. After 30,000 more steps on the same pool, v4.2 answered an unseen
/// name with a pool name ("Sara and Diego both believe Priya" for Hana):
/// it had learned the pool, not copying. The drill swaps the pool names of a
/// row for names made of syllables, fresh for each row, so copying is the
/// only way to read it. A made name is never a vocabulary word (so not a
/// common English word), a pool name or a corpus name.
fn pool_names(corpus: &std::path::Path) -> Vec<String> {
    let path = corpus.join("../corpus/lexicon.pl");
    let text = std::fs::read_to_string(&path).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
    let start = text.find("ic_name_pool([").expect("ic_name_pool in lexicon.pl");
    let end = start + text[start..].find("]).").expect("the pool's end");
    text[start..end].split('\'').skip(1).step_by(2).map(str::to_owned).collect()
}

/// A made name: two or three syllables, from `seed`.
fn made_name(seed: &mut u64) -> String {
    const ONSETS: &[&str] =
        &["b", "d", "f", "g", "h", "k", "l", "m", "n", "p", "r", "s", "t", "v", "z", "sh", "ch", "br", "tr", "kw", "y", "j"];
    const VOWELS: &[&str] = &["a", "e", "i", "o", "u", "ai", "ei", "ou"];
    const CODAS: &[&str] = &["", "", "", "n", "l", "r", "s", "m"];
    let mut next = |n: usize| {
        *seed ^= *seed << 13;
        *seed ^= *seed >> 7;
        *seed ^= *seed << 17;
        (*seed % n as u64) as usize
    };
    let syllables = 2 + next(2);
    let mut name = String::new();
    for i in 0..syllables {
        name.push_str(ONSETS[next(ONSETS.len())]);
        name.push_str(VOWELS[next(VOWELS.len())]);
        if i + 1 == syllables {
            name.push_str(CODAS[next(CODAS.len())]);
        }
    }
    let mut cs = name.chars();
    cs.next().map(|c| c.to_uppercase().chain(cs).collect()).unwrap_or_default()
}

/// Drilled copies per row that names a pool name: the families v4 lost get
/// more.
fn drill(source: &str, e: &Example) -> usize {
    match source {
        // v4.5: control is the family no run has held against v3 (the
        // answer comes back with the sentence's opening still on it). Eight
        // did not move it: the misses are a held-out VERB, not names
        // (`VERB_DRILL`), so v4.5.1 is back to three.
        "original" if e.family == "control" => 3,
        "original" if matches!(e.family.as_str(), "comparatives" | "contradictions" | "passive") => 3,
        "original" => 1,
        _ => 0,
    }
}

/// The verb drill (v4.5.1). Training's object-control rows use six verbs;
/// the held-out set is mostly a seventh, and v4.5 read it as part of the
/// subject ("Amara encouraged Diego is the one expected to ..."): it had
/// learned the six verbs, not that the word after the first name is the
/// verb. Each row "A <verb> B to ..." gets copies with another verb, the
/// reading saying what that verb makes B. The held-out verb is not among
/// them (`main` asserts it), nor any verb the held-out rows use.
const VERB_DRILL: &[(&str, &str)] = &[
    ("urged", "expected"), ("advised", "expected"), ("begged", "expected"), ("invited", "expected"),
    ("pressed", "expected"), ("implored", "expected"), ("prompted", "expected"), ("nudged", "expected"),
    ("coaxed", "expected"), ("challenged", "expected"), ("instructed", "expected"), ("ordered", "expected"),
    ("directed", "expected"), ("pushed", "expected"), ("signalled", "expected"), ("warned", "expected"),
    ("authorised", "permitted"), ("permitted", "permitted"), ("enabled", "permitted"), ("cleared", "permitted"),
    ("compelled", "made"), ("obliged", "made"), ("pressured", "made"), ("required", "made"),
];
/// The verbs the corpus's object-control rows use, with their readings.
const CONTROL_VERBS: &[&str] = &["allowed", "asked", "forced", "persuaded", "reminded", "told"];
/// Verb-drilled copies per object-control row.
const VERB_COPIES: usize = 3;

/// A copy of the object-control row `e` with another verb, or None if `e`
/// is not "A <verb> B to ..." read as "B is the one <word> to ...".
fn verb_drilled(e: &Example, seed: &mut u64) -> Option<Example> {
    let w: Vec<&str> = e.input.split(' ').collect();
    if e.family != "control" || w.len() < 4 || !CONTROL_VERBS.contains(&w[1]) || w[3] != "to" {
        return None;
    }
    let r: Vec<&str> = e.reading.split(' ').collect();
    if r.len() < 6 || r[0] != w[2] || r[1..4] != ["is", "the", "one"] {
        return None;
    }
    *seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
    let (verb, word) = VERB_DRILL[(*seed >> 33) as usize % VERB_DRILL.len()];
    let input = [&[w[0], verb][..], &w[2..]].concat().join(" ");
    let reading = [&r[..4], &[word][..], &r[5..]].concat().join(" ");
    Some(Example { family: e.family.clone(), context: e.context.clone(), input, reading })
}

/// The construction drills (v4.5.2). `intellectus_gaps` found that the
/// corpus holds back one WORDING per family (`HELD_OUT_WORDINGS`) and that
/// v4.5 scored ~0% on it against 100% on the trained wordings: it had
/// learned the frames, not that a frame can vary. Each drill rewords
/// training rows with wordings that are neither trained nor held out, and
/// keeps their reading, so the rule is taught and the held-out wording
/// still tests it. `main` asserts that no drilled row uses a held-out
/// wording or a held-out word (`ic_heldout_word`).
const HELD_OUT_WORDINGS: &[&str] = &[
    "Because ", "I wonder ", "Using the ", "Everyone knew that ", "Do you think you could ", "I need you to ",
    "Would you be able to ", "First ",
];
/// Held-out wordings inside an input, by family: the "got" passive.
const HELD_OUT_INNER: &[(&str, &str)] = &[("passive", " got ")];
/// Two steps in order, worded neither as training ("A before you B", "B
/// after you A") nor as the held-out "First A, then B" (v6.1.1: v6.1 copied
/// B into both slots of the held-out wording, technical 75% -> 25%).
const SEQUENCES: &[(&str, &str)] = &[
    ("", ", and then "), ("", ". After that, "), ("", ", and after that, "), ("To begin, ", "; next, "),
    ("Step one: ", ". Step two: "), ("", ". Next, "), ("", ", and once that is done, "),
];
/// A passive with an adverb before the participle (v6.1.1: the teacher's
/// "The X was V by the Y" rows taught v6.1 to read the held-out "got"
/// passive with a noun phrase in both slots, passive 100% -> 91%).
const PASSIVE_ADVERBS: &[&str] = &["quietly", "quickly", "finally", "already", "eventually", "recently", "suddenly"];
/// Pronoun reference: the clause first, with another word than the held-out
/// "Because".
const FRONTED_BECAUSE: &[&str] = &["Since", "As"];
/// Indirect questions worded as statements (held out: "I wonder").
const STATEMENT_ASKS: &[&str] = &["I would like to know", "I want to know", "I'd love to know", "I'm curious"];
/// The instrument first (held out: "Using the").
const FRONTED_TOOL: &[&str] = &["With the", "Holding the"];
/// An idiom in a reported clause (held out: "Everyone knew that").
const REPORTED: &[&str] = &["It was clear that", "Someone said that", "We heard that", "Nobody doubted that"];
/// Requests worded another way (held out: "Do you think you could").
const ASKING: &[&str] = &["Is there any chance you could", "Could you possibly", "Would you kindly", "Any chance you could"];
/// Instructions and requests worded another way (held out: "I need you
/// to", "Would you be able to").
const TELLING: &[(&str, &str)] = &[
    ("I want you to", "."), ("I'd like you to", "."), ("Make sure you", "."),
    ("Is it possible for you to", "?"), ("Would you be willing to", "?"), ("Are you free to", "?"),
];
/// Skills the corpus trains, and others for the ellipsis drill (held out:
/// "juggle").
const TRAINED_SKILLS: &[&str] =
    &["cook", "drive", "fix a car", "knit", "play chess", "read music", "ride a horse", "sing", "ski", "speak French", "swim"];
const NEW_SKILLS: &[&str] = &[
    "paint", "whistle", "skate", "sew", "dance", "surf", "row a boat", "tie a knot", "bake bread", "play the drums",
    "fly a kite", "climb a rope",
];

fn pick<'a>(from: &[&'a str], seed: &mut u64) -> &'a str {
    *seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
    from[(*seed >> 33) as usize % from.len()]
}

/// `text` with its first letter lowercase, unless it starts with "I " or a
/// name (a capital not at a sentence-initial article or verb).
fn lower_first(text: &str) -> String {
    let first = text.split(' ').next().unwrap_or("");
    let ordinary = ["The", "A", "An", "It", "Move", "Put", "Give", "Send", "Take", "Bring", "Carry", "Place", "Push"];
    if ordinary.contains(&first) {
        let mut cs = text.chars();
        cs.next().map(|c| c.to_lowercase().chain(cs).collect()).unwrap_or_default()
    } else {
        text.to_string()
    }
}

/// `text` with `phrase` replaced where a comma or full stop follows it.
fn swap_phrase(text: &str, phrase: &str, by: &str) -> String {
    text.replace(&format!(" {phrase},"), &format!(" {by},")).replace(&format!(" {phrase}."), &format!(" {by}."))
}

/// A reworded copy of the training row `e`, or None if no drill fits it.
fn construction_drilled(e: &Example, seed: &mut u64) -> Option<Example> {
    let make = |input: String, reading: String| {
        Some(Example { family: e.family.clone(), context: e.context.clone(), input, reading })
    };
    let input = e.input.as_str();
    match e.family.as_str() {
        "control" => verb_drilled(e, seed),
        "pronoun_reference" => {
            let body = input.strip_suffix('.')?;
            let (head, sub, clause) = [" because ", " after ", " until ", " when "]
                .iter()
                .find_map(|s| body.split_once(s).map(|(h, c)| (h, s.trim(), c)))?;
            if !["he ", "she ", "it ", "they "].iter().any(|p| clause.starts_with(p)) {
                return None;
            }
            let fronted = match sub {
                "because" => pick(FRONTED_BECAUSE, seed).to_string(),
                s => s[..1].to_uppercase() + &s[1..],
            };
            make(format!("{fronted} {clause}, {}.", lower_first(head)), e.reading.clone())
        }
        "questions" => {
            let rest = input.strip_prefix("Do you know ")?.strip_suffix('?')?;
            let asked = e.reading.strip_prefix("Although it is worded as a yes-or-no question, it asks for ")?;
            make(
                format!("{} {rest}.", pick(STATEMENT_ASKS, seed)),
                format!("Although it is a statement, it indirectly asks for {asked}"),
            )
        }
        "pp_attachment" => {
            let body = input.strip_suffix('.')?;
            let (clause, tool) = body.rsplit_once(" with the ")?;
            let reading = if e.reading.contains(" used the ") && !e.reading.contains("interpretations") {
                e.reading.clone()
            } else {
                // "... R may have used the I to Base the P, or ...": the
                // instrument first settles it.
                let (_, after) = e.reading.split_once("interpretations. ")?;
                let (used, _) = after.split_once(", or ")?;
                used.replacen(" may have used ", " used ", 1) + "."
            };
            if e.reading.contains(" who had ") {
                return None;
            }
            make(format!("{} {tool}, {}.", pick(FRONTED_TOOL, seed), lower_first(clause)), reading)
        }
        "idioms" => {
            let plain = e.reading.strip_suffix("; it is not meant literally.")?;
            let frame = pick(REPORTED, seed);
            make(format!("{frame} {}", lower_first(input)), format!("{frame} {}.", lower_first(plain)))
        }
        "indirect_requests" => {
            if !e.reading.starts_with("This is a polite request for the listener") {
                return None;
            }
            let rest = ["Can you ", "Could you ", "Would you "].iter().find_map(|p| input.strip_prefix(p))?;
            make(format!("{} {rest}", pick(ASKING, seed)), e.reading.clone())
        }
        "ellipsis" => {
            let skill = TRAINED_SKILLS.iter().find(|s| e.reading.contains(&format!(" {s}.")))?;
            let by = pick(NEW_SKILLS, seed);
            make(swap_phrase(input, skill, by), swap_phrase(&e.reading, skill, by))
        }
        "instructions" => {
            let rest = ["This is an instruction to ", "This is a polite request to "]
                .iter()
                .find_map(|o| e.reading.strip_prefix(o))?;
            let vp = ["Please ", "Could you ", "Can you "]
                .iter()
                .find_map(|p| input.strip_prefix(p))
                .unwrap_or(input)
                .trim_end_matches(['.', '?']);
            let (wording, end) = TELLING[{
                *seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
                (*seed >> 33) as usize % TELLING.len()
            }];
            let open = if end == "?" { "This is a polite request to " } else { "This is an instruction to " };
            make(format!("{wording} {}{end}", lower_first(vp)), format!("{open}{rest}"))
        }
        "technical" => {
            let steps = e.reading.strip_prefix("This is an instruction to ")?.strip_suffix('.')?;
            let (a, b) = steps.split_once(" first, and then ")?;
            let (open, mid) = SEQUENCES[{
                *seed = seed.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
                (*seed >> 33) as usize % SEQUENCES.len()
            }];
            let a = if open.is_empty() { a[..1].to_uppercase() + &a[1..] } else { a.to_string() };
            let b = if mid.ends_with(". ") { b[..1].to_uppercase() + &b[1..] } else { b.to_string() };
            make(format!("{open}{a}{mid}{b}."), e.reading.clone())
        }
        "passive" => {
            let (head, rest) = input.split_once(" was ")?;
            if !rest.contains(" by ") {
                return None;
            }
            make(format!("{head} was {} {rest}", pick(PASSIVE_ADVERBS, seed)), e.reading.clone())
        }
        _ => None,
    }
}

/// Reworded copies per training row, by family.
fn construction_copies(family: &str) -> usize {
    match family {
        "control" => VERB_COPIES,
        "questions" | "indirect_requests" => 4,
        "idioms" | "instructions" | "ellipsis" => 2,
        "pronoun_reference" | "pp_attachment" => 1,
        // v6.1.1: technical has 546 rows, passive a few thousand.
        "technical" => 6,
        "passive" => 1,
        _ => 0,
    }
}

/// The corpus's held-out words (`ic_heldout_word` in lexicon.pl).
fn heldout_words(corpus: &std::path::Path) -> Vec<String> {
    let path = corpus.join("../corpus/lexicon.pl");
    let text = std::fs::read_to_string(&path).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
    text.split("ic_heldout_word(")
        .skip(1)
        .filter_map(|t| t.split_once(')').map(|(w, _)| w.trim_matches('\'').to_string()))
        .collect()
}

/// `text` with each corpus name replaced as `swap` says (whole words only).
fn swap_names(text: &str, swap: &HashMap<&str, &str>) -> String {
    let mut out = String::with_capacity(text.len());
    let mut word = String::new();
    let flush = |word: &mut String, out: &mut String| {
        out.push_str(swap.get(word.as_str()).copied().unwrap_or(word.as_str()));
        word.clear();
    };
    for c in text.chars() {
        if c.is_alphabetic() {
            word.push(c);
        } else {
            flush(&mut word, &mut out);
            out.push(c);
        }
    }
    flush(&mut word, &mut out);
    out
}

/// A drilled copy of `e`: its pool names replaced by made names, or None
/// if it names none. `taken` is what a made name must not be.
fn drilled(e: &Example, pool: &[String], taken: &HashSet<String>, seed: &mut u64) -> Option<Example> {
    let all = format!("{} {} {}", e.context, e.input, e.reading);
    let named: Vec<&str> = pool
        .iter()
        .map(String::as_str)
        .filter(|n| swap_names(&all, &HashMap::from([(*n, "\u{1}")])) != all)
        .collect();
    if named.is_empty() {
        return None;
    }
    let mut swap: HashMap<&str, String> = HashMap::new();
    let mut used = HashSet::new();
    for n in named {
        let m = loop {
            let m = made_name(seed);
            if !taken.contains(&m.to_lowercase()) && used.insert(m.clone()) {
                break m;
            }
        };
        swap.insert(n, m);
    }
    let swap: HashMap<&str, &str> = swap.iter().map(|(k, v)| (*k, v.as_str())).collect();
    Some(Example {
        family: e.family.clone(),
        context: swap_names(&e.context, &swap),
        input: swap_names(&e.input, &swap),
        reading: swap_names(&e.reading, &swap),
    })
}

/// Panics if the drilled row `d` uses a held-out wording or word.
fn check_drill(d: &Example, banned: &[String]) {
    for w in HELD_OUT_WORDINGS {
        assert!(!d.input.starts_with(w), "a drill uses the held-out wording {w:?}: {}", d.input);
    }
    for (family, w) in HELD_OUT_INNER {
        assert!(d.family != *family || !d.input.contains(w), "a drill uses the held-out wording {w:?}: {}", d.input);
    }
    let all = format!("{} {}", d.input, d.reading);
    for w in all.split(|c: char| !c.is_alphabetic()) {
        assert!(!banned.iter().any(|b| b == w), "a drill uses the held-out word {w:?}: {}", d.input);
    }
}

/// Held-out rows kept per source for the validation loss.
const VALID_PER_SOURCE: usize = 400;

fn root() -> PathBuf {
    // Eternity's intellectus/ folder.
    PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("..")
}

fn corpus() -> PathBuf {
    std::env::var("INTELLECTUS_CORPUS")
        .map(PathBuf::from)
        .unwrap_or_else(|_| root().join("data"))
}

struct Example {
    family: String,
    context: String,
    input: String,
    reading: String,
}

fn read(path: &PathBuf) -> Vec<Example> {
    let text = std::fs::read_to_string(path).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
    text.lines()
        .map(|l| {
            let c: Vec<&str> = l.split('\t').collect();
            assert_eq!(c.len(), 4, "{}: {l}", path.display());
            Example { family: c[0].into(), context: c[1].into(), input: c[2].into(), reading: c[3].into() }
        })
        .collect()
}

fn build_vocab(examples: &[&Example]) -> Vec<String> {
    let mut words: HashMap<String, usize> = HashMap::new();
    let mut chars: HashMap<char, usize> = HashMap::new();
    for e in examples {
        for text in [&e.context, &e.input, &e.reading] {
            for p in pieces(text) {
                for c in p.chars() {
                    *chars.entry(c).or_default() += 1;
                }
                *words.entry(p).or_default() += 1;
            }
        }
    }
    let mut tokens: Vec<String> = SPECIALS.iter().map(|s| s.to_string()).collect();
    let mut have: HashSet<String> = tokens.iter().cloned().collect();
    let mut push = |t: String, tokens: &mut Vec<String>| {
        if have.insert(t.clone()) {
            tokens.push(t);
        }
    };
    let mut cs: Vec<(char, usize)> = chars.into_iter().filter(|(c, _)| *c != MARK).collect();
    cs.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    push(MARK.to_string(), &mut tokens);
    for (c, _) in &cs {
        push(c.to_string(), &mut tokens);
        push(format!("{MARK}{c}"), &mut tokens);
    }
    let mut ws: Vec<(&String, &usize)> = words.iter().filter(|(_, n)| **n >= MIN_WORD).collect();
    ws.sort_by(|a, b| b.1.cmp(a.1).then(a.0.cmp(b.0)));
    for (w, _) in ws.iter().take(WORDS) {
        push((*w).clone(), &mut tokens);
    }
    let known: HashSet<String> = tokens.iter().cloned().collect();
    let mut sub: HashMap<String, usize> = HashMap::new();
    for (w, n) in &words {
        if known.contains(w) {
            continue;
        }
        let cs: Vec<char> = w.chars().collect();
        for i in 0..cs.len() {
            for j in i + 2..=(i + 8).min(cs.len()) {
                let s: String = cs[i..j].iter().collect();
                *sub.entry(s).or_default() += n * (j - i - 1);
            }
        }
    }
    let mut ss: Vec<(String, usize)> = sub.into_iter().collect();
    ss.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    for (s, _) in ss {
        if tokens.len() >= VOCAB {
            break;
        }
        push(s, &mut tokens);
    }
    tokens.truncate(VOCAB);
    tokens
}

/// A row: the `<read>` index, then CONTEXT tokens. None if it does not fit.
fn row(v: &Vocab, e: &Example) -> Option<[u16; CONTEXT + 1]> {
    let (ids, read) = sequence(v, &e.context, &e.input, Some(&e.reading));
    if ids.len() > CONTEXT {
        return None;
    }
    let mut r = [0u16; CONTEXT + 1];
    r[0] = read as u16;
    for (slot, id) in r[1..].iter_mut().zip(&ids) {
        *slot = *id as u16;
    }
    Some(r)
}

fn write(path: PathBuf, rows: &[[u16; CONTEXT + 1]]) {
    let mut f = std::io::BufWriter::new(std::fs::File::create(&path).expect("create"));
    for r in rows {
        for t in r {
            f.write_all(&t.to_le_bytes()).unwrap();
        }
    }
    println!("{}: {} rows", path.display(), rows.len());
}

fn shuffle<T>(rows: &mut [T], seed: u64) {
    let mut s = seed;
    for i in (1..rows.len()).rev() {
        s ^= s << 13;
        s ^= s >> 7;
        s ^= s << 17;
        rows.swap(i, (s % (i as u64 + 1)) as usize);
    }
}

fn main() {
    let dir = corpus();
    // INTELLECTUS_DATA_OUT writes elsewhere (say, while a run trains).
    let out = std::env::var("INTELLECTUS_DATA_OUT")
        .map(PathBuf::from)
        .unwrap_or_else(|_| root().join("work"));
    std::fs::create_dir_all(&out).unwrap();
    let mut train: Vec<(usize, String, Example)> = Vec::new();
    let mut held: Vec<(String, Example)> = Vec::new();
    let pool = pool_names(&dir);
    // What a made name must not be: a word of the corpus's vocabulary (a
    // common English word), a pool name, or any capitalised word of the corpus
    // (the held-out names among them).
    let mut taken: HashSet<String> = pool.iter().map(|n| n.to_lowercase()).collect();
    if let Ok(path) = std::env::var("INTELLECTUS_VOCAB") {
        for t in std::fs::read_to_string(&path).unwrap_or_default().lines() {
            taken.insert(t.trim_start_matches(MARK).to_lowercase());
        }
    }
    for source in ["original"] {
        for file in ["train", "heldout"] {
            for e in read(&dir.join(format!("{source}.{file}.tsv"))) {
                for w in format!("{} {} {}", e.context, e.input, e.reading).split(|c: char| !c.is_alphabetic()) {
                    if w.chars().next().is_some_and(char::is_uppercase) {
                        taken.insert(w.to_lowercase());
                    }
                }
            }
        }
    }
    let banned = heldout_words(&dir);
    assert!(banned.iter().any(|w| w == "juggle"), "the held-out words were not read");
    // The verb drill must not teach a held-out control verb.
    for e in read(&dir.join("original.heldout.tsv")).iter().filter(|e| e.family == "control") {
        if let Some(v) = e.input.split(' ').nth(1) {
            assert!(
                CONTROL_VERBS.contains(&v) || !VERB_DRILL.iter().any(|(d, _)| *d == v),
                "the verb drill teaches the held-out verb {v}"
            );
        }
    }
    let dropped: Vec<String> = std::env::var("INTELLECTUS_DROP")
        .map(|v| v.split(',').filter(|f| !f.is_empty()).map(str::to_owned).collect())
        .unwrap_or_default();
    let mut drop_seen: HashMap<String, usize> = dropped.iter().map(|d| (d.clone(), 0)).collect();
    let mut keeps = |source: &str, family: &str| match drop_seen.get_mut(&format!("{source}/{family}")) {
        Some(n) => {
            *n += 1;
            false
        }
        None => true,
    };
    for (source, times) in REPEAT {
        let t: Vec<Example> = read(&dir.join(format!("{source}.train.tsv")))
            .into_iter()
            .filter(|e| keeps(source, &e.family))
            .collect();
        let h = read(&dir.join(format!("{source}.heldout.tsv")));
        println!("{source:11} train {:7} (x{times})  held out {:6}", t.len(), h.len());
        let mut seed = 0x5a1e_d0c5_u64;
        let mut drills = Vec::new();
        let mut reworded: HashMap<String, usize> = HashMap::new();
        for e in &t {
            if *source == "original" {
                for _ in 0..construction_copies(&e.family) {
                    if let Some(v) = construction_drilled(e, &mut seed) {
                        check_drill(&v, &banned);
                        let d = drilled(&v, &pool, &taken, &mut seed).unwrap_or(v);
                        *reworded.entry(d.family.clone()).or_insert(0usize) += 1;
                        drills.push((1, d));
                    }
                }
            }
            for _ in 0..drill(source, e) {
                if let Some(d) = drilled(e, &pool, &taken, &mut seed) {
                    drills.push((1, d));
                }
            }
        }
        // A drill or rewording may name its own family: dropped too.
        drills.retain(|(_, d)| keeps(source, &d.family));
        let mut rw: Vec<_> = reworded.into_iter().collect();
        rw.sort();
        for (family, n) in rw {
            println!("{source:11} reworded {family:18} {n:7}");
        }
        if !drills.is_empty() {
            println!("{source:11} name-swap drill {:7}", drills.len());
            // INTELLECTUS_SHOW_DRILL=n prints every n-th drilled row.
            if let Some(n) = std::env::var("INTELLECTUS_SHOW_DRILL").ok().and_then(|n| n.parse::<usize>().ok()) {
                for (_, d) in drills.iter().step_by(n.max(1)) {
                    println!("  {}\t{}\t{}", d.family, d.input, d.reading);
                }
            }
        }
        train.extend(t.into_iter().map(|e| (*times * weight(source, &e), source.to_string(), e)));
        train.extend(drills.into_iter().map(|(n, d)| (n, source.to_string(), d)));
        held.extend(h.into_iter().map(|e| (source.to_string(), e)));
    }
    for d in &dropped {
        assert!(drop_seen[d] > 0, "INTELLECTUS_DROP names {d}, which has no training rows");
        println!("dropped {d:32} {:7} training rows", drop_seen[d]);
    }
    let tokens = match std::env::var("INTELLECTUS_VOCAB") {
        Ok(path) => {
            let kept: Vec<String> = std::fs::read_to_string(&path)
                .unwrap_or_else(|e| panic!("{path}: {e}"))
                .lines()
                .map(str::to_owned)
                .collect();
            println!("vocabulary kept from {path}");
            kept
        }
        Err(_) => build_vocab(&train.iter().map(|(_, _, e)| e).collect::<Vec<_>>()),
    };
    std::fs::write(out.join("vocab.txt"), tokens.join("\n") + "\n").unwrap();
    let v = Vocab::new(tokens);
    println!("vocabulary: {} tokens", v.len());

    let focus: Vec<String> = std::env::var("INTELLECTUS_FOCUS")
        .map(|v| v.split(',').filter(|f| !f.is_empty()).map(str::to_owned).collect())
        .unwrap_or_default();
    let share: f64 = std::env::var("INTELLECTUS_FOCUS_SHARE").ok().and_then(|v| v.parse().ok()).unwrap_or(0.3);
    assert!((0.0..1.0).contains(&share), "INTELLECTUS_FOCUS_SHARE must be in [0, 1)");
    let (mut rows, mut long, mut toks, mut unk) = (Vec::new(), 0usize, 0usize, 0usize);
    let mut focused: Vec<Vec<[u16; CONTEXT + 1]>> = vec![Vec::new(); focus.len()];
    for (times, source, e) in &train {
        match row(&v, e) {
            Some(r) => {
                let n = r[1..].iter().filter(|&&t| t != 0).count();
                toks += n * times;
                unk += r[1..].iter().filter(|&&t| t as u32 == intellectus::UNK).count();
                let key = format!("{source}/{}", e.family);
                match focus.iter().position(|f| *f == key) {
                    Some(k) => focused[k].push(r),
                    None => {
                        for _ in 0..*times {
                            rows.push(r);
                        }
                    }
                }
            }
            None => long += 1,
        }
    }
    if !focus.is_empty() {
        // Each family's distinct rows, repeated (in order, round and round)
        // to an even part of the share.
        let rest = rows.len();
        let each = (share / (1.0 - share) * rest as f64 / focus.len() as f64).round() as usize;
        for (name, fr) in focus.iter().zip(&focused) {
            assert!(!fr.is_empty(), "INTELLECTUS_FOCUS names {name}, which has no training rows");
            println!("focus {name:32} {:7} distinct rows, {each} in training ({:.1} each)", fr.len(), each as f64 / fr.len() as f64);
            rows.extend(fr.iter().cycle().take(each));
        }
        println!("focus share {:.1}% of {} rows", 100.0 * (rows.len() - rest) as f64 / rows.len() as f64, rows.len());
    }
    shuffle(&mut rows, 0x1e7e_11ec);
    println!("training tokens {toks} (unknown {unk}); {long} examples longer than {CONTEXT} dropped");
    write(out.join("train.u16"), &rows);

    // Validation: a deterministic sample of each source's held-out rows.
    let mut by_source: HashMap<&str, Vec<[u16; CONTEXT + 1]>> = HashMap::new();
    for (s, e) in &held {
        if dropped.contains(&format!("{s}/{}", e.family)) {
            continue;
        }
        if let Some(r) = row(&v, e) {
            by_source.entry(s.as_str()).or_default().push(r);
        }
    }
    let mut valid = Vec::new();
    for (source, _) in REPEAT {
        let mut rs = by_source.remove(source).unwrap_or_default();
        shuffle(&mut rs, 0x0a11_d0e5);
        valid.extend(rs.into_iter().take(VALID_PER_SOURCE));
    }
    write(out.join("valid.u16"), &valid);
    let mut f = std::io::BufWriter::new(std::fs::File::create(out.join("heldout.tsv")).unwrap());
    for (s, e) in &held {
        writeln!(f, "{s}\t{}\t{}\t{}\t{}", e.family, e.context, e.input, e.reading).unwrap();
    }
    for probe in ["I saw the man with the telescope.", "Move it over there."] {
        let ids = v.encode(probe);
        let shown: Vec<&str> = ids.iter().map(|&i| v.token(i)).collect();
        println!("{probe:?} -> {shown:?}");
    }
}
