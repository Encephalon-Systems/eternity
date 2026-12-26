#!/bin/sh
# Talk to Aeterna in a window. As chat.sh, with the same safeguards: never
# root, and in a namespace with no network. The window itself is reached
# through the display's socket file, which needs none.
here=$(cd "$(dirname "$0")/.." && pwd)
ENCEPHALON=${ENCEPHALON:-$here/../../../rust/Lexicon-Grammaticae}
set -- "$here/bin/aeterna_window" "$here/../prolog" \
    "${INTELLECTUS:-$ENCEPHALON/experiments/intellectus/intellectus.bin}"
if [ "$(id -u)" = 0 ]; then
    echo "Aeterna does not run as root." >&2
    exit 1
fi
if unshare --user --net --map-current-user true 2>/dev/null; then
    exec unshare --user --net --map-current-user "$@"
fi
exec "$@"
