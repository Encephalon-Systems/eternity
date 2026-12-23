#!/bin/sh
# Talk to Aeterna. WEIGHTS defaults to Encephalon's current Sermo checkpoint,
# INTELLECTUS to Encephalon's Intellectus weights (if absent, she runs
# without it). WEIGHTS=- runs her without Sermo: Intellectus and her rules
# answer, and the rules choose every wording.
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../rust/Lexicon-Grammaticae}
exec "$here/bin/sermo_chat" "${1:-${WEIGHTS:-$ENCEPHALON/experiments/sermo/sermo.bin}}" "$here/../prolog" \
    "${INTELLECTUS:-$ENCEPHALON/experiments/intellectus/intellectus.bin}"
