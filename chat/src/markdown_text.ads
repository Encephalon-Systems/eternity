--  The text of a Markdown transcript, a line at a time: what must be
--  escaped so that a message reads as the words said and nothing more, and
--  which lines are list items. In SPARK: proved (tools/prove.sh).
package Markdown_Text with SPARK_Mode, Pure is

   pragma Assertion_Policy (Pre => Check, Post => Ignore);

   --  Longer lines are cut by the caller; the bound keeps every length an
   --  Integer.
   Max_Line : constant := 2**24;

   --  S as one line of Markdown that says S: a character is escaped only
   --  where it could mean something there ("snake_case", "A & B", "x > y"
   --  and "2 * 3" are written as they are); spaces at either end are
   --  dropped; tabs and line breaks become spaces.
   function Escape (S : String) return String
   with Pre  => S'Length <= Max_Line and then S'Last < Integer'Last,
        Post => Escape'Result'First = 1 and then Escape'Result'Length <= 2 * S'Length
                and then (for all C of Escape'Result => C not in ASCII.LF | ASCII.CR | ASCII.HT);

   type Item_Kind is (Not_An_Item, Bullet, Numbered);

   --  Whether L is a list item ("- ", "* ", "+ ", "• " or "1. ", "1) " and
   --  so on, then text). For one, its text is L (Text_First .. L'Last),
   --  never empty; a numbered one's number is L (Number_First .. Number_Last),
   --  one to nine digits.
   procedure List_Item
     (L : String; Kind : out Item_Kind; Number_First, Number_Last, Text_First : out Natural)
   with Pre  => L'Last < Integer'Last,
        Post => (if Kind /= Not_An_Item then Text_First in L'Range)
                and then (if Kind = Numbered
                          then Number_First in L'Range and then Number_Last in Number_First .. L'Last
                               and then Number_Last - Number_First < 9
                               and then (for all I in Number_First .. Number_Last => L (I) in '0' .. '9'));

end Markdown_Text;
