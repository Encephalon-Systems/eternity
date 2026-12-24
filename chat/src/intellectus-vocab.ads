--  Intellectus's vocabulary: the token table read from the weight file,
--  looked up by Intellectus.Reader's tokenizer, and the character classes
--  and UTF-8 handling it cuts text with.
--
--  Text crosses this interface as UTF-8 Strings, and is handled inside as
--  Wide_Wide_Strings (one element per code point, as Rust's chars).
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Containers.Indefinite_Vectors;
with Ada.Containers.Vectors;
with Ada.Strings.Wide_Wide_Hash;

package Intellectus.Vocab is

   subtype Token_Id is Natural;

   package Id_Vectors is new Ada.Containers.Vectors (Positive, Token_Id);
   subtype Ids is Id_Vectors.Vector;

   type Vocabulary is private;

   procedure Add (V : in out Vocabulary; Token : Wide_Wide_String);   --  next id
   function Length (V : Vocabulary) return Natural;
   function Token (V : Vocabulary; Id : Token_Id) return Wide_Wide_String;

   --  The id of a whole token, or -1; and the longest token, in characters.
   function Find (V : Vocabulary; Token : Wide_Wide_String) return Integer;
   function Longest_Token (V : Vocabulary) return Natural;

   package Piece_Vectors is new Ada.Containers.Indefinite_Vectors (Positive, Wide_Wide_String);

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

end Intellectus.Vocab;
