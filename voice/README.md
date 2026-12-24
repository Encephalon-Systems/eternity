# Aeterna's voice

Aeterna speaks with a formant synthesizer written for Eternity
(`chat/src/voice*.ad[sb]`): no recordings, no model, and the same text gives
the same sound every time. `:voice` in the chat turns it on and off; it is
off when a session opens.

| File | What | Licence |
|---|---|---|
| `cmudict.dict` | The CMU Pronouncing Dictionary, 135,166 words, from <https://github.com/cmusphinx/cmudict> (SHA-256 `81917843c7f44ce2b094ac63873c2c7a4cf802040792c455ba3ca406891c3d22`) | BSD-style; see `LICENSE` (Copyright (C) 1993-2015 Carnegie Mellon University) |
| `LICENSE` | That licence, as distributed with the dictionary | |
| `aeterna.dict` | Words she says that the dictionary lacks (her name, Intellectus, Encephalon), read first | GPLv3, as Eternity |

How a reply becomes sound:

1. **Words** (`Voice.Words`): each word from the dictionary, or from
   `aeterna.dict`; a plural or possessive from its stem; an acronym letter by
   letter; anything else by spelling rules. Numbers are read as words, and
   `+`, `=`, `*` and `-` in arithmetic as plus, equals, times and minus.
2. **The sound library** (`Voice.Phonemes`): for each of the 39 phonemes, a
   woman's formant targets (vowels from the averages measured for women
   speakers by Hillenbrand et al., 1995), a duration, voicing and a noise
   band.
3. **Synthesis** (`Voice.Synth`): a glottal pulse at about 210 Hz with a
   little breath, five resonators gliding between the targets, noise for
   fricatives and bursts. Pitch falls across a sentence, rises on stressed
   content words, and falls at the end, or rises for a yes/no question.
4. **Playing** (`Voice`): the samples are written as a WAV file in `$TMPDIR`
   (or `/tmp`) and played by `aplay` or `paplay` in the background; a new
   reply cuts the last one short.

`chat/bin/aeterna_say voice/cmudict.dict out.wav "Some text."` writes any
text as speech; `--phonemes WORD...` prints what she would say.
