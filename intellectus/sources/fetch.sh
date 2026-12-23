#!/bin/sh
# Download the licensed datasets Intellectus's corpus converts (see
# ../DATA.md for each licence and attribution) into DEST, one directory per
# source, and verify every file against SHA256SUMS.
#
#   intellectus/sources/fetch.sh DEST
set -eu
here=$(cd "$(dirname "$0")" && pwd)
dest=${1:?usage: fetch.sh DEST}
hf=https://huggingface.co/api/datasets
get() { mkdir -p "$dest/$1"; curl -sfL --max-time 900 -o "$dest/$1/$2" "$3"; }
for s in train validation test; do
    get snli  "$s.parquet" "$hf/stanfordnlp/snli/parquet/plain_text/$s/0.parquet"
    get paws  "$s.parquet" "$hf/google-research-datasets/paws/parquet/labeled_final/$s/0.parquet"
    get figqa "$s.parquet" "$hf/nightingal3/fig-qa/parquet/default/$s/0.parquet"
done
for s in train validation; do
    get winogrande "$s.parquet" "$hf/allenai/winogrande/parquet/winogrande_xl/$s/0.parquet"
done
for s in train validation; do
    get squad "$s.parquet" "$hf/rajpurkar/squad_v2/parquet/squad_v2/$s/0.parquet"
    get boolq "$s.parquet" "$hf/google/boolq/parquet/default/$s/0.parquet"
done
for s in dev test; do
    get ambient "$s.jsonl" "https://raw.githubusercontent.com/alisawuffles/ambient/main/AmbiEnt/$s.jsonl"
done
(cd "$dest" && sha256sum -c --quiet "$here/SHA256SUMS")
echo "fetched and verified into $dest"
