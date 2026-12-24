#!/bin/sh
# Talk to Aeterna. INTELLECTUS defaults to Encephalon's Intellectus weights;
# if they are absent, she runs without it and her rules answer alone.
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../rust/Lexicon-Grammaticae}
exec "$here/bin/aeterna_chat" "$here/../prolog" \
    "${INTELLECTUS:-$ENCEPHALON/experiments/intellectus/intellectus.bin}"
