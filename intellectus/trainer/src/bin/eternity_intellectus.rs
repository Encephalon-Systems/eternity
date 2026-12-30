//! The oracle for the Eternity Edition's Ada port of Intellectus
//! (eternity/sermo/src/intellectus.adb): for every case, the prompt's token
//! ids, the greedy reading's token ids and its text. The Ada port must
//! print the same lines.
//!
//! ```text
//! eternity_intellectus <intellectus.bin> <cases.tsv>
//! ```
//!
//! A case is `context<TAB>input` (the context may be empty).

use intellectus::{sequence, Model};

fn ids(v: &[u32]) -> String {
    v.iter().map(|i| i.to_string()).collect::<Vec<_>>().join(" ")
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() != 3 {
        eprintln!("usage: eternity_intellectus <intellectus.bin> <cases.tsv>");
        std::process::exit(2);
    }
    let model = Model::from_bytes(&std::fs::read(&args[1]).expect("read the weights")).expect("load the weights");
    let cases = std::fs::read_to_string(&args[2]).expect("read the cases");
    for line in cases.lines() {
        let (context, input) = line.split_once('\t').unwrap_or(("", line));
        let (prompt, _) = sequence(&model.vocab, context, input, None);
        println!("prompt {}", ids(&prompt));
        if prompt.len() >= model.config.context {
            println!("read too long");
            continue;
        }
        let out = model.greedy(&prompt, model.config.context);
        println!("ids {}", ids(&out));
        println!("read {}", model.vocab.decode(&out));
    }
}
