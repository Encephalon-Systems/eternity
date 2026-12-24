--  Phonemes to samples: a cascade formant synthesizer in the manner of
--  Klatt (1980). A glottal pulse at a woman's pitch, with a little breath,
--  passes through five resonators that move between the sound library's
--  targets; noise through its own resonator makes the fricatives and bursts.
--  Pitch declines across a sentence, rises on each accented syllable, and
--  falls at the end, or rises for a yes/no question. Deterministic: the
--  noise comes from a generator reset for every text.
with Ada.Containers.Vectors;
with Interfaces;
with Voice.Words;

package Voice.Synth is

   package Sample_Vectors is new Ada.Containers.Vectors (Natural, Interfaces.Integer_16, Interfaces."=");

   function Render (Phrases : Voice.Words.Phrase_Vectors.Vector) return Sample_Vectors.Vector;

end Voice.Synth;
