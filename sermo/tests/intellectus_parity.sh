#!/bin/sh
# Intellectus parity: the Ada port (Sermo.Models running Intellectus's
# weights, with the package Intellectus's tokenizer) and Encephalon's Rust
# reference must print identical prompts, token ids and readings.
#
#   tests/intellectus_parity.sh [intellectus.bin]
#
# ENCEPHALON  the Encephalon checkout (default: beside ada/, as run.sh)
# INTELLECTUS default: $ENCEPHALON/experiments/intellectus/intellectus.bin
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../rust/Lexicon-Grammaticae}
weights=${1:-${INTELLECTUS:-$ENCEPHALON/experiments/intellectus/intellectus.bin}}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp "$weights" "$work/intellectus.bin"

(cd "$ENCEPHALON" && cargo build --release -q -p lexi_test --example eternity_intellectus)
target=$(cd "$ENCEPHALON" && cargo metadata --format-version 1 --no-deps | sed 's/.*"target_directory":"\([^"]*\)".*/\1/')
"$target/release/examples/eternity_intellectus" "$work/intellectus.bin" "$here/tests/intellectus_cases.tsv" > "$work/rust.out"

(cd "$here" && gprbuild -q -P sermo.gpr)
"$here/bin/intellectus_oracle" "$work/intellectus.bin" "$here/tests/intellectus_cases.tsv" > "$work/ada.out"

if diff "$work/rust.out" "$work/ada.out"; then
    echo "intellectus parity: $(grep -c '^read ' "$work/rust.out") readings, $(wc -l < "$work/rust.out") lines identical"
else
    echo "intellectus parity: FAILED" >&2
    exit 1
fi
