#!/bin/sh
# Put Intellectus's tokenized training data back where Encephalon's trainer
# reads it (crates/lexi_test/data/intellectus/), and check every file.
#   intellectus/tokenized/restore.sh      (ENCEPHALON defaults to the checkout beside ada/)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../../rust/Lexicon-Grammaticae}
out=$ENCEPHALON/crates/lexi_test/data/intellectus
mkdir -p "$out"
cp "$here/vocab.txt" "$out/"
for f in heldout.tsv train.u16 valid.u16; do xz -dc "$here/$f.xz" > "$out/$f"; done
(cd "$out" && sha256sum -c "$here/SHA256SUMS")
