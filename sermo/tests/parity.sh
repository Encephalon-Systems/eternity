#!/bin/sh
# Sermo parity: the Ada port and Encephalon's Rust runtime, on the same
# weights and cases, must print identical output (floats as their bits).
#
#   tests/parity.sh [sermo.bin]
#
# ENCEPHALON  the Encephalon checkout (default: beside ada/, as run.sh)
# WEIGHTS     default: $ENCEPHALON/experiments/sermo/sermo.bin
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../rust/Lexicon-Grammaticae}
weights=${1:-${WEIGHTS:-$ENCEPHALON/experiments/sermo/sermo.bin}}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Copy the weights first: a training run may rewrite them meanwhile.
cp "$weights" "$work/sermo.bin"

(cd "$ENCEPHALON" && cargo build --release -q -p lexi --example eternity_sermo)
target=$(cd "$ENCEPHALON" && cargo metadata --format-version 1 --no-deps | sed 's/.*"target_directory":"\([^"]*\)".*/\1/')
"$target/release/examples/eternity_sermo" "$work/sermo.bin" "$here/tests/cases.tsv" > "$work/rust.out"

(cd "$here" && gprbuild -q -P sermo.gpr)
"$here/bin/sermo_oracle" "$work/sermo.bin" "$here/tests/cases.tsv" > "$work/ada.out"

if diff "$work/rust.out" "$work/ada.out"; then
    echo "sermo parity: $(wc -l < "$work/rust.out") lines identical"
else
    echo "sermo parity: FAILED" >&2
    exit 1
fi
