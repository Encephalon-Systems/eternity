//! Find what Intellectus's held-out set asks that its training never shows.
//!
//!     cargo run --release -q --bin intellectus_gaps
//!     INTELLECTUS_EVAL=<evaluate_intellectus .tsv> cargo run ... (adds scores)
//!
//! v4.5 missed 71 of 100 control rows, every one with the verb "encouraged",
//! which the held-out set holds back and training never uses; its other
//! verbs scored 100%. Weighting the family 8x could not help. This finds
//! gaps of that kind before a training run instead of after one.
//!
//! For each family it compares the held-out rows with that family's training
//! rows (input and reading; a passage is not compared, since a new passage
//! is the point of reading):
//!
//! - a WORD gap: a lowercase word no training row of the family uses. Names
//!   are left out: the corpus holds back names on purpose, and the name-swap
//!   drill covers copying them. "elsewhere" says whether another family's
//!   training has the word, so the model has at least met it;
//! - a SHAPE gap: the input's skeleton (common words kept, names as N, every
//!   other word as _) that no training row of the family has.
//!
//! A gap is not a bug: the held-out set is meant to test what training did
//! not show. It is a place where the model must generalise, and with
//! INTELLECTUS_EVAL the report says whether it did: the score of the rows
//! with a gap against those without. A family whose gap rows score far below
//! the rest is a candidate for a drill (like v4.5.1's verb drill), which must
//! teach the RULE with other words and never the held-out word itself.
//!
//! Families are ranked by what their gaps cost: evaluated gap rows times the
//! score they lose against the family's gap-free rows.

use std::collections::{HashMap, HashSet};
use std::path::PathBuf;

/// Words kept in a skeleton: the most frequent across all training inputs.
const SKELETON_WORDS: usize = 300;
/// Gap words and shapes listed per family.
const LISTED: usize = 8;

struct Example {
    family: String,
    input: String,
    reading: String,
}

fn corpus() -> PathBuf {
    std::env::var("INTELLECTUS_CORPUS").map(PathBuf::from).unwrap_or_else(|_| {
        PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../data")
    })
}

fn read(path: &PathBuf) -> Vec<Example> {
    let text = std::fs::read_to_string(path).unwrap_or_else(|e| panic!("{}: {e}", path.display()));
    text.lines()
        .filter_map(|l| {
            let c: Vec<&str> = l.split('\t').collect();
            (c.len() == 4).then(|| Example { family: c[0].into(), input: c[2].into(), reading: c[3].into() })
        })
        .collect()
}

/// The words of `text`, in order: runs of letters and apostrophes.
fn words(text: &str) -> Vec<&str> {
    text.split(|c: char| !(c.is_alphabetic() || c == '\''))
        .map(|w| w.trim_matches('\''))
        .filter(|w| !w.is_empty())
        .collect()
}

/// Whether `w` (at position `i`) is a name: capitalised, and not just a
/// sentence-initial ordinary word. `lower` holds the words training writes
/// capitalised mid-sentence more often than lowercase ("Diego", not "The").
fn is_name(w: &str, i: usize, lower: &HashSet<String>) -> bool {
    w.chars().next().is_some_and(char::is_uppercase) && (i > 0 || !lower.contains(&w.to_lowercase()))
}

/// The lowercase (non-name) words of a row's input and reading.
fn plain_words(e: &Example, lower: &HashSet<String>) -> HashSet<String> {
    let mut out = HashSet::new();
    for text in [&e.input, &e.reading] {
        for (i, w) in words(text).into_iter().enumerate() {
            if !is_name(w, i, lower) {
                out.insert(w.to_lowercase());
            }
        }
    }
    out
}

/// The input's skeleton: common words kept, names as N, other words as _.
fn skeleton(input: &str, common: &HashSet<String>, lower: &HashSet<String>) -> String {
    words(input)
        .into_iter()
        .enumerate()
        .map(|(i, w)| {
            if is_name(w, i, lower) {
                "N".to_string()
            } else if common.contains(&w.to_lowercase()) {
                w.to_lowercase()
            } else {
                "_".to_string()
            }
        })
        .collect::<Vec<_>>()
        .join(" ")
}

#[derive(Default)]
struct Family {
    train_words: HashSet<String>,
    train_shapes: HashSet<String>,
    held: usize,
    word_gap_rows: usize,
    shape_gap_rows: usize,
    /// Gap word -> (held-out rows using it, known in another family).
    gap_words: HashMap<String, (usize, bool)>,
    gap_shapes: HashMap<String, usize>,
    /// Evaluated rows: (gap, exact) pairs.
    scored: Vec<(bool, bool)>,
}

fn main() {
    let dir = corpus();
    let mut sources: Vec<String> = std::fs::read_dir(&dir)
        .unwrap_or_else(|e| panic!("{}: {e}", dir.display()))
        .filter_map(|f| f.ok()?.file_name().into_string().ok()?.strip_suffix(".train.tsv").map(str::to_owned))
        .collect();
    sources.sort();

    let mut train: Vec<(String, Example)> = Vec::new();
    let mut held: Vec<(String, Example)> = Vec::new();
    for s in &sources {
        train.extend(read(&dir.join(format!("{s}.train.tsv"))).into_iter().map(|e| (s.clone(), e)));
        held.extend(read(&dir.join(format!("{s}.heldout.tsv"))).into_iter().map(|e| (s.clone(), e)));
    }

    // Lowercase words seen anywhere in training, and the skeleton's words.
    // (lowercase uses, mid-sentence capitalised uses) of each word.
    let mut uses: HashMap<String, (usize, usize)> = HashMap::new();
    let mut counts: HashMap<String, usize> = HashMap::new();
    for (_, e) in &train {
        for text in [&e.input, &e.reading] {
            for (i, w) in words(text).into_iter().enumerate() {
                let u = uses.entry(w.to_lowercase()).or_default();
                if !w.chars().next().is_some_and(char::is_uppercase) {
                    u.0 += 1;
                } else if i > 0 {
                    u.1 += 1;
                }
            }
        }
        for w in words(&e.input) {
            *counts.entry(w.to_lowercase()).or_default() += 1;
        }
    }
    let lower: HashSet<String> = uses.into_iter().filter(|(_, (l, c))| l >= c).map(|(w, _)| w).collect();
    let mut ranked: Vec<(String, usize)> = counts.into_iter().collect();
    ranked.sort_by(|a, b| b.1.cmp(&a.1).then(a.0.cmp(&b.0)));
    let common: HashSet<String> = ranked.into_iter().take(SKELETON_WORDS).map(|(w, _)| w).collect();

    // Who used each word in training, by family.
    let mut families: HashMap<(String, String), Family> = HashMap::new();
    let mut word_families: HashMap<String, HashSet<(String, String)>> = HashMap::new();
    for (s, e) in &train {
        let key = (s.clone(), e.family.clone());
        let f = families.entry(key.clone()).or_default();
        for w in plain_words(e, &lower) {
            word_families.entry(w.clone()).or_default().insert(key.clone());
            f.train_words.insert(w);
        }
        f.train_shapes.insert(skeleton(&e.input, &common, &lower));
    }

    // Each held-out row's gaps, kept by (source, input) for the scores.
    let mut row_gap: HashMap<(String, String), bool> = HashMap::new();
    for (s, e) in &held {
        let key = (s.clone(), e.family.clone());
        let f = families.entry(key.clone()).or_default();
        f.held += 1;
        let mut gap = false;
        let mut new_words = false;
        for w in plain_words(e, &lower) {
            if !f.train_words.contains(&w) {
                let elsewhere = word_families.get(&w).is_some_and(|fs| fs.iter().any(|k| *k != key));
                let g = f.gap_words.entry(w).or_insert((0, elsewhere));
                g.0 += 1;
                new_words = true;
            }
        }
        if new_words {
            f.word_gap_rows += 1;
            gap = true;
        }
        let shape = skeleton(&e.input, &common, &lower);
        if !f.train_shapes.contains(&shape) {
            f.shape_gap_rows += 1;
            *f.gap_shapes.entry(shape).or_default() += 1;
            gap = true;
        }
        row_gap.insert((s.clone(), e.input.clone()), gap);
    }

    // The scores, if an evaluation was given.
    let eval = std::env::var("INTELLECTUS_EVAL").ok();
    if let Some(path) = &eval {
        let text = std::fs::read_to_string(path).unwrap_or_else(|e| panic!("{path}: {e}"));
        for l in text.lines().skip(1) {
            let c: Vec<&str> = l.split('\t').collect();
            if c.len() < 7 {
                continue;
            }
            if let (Some(&gap), Some(f)) = (
                row_gap.get(&(c[0].to_string(), c[3].to_string())),
                families.get_mut(&(c[0].to_string(), c[1].to_string())),
            ) {
                f.scored.push((gap, c[6] == "1"));
            }
        }
    }

    let pct = |n: usize, d: usize| if d == 0 { 0.0 } else { 100.0 * n as f64 / d as f64 };
    let score = |rows: &[(bool, bool)], gap: bool| {
        let r: Vec<_> = rows.iter().filter(|(g, _)| *g == gap).collect();
        (r.len(), pct(r.iter().filter(|(_, ok)| *ok).count(), r.len()))
    };
    // Cost: gap rows evaluated x the points they lose to gap-free rows.
    let cost = |f: &Family| {
        let ((ng, sg), (nc, sc)) = (score(&f.scored, true), score(&f.scored, false));
        if ng == 0 || nc == 0 { 0.0 } else { ng as f64 * (sc - sg).max(0.0) / 100.0 }
    };
    let mut keys: Vec<_> = families.iter().filter(|(_, f)| f.held > 0).map(|(k, _)| k.clone()).collect();
    keys.sort_by(|a, b| {
        let (fa, fb) = (&families[a], &families[b]);
        cost(fb).total_cmp(&cost(fa)).then(pct(fb.word_gap_rows, fb.held).total_cmp(&pct(fa.word_gap_rows, fa.held)))
    });

    println!("corpus {}", dir.display());
    println!("{} training rows, {} held out; skeletons keep the {SKELETON_WORDS} commonest words", train.len(), held.len());
    if let Some(path) = &eval {
        println!("scores from {path}");
    }
    println!();
    println!("{:32} {:>6} {:>10} {:>10}   {:>18} {:>18} {:>6}", "family", "held", "word gap", "shape gap",
             "gap rows: n score", "others: n score", "cost");
    for k in &keys {
        let f = &families[k];
        let ((ng, sg), (nc, sc)) = (score(&f.scored, true), score(&f.scored, false));
        let scores = if eval.is_some() {
            format!("   {ng:>9} {sg:>7.1}% {nc:>9} {sc:>7.1}% {:>6.1}", cost(f))
        } else {
            String::new()
        };
        println!("{:32} {:>6} {:>9.1}% {:>9.1}%{scores}", format!("{}/{}", k.0, k.1), f.held,
                 pct(f.word_gap_rows, f.held), pct(f.shape_gap_rows, f.held));
    }

    println!();
    for k in &keys {
        let f = &families[k];
        if f.gap_words.is_empty() && f.gap_shapes.is_empty() {
            continue;
        }
        println!("== {}/{}", k.0, k.1);
        let mut gw: Vec<_> = f.gap_words.iter().collect();
        gw.sort_by(|a, b| b.1 .0.cmp(&a.1 .0).then(a.0.cmp(b.0)));
        let listed: Vec<String> = gw
            .iter()
            .take(LISTED)
            .map(|(w, (n, elsewhere))| format!("{w} ({n}{})", if *elsewhere { "" } else { ", nowhere in training" }))
            .collect();
        if !listed.is_empty() {
            println!("   new words: {}", listed.join(", "));
        }
        let mut gs: Vec<_> = f.gap_shapes.iter().collect();
        gs.sort_by(|a, b| b.1.cmp(a.1).then(a.0.cmp(b.0)));
        for (shape, n) in gs.into_iter().take(3) {
            println!("   new shape ({n}): {shape}");
        }
    }
}
