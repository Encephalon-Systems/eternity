#!/bin/sh
# Put Intellectus's tokenized training data back where its trainer reads it
# (intellectus/work/), and check every file.
#   intellectus/tokenized/restore.sh
set -eu
here=$(cd "$(dirname "$0")" && pwd)
out=$here/../work
mkdir -p "$out"
cp "$here/vocab.txt" "$out/"
for f in heldout.tsv train.u16 valid.u16; do xz -dc "$here/$f.xz" > "$out/$f"; done
(cd "$out" && sha256sum -c "$here/SHA256SUMS")
