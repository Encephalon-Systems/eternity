--  Sermo's tokenizer, as lexi::sermo::vocab. Text is cut into PIECES (a
--  run of letters and digits, keeping an apostrophe between two of them, or
--  one other character); the first piece of each white-space-separated word
--  carries the start mark U+2581. Each piece is encoded by greedy longest
--  match; a character the vocabulary lacks is <unk>.
--
--  Text crosses this interface as UTF-8 Strings, and is handled inside as
--  Wide_Wide_Strings (one element per code point, as Rust's chars).
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Hash;

package Sermo.Vocab is

   subtype Token_Id is Natural;

   package Id_Vectors is new Ada.Containers.Vectors (Positive, Token_Id);
   subtype Ids is Id_Vectors.Vector;

   type Vocabulary is private;

   procedure Add (V : in out Vocabulary; Token : Wide_Wide_String);   --  next id
   function Length (V : Vocabulary) return Natural;
   function Token (V : Vocabulary; Id : Token_Id) return Wide_Wide_String;

   --  For another model's tokenizer over the same table (Intellectus): the
   --  id of a whole token, or -1; and the longest token, in characters.
   function Find (V : Vocabulary; Token : Wide_Wide_String) return Integer;
   function Longest_Token (V : Vocabulary) return Natural;

   function Encode (V : Vocabulary; Text : String) return Ids;
   function Decode (V : Vocabulary; T : Ids) return String;

   package Piece_Vectors is new Ada.Containers.Indefinite_Vectors (Positive, Wide_Wide_String);
   function Pieces (Text : Wide_Wide_String) return Piece_Vectors.Vector;

   function Is_Alphanumeric (C : Wide_Wide_Character) return Boolean;
   function Is_White_Space (C : Wide_Wide_Character) return Boolean;

   --  UTF-8 to code points; a malformed byte becomes U+FFFD.
   function To_Wide (S : String) return Wide_Wide_String;
   function To_UTF8 (S : Wide_Wide_String) return String;

private

   package Token_Maps is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type => Wide_Wide_String, Element_Type => Token_Id,
      Hash => Ada.Strings.Wide_Wide_Hash, Equivalent_Keys => "=");

   type Vocabulary is record
      Tokens  : Piece_Vectors.Vector;   --  by id + 1
      Index   : Token_Maps.Map;
      Longest : Natural := 1;           --  in characters
   end record;

end Sermo.Vocab;
