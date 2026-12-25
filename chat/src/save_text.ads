--  Text inside a save file, and the names of save files. In SPARK: proved
--  (tools/prove.sh) that whatever was said is read back exactly as it was
--  written (Round_Trip), that no text can break a file's lines or fields,
--  and that no name can lead out of the saves folder.
package Save_Text with SPARK_Mode, Pure is

   --  Proved, so not also checked each time; what callers owe still is.
   pragma Assertion_Policy (Pre => Check, Post => Ignore, Ghost => Ignore);

   Max_Length : constant := 1_000_000_000;

   function Is_Special (C : Character) return Boolean is (C in '\' | ASCII.HT | ASCII.LF | ASCII.CR);

   --  The length of the first K characters of S once escaped.
   function Place (S : String; K : Natural) return Natural is
     (if K = 0 then 0 else Place (S, K - 1) + (if Is_Special (S (K)) then 2 else 1))
   with Ghost, Pre => S'First = 1 and then S'Last in 0 .. Max_Length and then K <= S'Last,
        Post => Place'Result in K .. 2 * K,
        Subprogram_Variant => (Decreases => K);

   function Letter (C : Character) return Character is
     (case C is when ASCII.HT => 't', when ASCII.LF => 'n', when ASCII.CR => 'r', when others => C);

   --  S on one line, in one field: "\\", "\t", "\n" and "\r" for a
   --  backslash, a tab and the line breaks.
   function Escape (S : String) return String
   with Pre  => S'First = 1 and then S'Last in 0 .. Max_Length,
        Post => Escape'Result'First = 1 and then Escape'Result'Last = Place (S, S'Last)
     and then (for all C of Escape'Result => C not in ASCII.HT | ASCII.LF | ASCII.CR)
     and then (for all K in S'Range =>
                 (if Is_Special (S (K))
                  then Escape'Result (Place (S, K - 1) + 1) = '\'
                    and then Escape'Result (Place (S, K - 1) + 2) = Letter (S (K))
                  else Escape'Result (Place (S, K - 1) + 1) = S (K)));

   --  Reading back: the character that starts at I, and how long it is.
   function Size_At (T : String; I : Positive) return Positive is
     (if T (I) = '\' and then I < T'Last then 2 else 1)
   with Pre => I in T'Range;
   function Char_At (T : String; I : Positive) return Character is
     (if T (I) = '\' and then I < T'Last
      then (case T (I + 1) is when 't' => ASCII.HT, when 'n' => ASCII.LF, when 'r' => ASCII.CR, when others => T (I + 1))
      else T (I))
   with Pre => I in T'Range;

   --  Where the character after the first N starts.
   function After (T : String; N : Natural) return Positive is
     (if N = 0 then 1
      elsif After (T, N - 1) > T'Last then T'Last + 1
      else After (T, N - 1) + Size_At (T, After (T, N - 1)))
   with Ghost, Pre => T'First = 1 and then T'Last in 0 .. 2 * Max_Length,
        Post => After'Result in 1 .. T'Last + 1,
        Subprogram_Variant => (Decreases => N);

   --  The text again. Any T is accepted, also a damaged one.
   function Unescape (T : String) return String
   with Pre  => T'First = 1 and then T'Last in 0 .. 2 * Max_Length,
        Post => Unescape'Result'First = 1 and then Unescape'Result'Last in 0 .. T'Last
     and then After (T, Unescape'Result'Last) = T'Last + 1
     and then (for all N in Unescape'Result'Range =>
                 After (T, N - 1) <= T'Last and then Unescape'Result (N) = Char_At (T, After (T, N - 1)));

   --  What is written is read back.
   procedure Round_Trip (S : String)
   with Ghost, Global => null,
        Pre  => S'First = 1 and then S'Last in 0 .. Max_Length,
        Post => Unescape (Escape (S)) = S;

   function In_Name (C : Character) return Boolean is
     (C in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '_');

   --  A file name from what the user typed: letters, digits, - and _ only,
   --  a space as -; so never a slash, a dot or a control character.
   function Clean_Name (S : String) return String
   with Pre  => S'First = 1 and then S'Last in 0 .. Max_Length,
        Post => Clean_Name'Result'Length <= S'Length
     and then (for all C of Clean_Name'Result => In_Name (C));

end Save_Text;
