#!/bin/sh
# Aeterna against Lexi: the same weights and turns through Encephalon's plan
# machinery (crates/lexi/examples/eternity_aeterna.rs) and through hers
# (prolog/aeterna.pl, hosted by sermo/bin/aeterna_oracle).
#
#   tests/aeterna/run.sh [sermo.bin]
#
# EXACT parts must be identical (the script fails otherwise); MEASURED parts
# are reported. See README.md. Also regenerates prolog/aeterna_data.pl from
# the engine, and prolog/aeterna_definitions.pl from Lexi's dictionary
# answers, and fails if either checked-in copy is stale.
#
# ENCEPHALON  the Encephalon checkout (default: beside ada/)
# WEIGHTS     default: $ENCEPHALON/experiments/sermo/sermo.bin
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../rust/Lexicon-Grammaticae}
weights=${1:-${WEIGHTS:-$ENCEPHALON/experiments/sermo/sermo.bin}}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp "$weights" "$work/sermo.bin"   # a training run may rewrite it meanwhile

(cd "$ENCEPHALON" && cargo build --release -q -p lexi --example eternity_aeterna)
target=$(cd "$ENCEPHALON" && cargo metadata --format-version 1 --no-deps | sed 's/.*"target_directory":"\([^"]*\)".*/\1/')
oracle="$target/release/examples/eternity_aeterna"

"$oracle" data "$work/aeterna_data.pl" > /dev/null
if ! cmp -s "$work/aeterna_data.pl" "$here/prolog/aeterna_data.pl"; then
    echo "prolog/aeterna_data.pl is stale: regenerate it with" >&2
    echo "  $oracle data $here/prolog/aeterna_data.pl" >&2
    exit 1
fi

"$oracle" defs "$work/aeterna_definitions.pl" 2> /dev/null
if ! cmp -s "$work/aeterna_definitions.pl" "$here/prolog/aeterna_definitions.pl"; then
    echo "prolog/aeterna_definitions.pl is stale: regenerate it with" >&2
    echo "  $oracle defs $here/prolog/aeterna_definitions.pl" >&2
    exit 1
fi

"$oracle" cases "$work/sermo.bin" "$here/tests/aeterna/turns.tsv" > "$work/lexi.out" 2> /dev/null
(cd "$here/sermo" && gprbuild -q -P sermo.gpr)
"$here/sermo/bin/aeterna_oracle" "$work/sermo.bin" "$here/tests/aeterna/turns.tsv" "$here/prolog" > "$work/aeterna.out"
python3 "$here/tests/aeterna/compare.py" "$work/lexi.out" "$work/aeterna.out"
