//! Intellectus on its held-out set: greedy readings, scored per family.
//!
//! ```text
//! cargo run --release --bin evaluate_intellectus
//! PER_FAMILY=0 ...        every held-out line (default: 100 per family)
//! INTELLECTUS_MODEL=...   weights (default intellectus/work/intellectus.bin)
//! INTELLECTUS_OUT=...     every reading as TSV (default intellectus/work/eval.tsv)
//! INTELLECTUS_FAMILIES=reading,inference   only these families (default: all)
//! INTELLECTUS_HELDOUT=...  the cases to read (default intellectus/work/heldout.tsv)
//! ```
//!
//! Three numbers per family:
//! - exact: the whole reading, word for word;
//! - verdict: its first clause (up to the first '.' or ':'), which is the
//!   decision: "This follows from the earlier statement", "'They' refers to
//!   Lawrence", "The sentence has two possible interpretations";
//! - baseline: always saying the family's most common verdict in the sample,
//!   the score a model that ignores its input would get.
//!
//! The sample is every k-th line of a family, so it is the same on every run.

use intellectus::{sequence, Model};
use std::collections::BTreeMap;
use std::path::PathBuf;

struct Case {
    source: String,
    family: String,
    context: String,
    input: String,
    reading: String,
}

fn verdict(reading: &str) -> &str {
    let end = reading.find(['.', ':']).map(|i| i + 1).unwrap_or(reading.len());
    reading[..end].trim()
}

fn main() {
    let root = PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("../work");
    let model_path = std::env::var("INTELLECTUS_MODEL").map(PathBuf::from).unwrap_or(root.join("intellectus.bin"));
    let out_path = std::env::var("INTELLECTUS_OUT").map(PathBuf::from).unwrap_or(root.join("eval.tsv"));
    let per_family: usize = std::env::var("PER_FAMILY").ok().and_then(|v| v.parse().ok()).unwrap_or(100);
    let only: Vec<String> = std::env::var("INTELLECTUS_FAMILIES")
        .map(|v| v.split(',').map(|f| f.trim().to_string()).filter(|f| !f.is_empty()).collect())
        .unwrap_or_default();

    let model = Model::from_bytes(&std::fs::read(&model_path).expect("read the weights")).expect("load the weights");
    let c = model.config;
    eprintln!(
        "{}: {} layers, d_model {}, {} heads, vocabulary {}, context {}, {:.1}M parameters",
        model_path.display(),
        c.layers,
        c.d_model,
        c.heads,
        c.vocab,
        c.context,
        c.parameters() as f64 / 1e6
    );

    let text = std::fs::read_to_string(
        std::env::var("INTELLECTUS_HELDOUT").map(PathBuf::from).unwrap_or(root.join("heldout.tsv")),
    )
    .expect("read the held-out cases");
    let mut by_family: BTreeMap<String, Vec<Case>> = BTreeMap::new();
    for line in text.lines() {
        let f: Vec<&str> = line.split('\t').collect();
        if f.len() != 5 || (!only.is_empty() && !only.iter().any(|o| o == f[1])) {
            continue;
        }
        by_family.entry(format!("{}/{}", f[0], f[1])).or_default().push(Case {
            source: f[0].into(),
            family: f[1].into(),
            context: f[2].into(),
            input: f[3].into(),
            reading: f[4].into(),
        });
    }
    let mut cases: Vec<Case> = Vec::new();
    for (_, all) in by_family {
        let n = all.len();
        let k = if per_family == 0 || n <= per_family { 1 } else { n / per_family };
        cases.extend(all.into_iter().enumerate().filter(|(i, _)| i % k == 0).map(|(_, c)| c).take(if per_family == 0 { usize::MAX } else { per_family }));
    }
    eprintln!("{} held-out readings to decode", cases.len());

    // Decode on every core, a shared counter handing out the cases.
    let threads = std::thread::available_parallelism().map(|n| n.get()).unwrap_or(4);
    let next = std::sync::atomic::AtomicUsize::new(0);
    let done = std::sync::atomic::AtomicUsize::new(0);
    let start = std::time::Instant::now();
    let mut readings: Vec<Option<String>> = vec![None; cases.len()];
    let results: Vec<Vec<(usize, Option<String>)>> = std::thread::scope(|s| {
        let handles: Vec<_> = (0..threads)
            .map(|_| {
                s.spawn(|| {
                    let mut got = Vec::new();
                    loop {
                        let i = next.fetch_add(1, std::sync::atomic::Ordering::Relaxed);
                        if i >= cases.len() {
                            break;
                        }
                        let case = &cases[i];
                        let (prompt, _) = sequence(&model.vocab, &case.context, &case.input, None);
                        let reading = if prompt.len() >= model.config.context {
                            None
                        } else {
                            Some(model.vocab.decode(&model.greedy(&prompt, model.config.context)))
                        };
                        got.push((i, reading));
                        let d = done.fetch_add(1, std::sync::atomic::Ordering::Relaxed) + 1;
                        if d % 200 == 0 {
                            let secs = start.elapsed().as_secs_f64();
                            eprintln!("  {d}/{}  ({:.0} s, eta {:.0} s)", cases.len(), secs, secs / d as f64 * (cases.len() - d) as f64);
                        }
                    }
                    got
                })
            })
            .collect();
        handles.into_iter().map(|h| h.join().expect("a decoding thread")).collect()
    });
    for (i, r) in results.into_iter().flatten() {
        readings[i] = r;
    }

    #[derive(Default)]
    struct Tally {
        n: usize,
        exact: usize,
        verdict: usize,
        too_long: usize,
        verdicts: BTreeMap<String, usize>,
    }
    let mut tallies: BTreeMap<String, Tally> = BTreeMap::new();
    let mut tsv = String::from("source\tfamily\tcontext\tinput\texpected\tread\texact\tverdict\n");
    for (case, got) in cases.iter().zip(&readings) {
        let t = tallies.entry(format!("{}/{}", case.source, case.family)).or_default();
        t.n += 1;
        *t.verdicts.entry(verdict(&case.reading).to_string()).or_default() += 1;
        let Some(got) = got else {
            t.too_long += 1;
            continue;
        };
        let exact = got.trim() == case.reading.trim();
        let same_verdict = verdict(got) == verdict(&case.reading);
        t.exact += exact as usize;
        t.verdict += same_verdict as usize;
        tsv.push_str(&format!(
            "{}\t{}\t{}\t{}\t{}\t{}\t{}\t{}\n",
            case.source, case.family, case.context, case.input, case.reading, got, exact as u8, same_verdict as u8
        ));
    }
    std::fs::write(&out_path, tsv).expect("write the readings");

    let pct = |a: usize, n: usize| if n == 0 { 0.0 } else { 100.0 * a as f64 / n as f64 };
    println!("{:<34} {:>5} {:>8} {:>8} {:>9}", "family", "n", "exact", "verdict", "baseline");
    let (mut n, mut ex, mut ve, mut ba, mut long) = (0, 0, 0, 0, 0);
    for (family, t) in &tallies {
        let base = t.verdicts.values().max().copied().unwrap_or(0);
        println!(
            "{:<34} {:>5} {:>7.1}% {:>7.1}% {:>8.1}%{}",
            family,
            t.n,
            pct(t.exact, t.n),
            pct(t.verdict, t.n),
            pct(base, t.n),
            if t.too_long > 0 { format!("  ({} too long to read)", t.too_long) } else { String::new() }
        );
        n += t.n;
        ex += t.exact;
        ve += t.verdict;
        ba += base;
        long += t.too_long;
    }
    println!("{:<34} {:>5} {:>7.1}% {:>7.1}% {:>8.1}%", "ALL", n, pct(ex, n), pct(ve, n), pct(ba, n));
    if long > 0 {
        println!("{long} inputs longer than the context were counted as misses");
    }
    eprintln!("readings written to {} in {:.0} s", out_path.display(), start.elapsed().as_secs_f64());
}
