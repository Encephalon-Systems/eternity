#!/bin/sh
# Intellectus parity: the Ada port (Intellectus.Network and
# Intellectus.Reader) and the Rust reference (intellectus/trainer) must
# print identical prompts, token ids and readings.
#
#   tests/intellectus_parity.sh [intellectus.bin]
#
# INTELLECTUS default: intellectus/intellectus.bin
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
trainer=$here/../intellectus/trainer
weights=${1:-${INTELLECTUS:-$here/../intellectus/intellectus.bin}}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp "$weights" "$work/intellectus.bin"

(cd "$trainer" && cargo build --release -q --bin eternity_intellectus)
target=$(cd "$trainer" && cargo metadata --format-version 1 --no-deps | sed 's/.*"target_directory":"\([^"]*\)".*/\1/')
"$target/release/eternity_intellectus" "$work/intellectus.bin" "$here/tests/intellectus_cases.tsv" > "$work/rust.out"

(cd "$here" && gprbuild -q -P aeterna_chat.gpr)
"$here/bin/intellectus_oracle" "$work/intellectus.bin" "$here/tests/intellectus_cases.tsv" > "$work/ada.out"

if diff "$work/rust.out" "$work/ada.out"; then
    echo "intellectus parity: $(grep -c '^read ' "$work/rust.out") readings, $(wc -l < "$work/rust.out") lines identical"
else
    echo "intellectus parity: FAILED" >&2
    exit 1
fi
