# Aeterna's voice

Aeterna speaks with **Sam**, a non-binary voice for
[Piper](https://github.com/OHF-Voice/piper1-gpl): `en_US-sam-medium` from
[rhasspy/piper-voices](https://huggingface.co/rhasspy/piper-voices), trained
on the [Sam recordings](https://github.com/Sam-Accenture-Non-Binary-Voice/non-binary-voice-files)
(Apache 2.0) and fine-tuned from Piper's rdh base model (CC0). `:voice` in
the chat turns it on and off; it is off when a session opens.

Neither Piper nor the voice is in the repository. Fetch them once:

    chat/tools/get_voice.sh

It makes `voice/piper` (a Python environment with `piper-tts` 1.9.2) and
downloads, from one pinned commit and checked by SHA-256:

| File | What |
|---|---|
| `en_US-sam-medium.onnx` | the voice (63 MB) |
| `en_US-sam-medium.onnx.json` | its settings |
| `MODEL_CARD` | its card: dataset, licence, training |

`AETERNA_PIPER` (the `piper` program) and `AETERNA_PIPER_VOICE` (an `.onnx`
voice, its `.json` beside it) override where she looks.

She speaks one semitone deeper than Sam: at a median of about 135 Hz, where
Sam's own is about 143 Hz (measured on three sentences). `AETERNA_VOICE_PITCH`
sets another pitch, in hundredths of Sam's: 100 is Sam unchanged, 89 two
semitones deeper; from 70 to 130.

How a reply becomes sound (`chat/src/voice.adb`): her name is written as it
sounds ("Eterna") and the signs of a sum as words; Piper makes the text into
a WAV file in a folder of its own under `$TMPDIR` (or `/tmp`), spoken a little
faster; the file is marked to be played that much slower, which deepens it and
keeps the pace; `aplay` or
`paplay` plays it in the background. A new reply cuts the last one short,
and nothing is left behind when she leaves.

Until 25 December 2026 she spoke with a formant synthesizer written for
Eternity (`voice-synth`, `voice-phonemes`, `voice-words` and the CMU
Pronouncing Dictionary); it is in the history.
