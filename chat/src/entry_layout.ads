--  The entry box's text over several rows: where each row begins and ends,
--  and where the cursor is. Positions in the text are bytes; the cursor, as
--  in Fenestra's Text_Input, counts characters. In SPARK: proved
--  (tools/prove.sh) that every byte of the text is in one row, in order,
--  and that the cursor is always in the box.
with Terminal_Text;

package Entry_Layout with SPARK_Mode, Pure is

   pragma Assertion_Policy (Pre => Check, Post => Ignore, Ghost => Ignore);

   Max_Length : constant := Terminal_Text.Max_Length;

   --  The text's bytes First .. Last; Last < First for an empty row.
   type Row is record
      First : Positive := 1;
      Last  : Natural := 0;
   end record;
   type Row_Array is array (Positive range <>) of Row;

   type Layout (Most : Positive) is record
      Rows       : Row_Array (1 .. Most);
      Count      : Positive := 1;         --  of Rows in use
      Cursor_Row : Positive := 1;
      Cursor_Col : Natural := 0;         --  cells before the cursor; < Width
   end record;

   function Fits (S : String) return Boolean is (S'First = 1 and then S'Last in 0 .. Max_Length);

   --  Row N + 1 begins where row N ends, or after the line break there.
   function Follows (S : String; Before, Next : Row) return Boolean is
     (Before.Last <= S'Last
      and then (Next.First = Before.Last + 1
                or else (Before.Last < S'Last and then S (Before.Last + 1) = ASCII.LF
                         and then Next.First = Before.Last + 2)))
   with Ghost, Pre => Fits (S);

   function Is_Layout (S : String; L : Layout) return Boolean is
     (L.Count <= L.Most
      and then L.Rows (1).First = 1 and then L.Rows (L.Count).Last = S'Last
      and then (for all R in 1 .. L.Count =>
                  L.Rows (R).First <= S'Last + 1 and then L.Rows (R).Last <= S'Last
                  and then L.Rows (R).First <= L.Rows (R).Last + 1)
      and then (for all R in 2 .. L.Count => Follows (S, L.Rows (R - 1), L.Rows (R))))
   with Ghost, Pre => Fits (S);

   --  S broken at its line breaks, and between words where a row is full; a
   --  longer word is broken within.
   function Lay_Out (S : String; Cursor : Natural; Width : Positive) return Layout
   with Pre  => Fits (S),
        Post => Is_Layout (S, Lay_Out'Result)
     and then Lay_Out'Result.Cursor_Row <= Lay_Out'Result.Count
     and then Lay_Out'Result.Cursor_Col < Width;

   --  The cursor (in characters) in row R, as near column Col as it gets.
   function Cursor_At (S : String; L : Layout; R : Positive; Col : Natural) return Natural
   with Pre  => Fits (S) and then L.Count <= L.Most and then R <= L.Count and then L.Rows (R).Last <= S'Last,
        Post => Cursor_At'Result <= S'Last;

end Entry_Layout;
