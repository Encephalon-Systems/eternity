--  Text to phonemes. Words come from the CMU Pronouncing Dictionary; a word
--  it lacks is spelt out by rule (Spell_Out), an acronym letter by letter.
--  Numbers are read as words, the symbols of arithmetic as their names, and
--  Markdown's marks are dropped.
with Ada.Containers.Vectors;
with Voice.Phonemes; use Voice.Phonemes;

package Voice.Words is

   type Unit is record
      Ph     : Phoneme := Sil;
      Stress : Natural := 0;        --  1 primary, 2 secondary, 0 none
      Accent : Boolean := False;    --  a pitch accent (a content word's stress)
      Pause  : Float := 0.0;        --  for Sil: the silence, ms
   end record;

   package Unit_Vectors is new Ada.Containers.Vectors (Positive, Unit);

   type Phrase is record
      Units    : Unit_Vectors.Vector;
      Question : Boolean := False;   --  a yes/no question: the pitch rises
   end record;

   package Phrase_Vectors is new Ada.Containers.Vectors (Positive, Phrase);

   procedure Load (Path : String; Ok : out Boolean);
   function Loaded return Boolean;

   --  Text, sentence by sentence.
   function Phrases (Text : String) return Phrase_Vectors.Vector;

   --  A word the dictionary lacks, by spelling rules ("zorbleflax").
   function Spell_Out (Word : String) return Unit_Vectors.Vector;

   --  A word's phonemes as the dictionary or the rules give them, written
   --  "Z AO1 R B ..." (for tests).
   function Pronounce (Word : String) return String;

end Voice.Words;
