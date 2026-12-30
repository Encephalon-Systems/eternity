//! Write an Intellectus weights file again, as 8-bit or as f16.
//!
//!     cargo run --release --bin intellectus_quantize -- <in.bin> <out.bin> [8|16]
//!
//! 8 (the default) stores every matrix in groups of `GROUP` signed bytes
//! with an f16 scale (`intellectus::MAGIC8`). Evaluating the two files with
//! `evaluate_intellectus` measures what the 8-bit weights cost.

use intellectus::{to_bytes, Model};

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let (Some(input), Some(output)) = (args.get(1), args.get(2)) else {
        eprintln!("usage: intellectus_quantize <in.bin> <out.bin> [8|16]");
        std::process::exit(2);
    };
    let eight_bit = args.get(3).map_or(true, |b| b != "16");
    let bytes = std::fs::read(input).unwrap_or_else(|e| panic!("{input}: {e}"));
    let model = Model::from_bytes(&bytes).unwrap_or_else(|e| panic!("{input}: {e}"));
    let tokens: Vec<String> = (0..model.config.vocab).map(|i| model.vocab.token(i as u32).to_string()).collect();
    let out = to_bytes(&model.config, &tokens, model.weights(), eight_bit);
    // The file must read back as the same model.
    let back = Model::from_bytes(&out).expect("the written file reads back");
    assert_eq!(back.config, model.config);
    std::fs::write(output, &out).unwrap_or_else(|e| panic!("{output}: {e}"));
    println!(
        "{input} ({:.1} MB) -> {output} ({:.1} MB, {}); {} parameters",
        bytes.len() as f64 / 1e6,
        out.len() as f64 / 1e6,
        if eight_bit { "8-bit" } else { "f16" },
        model.config.parameters()
    );
}
