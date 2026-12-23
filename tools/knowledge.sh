#!/bin/sh
# Regenerate prolog/aeterna_knowledge.pl from Encephalon's zoology pack.
#   tools/knowledge.sh            (ENCEPHALON defaults to the checkout beside ada/)
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../rust/Lexicon-Grammaticae}
zoo=$ENCEPHALON/crates/lexicon_enkyklios/knowledge/zoology
out=$here/prolog/aeterna_knowledge.pl
# Scryer resolves the pack's use_module paths against the working directory.
cd "$zoo"
scryer-prolog animals.pl "$here/tools/knowledge_dump.pl" -g dump -g halt > "$out.tmp"
mv "$out.tmp" "$out"
echo "$(grep -c '^aeterna_knows' "$out") facts written to $out"
