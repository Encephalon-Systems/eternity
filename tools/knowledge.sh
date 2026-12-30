#!/bin/sh
# Regenerate prolog/aeterna_knowledge.pl from Encephalon's zoology pack, and
# prolog/aeterna_planets_facts.pl from its planetary science pack.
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
sky=$ENCEPHALON/crates/lexicon_enkyklios/knowledge/planetary_science
out=$here/prolog/aeterna_planets_facts.pl
cd "$sky"
scryer-prolog main.pl "$here/tools/planets_dump.pl" -g dump -g halt > "$out.tmp"
mv "$out.tmp" "$out"
echo "$(grep -c '^aeterna_sky' "$out") facts written to $out"
