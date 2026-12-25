--  Text from the terminal and on it, byte by byte: characters of UTF-8,
--  pasted text made safe to keep and show, arrow keys. In SPARK: proved
--  (tools/prove.sh) to stay inside the text whatever the bytes are, and that
--  no control character survives Clean.
with Fenestra.Width;
with Fenestra.Width_Table; use Fenestra.Width_Table;

package Terminal_Text with SPARK_Mode, Pure is

   pragma Assertion_Policy (Pre => Check, Post => Ignore, Ghost => Ignore);

   Max_Length : constant := 100_000_000;

   subtype Continuation is Character range Character'Val (16#80#) .. Character'Val (16#BF#);

   function Byte (C : Character) return Natural is (Character'Pos (C));

   --  How many bytes the character of well-formed UTF-8 at S (I) has; 0 when
   --  there is none (Unicode's table 3-7: no overlong forms or surrogates).
   function Well_Formed (S : String; I : Positive) return Natural is
     (case Byte (S (I)) is
         when 0 .. 16#7F# => 1,
         when 16#C2# .. 16#DF# => (if S'Last - I >= 1 and then S (I + 1) in Continuation then 2 else 0),
         when 16#E0# .. 16#EF# =>
           (if S'Last - I >= 2
              and then S (I + 1) in Continuation and then S (I + 2) in Continuation
              and then (if Byte (S (I)) = 16#E0# then Byte (S (I + 1)) >= 16#A0#)
              and then (if Byte (S (I)) = 16#ED# then Byte (S (I + 1)) <= 16#9F#)
            then 3 else 0),
         when 16#F0# .. 16#F4# =>
           (if S'Last - I >= 3
              and then S (I + 1) in Continuation and then S (I + 2) in Continuation and then S (I + 3) in Continuation
              and then (if Byte (S (I)) = 16#F0# then Byte (S (I + 1)) >= 16#90#)
              and then (if Byte (S (I)) = 16#F4# then Byte (S (I + 1)) <= 16#8F#)
            then 4 else 0),
         when others => 0)
   with Pre  => I in S'Range,
        Post => Well_Formed'Result in 0 .. 4 and then Well_Formed'Result <= S'Last - I + 1;

   --  The bytes of the character at S (I); a malformed byte is one of its own.
   function Step (S : String; I : Positive) return Positive is (Integer'Max (1, Well_Formed (S, I)))
   with Pre  => I in S'Range,
        Post => Step'Result in 1 .. 4 and then Step'Result <= S'Last - I + 1;

   function Code_At (S : String; I : Positive) return Code_Point is
     (case Well_Formed (S, I) is
         when 1 => Code_Point (Byte (S (I))),
         when 2 => Code_Point ((Byte (S (I)) - 16#C0#) * 64 + Byte (S (I + 1)) - 16#80#),
         when 3 => Code_Point ((Byte (S (I)) - 16#E0#) * 4096 + (Byte (S (I + 1)) - 16#80#) * 64
                               + Byte (S (I + 2)) - 16#80#),
         when 4 => Code_Point ((Byte (S (I)) - 16#F0#) * 262_144 + (Byte (S (I + 1)) - 16#80#) * 4096
                               + (Byte (S (I + 2)) - 16#80#) * 64 + Byte (S (I + 3)) - 16#80#),
         when others => 16#FFFD#)
   with Pre => I in S'Range;

   --  The terminal cells it takes, as Fenestra draws it.
   function Cells (S : String; I : Positive) return Natural is (Natural (Fenestra.Width.Of_Code (Code_At (S, I))))
   with Pre => I in S'Range, Post => Cells'Result <= 3;

   ---------------------------------------------------------------- pastes

   --  No control character but a line break: none of C0, no DEL, and none of
   --  C1 (as UTF-8, 16#C2# and then 16#80# .. 16#9F#).
   function Is_Clean (S : String) return Boolean is
     ((for all C of S => C = ASCII.LF or else (C >= ' ' and then C /= ASCII.DEL))
      and then (for all I in S'Range =>
                  (if I < S'Last and then Byte (S (I)) = 16#C2# then Byte (S (I + 1)) not in 16#80# .. 16#9F#)))
   with Ghost, Pre => S'Last < Integer'Last;

   --  Pasted text made fit to keep: line breaks as LF, tabs as spaces, no
   --  other control character (an escape sequence cannot reach the screen),
   --  valid UTF-8, no line break at either end.
   function Clean (S : String) return String
   with Pre  => S'Length <= Max_Length and then S'Last < Integer'Last,
        Post => Clean'Result'Last < Integer'Last and then Is_Clean (Clean'Result)
     and then (if Clean'Result'Length > 0
               then Clean'Result (Clean'Result'First) /= ASCII.LF and then Clean'Result (Clean'Result'Last) /= ASCII.LF);

   ----------------------------------------------------------- arrow keys

   --  +1 when an unmodified Up starts at S (I), -1 for Down, else 0.
   function Arrow (S : String; I : Positive) return Integer is
     (if I in S'Range and then S'Last - I >= 2 and then S (I) = ASCII.ESC and then S (I + 1) in '[' | 'O'
      then (case S (I + 2) is when 'A' => 1, when 'B' => -1, when others => 0)
      else 0)
   with Post => Arrow'Result in -1 .. 1;

   --  How many of the same arrow follow each other from S (I): three bytes each.
   function Arrows (S : String; I : Positive) return Positive
   with Pre  => S'Last < Integer'Last - 3 and then Arrow (S, I) /= 0,
        Post => Arrows'Result <= (S'Last - I + 1) / 3
     and then (for all K in 0 .. Arrows'Result - 1 => Arrow (S, I + 3 * K) = Arrow (S, I));

end Terminal_Text;
