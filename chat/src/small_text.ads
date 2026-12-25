--  Numbers and names as the chat writes them.
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Small_Text is

   function Trimmed (N : Natural) return String;   --  "42"
   function Fixed (X : Float) return String;       --  "1.05"
   function Upper (S : String) return String;      --  ASCII letters only

   --  At most the first N characters: a save's time to the minute.
   function Head (S : Unbounded_String; N : Positive) return String is
     (Slice (S, 1, Natural'Min (N, Length (S))));

end Small_Text;
