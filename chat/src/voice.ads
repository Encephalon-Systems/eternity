--  Aeterna's voice: a formant synthesizer, so no recordings and no model.
--  Text becomes phonemes (the CMU Pronouncing Dictionary, and spelling rules
--  for a word it lacks); phonemes become a woman's voice from the sound
--  library (Voice.Phonemes) by Voice.Synth. The same text gives the same
--  samples every time. Speech is played by the system's player (aplay or
--  paplay) in the background, so the conversation never waits for it.
package Voice is

   Rate : constant := 22_050;   --  samples a second, 16-bit mono

   --  Load the pronouncing dictionary. Ok is False when it cannot be read;
   --  then nothing is said.
   procedure Start (Dictionary : String; Ok : out Boolean);
   function Ready return Boolean;

   --  Whether a player was found (aplay or paplay).
   function Can_Play return Boolean;

   --  Say Text aloud in the background. A new Speak cuts the last one short.
   procedure Speak (Text : String);

   --  Stop speaking, also a reply still being made into sound.
   procedure Stop;

   --  Stop for good, and leave no sound file behind. Before leaving.
   procedure Shut_Down;

   --  Text as a 16-bit mono WAV file (for tests and for Speak).
   procedure Write_Wav (Text : String; Path : String);

end Voice;
