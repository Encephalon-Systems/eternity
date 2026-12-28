#!/bin/sh
# Build Intellectus's corpus from corpus/*.pl on BOTH Prolog systems and
# require byte-identical output, then check it and split it:
#
#   intellectus/build.sh            -> data/original.train.tsv, data/original.heldout.tsv
#
# Each line: family TAB context TAB input TAB reading (context may be empty).
# Checks: one reading per input (with its context); no held-out input occurs
# in training; every file stays under MAX_BYTES (GitHub warns at 50 MB and
# refuses 100 MB).
#
# SCRYER and ADAPROLOG name the two systems.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
SCRYER=${SCRYER:-scryer-prolog}
ADAPROLOG=${ADAPROLOG:-$here/../../ada-prolog/bin/adaprolog}
MAX_BYTES=${MAX_BYTES:-48000000}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# One text: each discontiguous predicate is declared once, in render.pl.
cat "$here/corpus/render.pl" "$here/corpus/lexicon.pl" "$here/corpus/families.pl" \
    "$here/corpus/authored.pl" "$here/corpus/reading.pl" "$here/corpus/english_words.pl" \
    "$here/corpus/english.pl" "$here/corpus/conversation.pl" "$here/corpus/chat.pl" "$here/corpus/build.pl" > "$work/all.pl"

for r in "$SCRYER" "$ADAPROLOG"; do
    echo "build." | "$r" "$work/all.pl" 2>&1 \
        | sed -n '/^BEGIN$/,/^END$/p' | sed '1d;$d' > "$work/$(basename "$r").tsv"
done
s="$work/$(basename "$SCRYER").tsv" a="$work/$(basename "$ADAPROLOG").tsv"
if ! cmp -s "$s" "$a"; then
    echo "FAIL: Scryer and ada-prolog built different corpora" >&2
    diff "$s" "$a" | head -10 >&2
    exit 1
fi
[ -s "$s" ] || { echo "FAIL: empty corpus" >&2; exit 1; }

# One reading per (context, input).
LC_ALL=C sort -u "$s" > "$work/u.tsv"
conflicts=$(awk -F'\t' '{k=$3 "\t" $4; if ((k in r) && r[k] != $5) print k; r[k]=$5}' "$work/u.tsv" | head -5)
if [ -n "$conflicts" ]; then
    echo "FAIL: inputs with two different readings:" >&2
    echo "$conflicts" >&2
    exit 1
fi
# No held-out input (with its context) in training.
leaks=$(awk -F'\t' '$2=="train"{t[$3 "\t" $4]=1} $2=="heldout"{h[$3 "\t" $4]=1}
        END{for (k in h) if (k in t) print k}' "$work/u.tsv" | head -5)
if [ -n "$leaks" ]; then
    echo "FAIL: held-out inputs also in training:" >&2
    echo "$leaks" >&2
    exit 1
fi

mkdir -p "$here/data"
for split in train heldout; do
    awk -F'\t' -v s="$split" 'BEGIN{OFS="\t"} $2==s{print $1, $3, $4, $5}' "$work/u.tsv" \
        > "$here/data/original.$split.tsv"
    bytes=$(wc -c < "$here/data/original.$split.tsv")
    if [ "$bytes" -gt "$MAX_BYTES" ]; then
        echo "FAIL: data/original.$split.tsv is $bytes bytes (limit $MAX_BYTES)" >&2
        exit 1
    fi
    printf '%-8s %8d examples %10d bytes\n' "$split" "$(wc -l < "$here/data/original.$split.tsv")" "$bytes"
done
echo "identical on $(basename "$SCRYER") and $(basename "$ADAPROLOG")"
(cd "$here/data" && sha256sum *.tsv > SHA256SUMS)
