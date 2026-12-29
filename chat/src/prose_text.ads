--  A text file's bytes as prose for Aeterna's notes: Markdown marks go,
--  and each paragraph, heading or list item becomes a sentence of its own.
--  No I/O (Prose_Files reads the file). In SPARK: proved (tools/prove.sh).
package Prose_Text with SPARK_Mode, Pure is

   pragma Assertion_Policy (Pre => Check, Post => Ignore);

   Max_Text : constant := 2**24;

   --  Whether Text can be text at all: it holds no NUL byte.
   function Is_Text (Text : String) return Boolean is (for all C of Text => C /= ASCII.NUL);

   --  How much of S, a buffer cut short, to keep: up to its last whole line
   --  or sentence, else its last space, else all of it.
   function Good_Cut (S : String) return Positive
   with Pre  => S'Length > 0 and then S'Last < Integer'Last,
        Post => Good_Cut'Result in S'Range;

   --  Room enough in Prose for any Text of this length: a paragraph has at
   --  least one character of its own, and adds at most a full stop and a
   --  space to it.
   function Room (Length : Natural) return Positive is (3 * Length + 3)
   with Pre => Length <= Max_Text;

   --  Text as prose, in Prose (1 .. Used): on each line, leading spaces, #,
   --  > and a list bullet go, and emphasis and code marks (a "_" inside a
   --  word stays); tabs are spaces. Lines run together into a paragraph; an
   --  empty line, a heading or a list item ends it; a paragraph that does
   --  not end a sentence gets a full stop. Paragraphs are separated, and
   --  the prose ended, by one space.
   procedure Convert (Text : String; Prose : out String; Used : out Natural)
   with Pre  => Text'Length <= Max_Text and then Text'Last < Integer'Last and then Prose'First = 1
                and then Prose'Length >= Room (Text'Length),
        Post => Used <= Prose'Length;

end Prose_Text;
