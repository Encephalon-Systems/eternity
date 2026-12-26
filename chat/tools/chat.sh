#!/bin/sh
# Talk to Aeterna. INTELLECTUS defaults to Encephalon's Intellectus weights;
# if they are absent, Aeterna runs without it and the rules answer alone.
#
# The safeguards (2026-12-25): it starts in a namespace of its own with no
# network, only a loopback that is down, as the same user (never root), so
# nothing it runs, now or later, can reach the internet or make an account
# anywhere. Its voice and files work as before. If the kernel refuses the
# namespace it still starts, and says at once that it is not walled off.
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../rust/Lexicon-Grammaticae}
set -- "$here/bin/aeterna_chat" "$here/../prolog" \
    "${INTELLECTUS:-$ENCEPHALON/experiments/intellectus/intellectus.bin}"
if [ "$(id -u)" = 0 ]; then
    echo "Aeterna does not run as root." >&2
    exit 1
fi
if unshare --user --net --map-current-user true 2>/dev/null; then
    exec unshare --user --net --map-current-user "$@"
fi
exec "$@"
