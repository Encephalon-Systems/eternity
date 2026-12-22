#!/bin/sh
# Talk to Sermo in Ada. WEIGHTS defaults to Encephalon's current checkpoint.
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../rust/Lexicon-Grammaticae}
exec "$here/bin/sermo_chat" "${1:-${WEIGHTS:-$ENCEPHALON/experiments/sermo/sermo.bin}}" "$here/../prolog"
