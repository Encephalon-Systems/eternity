#!/bin/sh
# Talk to Aeterna. INTELLECTUS defaults to Encephalon's Intellectus weights;
# if they are absent, she runs without it and her rules answer alone.
#
# The safeguards (2026-12-25): she starts in a namespace of her own with no
# network, only a loopback that is down, as the same user (never root), so
# nothing she runs, now or later, can reach the internet or make an account
# anywhere. Her voice and files work as before. If the kernel refuses the
# namespace she still starts, and says at once that she is not walled off.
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
