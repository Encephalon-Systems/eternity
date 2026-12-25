--  Aeterna's voice: Sam, a non-binary voice for Piper (en_US-sam-medium,
--  trained on Accenture's Sam recordings, Apache 2.0). Piper makes each
--  reply into a WAV file; the system's player (aplay or paplay) plays it
--  in the background, so the conversation never waits for it. The voice
--  and Piper are fetched by tools/get_voice.sh into eternity/voice, and
--  are not in the repository (see voice/README.md).
package Voice is

   --  The voice file in the voice folder.
   Voice_File : constant String := "en_US-sam-medium.onnx";

   --  Find Piper and the voice. Piper is AETERNA_PIPER if that is set,
   --  else Folder/piper/bin/piper, else piper on the PATH; the voice is
   --  AETERNA_PIPER_VOICE if that is set, else Folder/Voice_File (with its
   --  .json beside it). Ok is False when either is missing; then nothing
   --  is said.
   procedure Start (Folder : String; Ok : out Boolean);
   function Ready return Boolean;

   --  Whether a player was found (aplay or paplay).
   function Can_Play return Boolean;

   --  Say Text aloud in the background. A new Speak cuts the last one short.
   procedure Speak (Text : String);

   --  Stop speaking, also a reply still being made into sound.
   procedure Stop;

   --  Stop for good, and leave no sound file behind. Before leaving.
   procedure Shut_Down;

end Voice;
