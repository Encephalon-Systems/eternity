#!/bin/sh
# Fetch Aeterna's voice into eternity/voice: Piper (piper-tts 1.9.2, in a
# Python environment of its own, voice/piper) and the Sam voice
# (en_US-sam-medium from rhasspy/piper-voices, pinned to one commit and
# checked by SHA-256). Neither is in the repository; see voice/README.md.
set -eu
here=$(cd "$(dirname "$0")/../.." && pwd)
voice=$here/voice
commit=6f75de497640247e030d7607ac2a5fe335b6f8e9
base=https://huggingface.co/rhasspy/piper-voices/resolve/$commit/en/en_US/sam/medium

if [ ! -x "$voice/piper/bin/piper" ]; then
    echo "Piper: making $voice/piper"
    python3 -m venv "$voice/piper"
    "$voice/piper/bin/pip" install -q 'piper-tts==1.9.2'
fi

fetch() {   # fetch NAME SHA256
    if [ -f "$voice/$1" ] && echo "$2  $voice/$1" | sha256sum -c --status; then
        return
    fi
    echo "Sam: $1"
    curl -sSfL -o "$voice/$1.part" "$base/$1"
    if ! echo "$2  $voice/$1.part" | sha256sum -c --status; then
        rm -f "$voice/$1.part"
        echo "$1 is not the file this script was written for; nothing kept." >&2
        exit 1
    fi
    mv "$voice/$1.part" "$voice/$1"
}
fetch en_US-sam-medium.onnx c89f55564302e0d0e7e5baa0f45ab21d932018a334cfe6622abe46cc5713ac00
fetch en_US-sam-medium.onnx.json d46b4a474fbb49e74818f90c1439d453e5203e0306ef6ed6d17319bc03b89cac
fetch MODEL_CARD d22abf79a44657ce39efecf64730bcabf479b2b430b18ffbcfffb95dd810d248
echo "Aeterna's voice is ready: :voice on in the chat."
