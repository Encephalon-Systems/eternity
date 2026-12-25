--  The entry box's text over several rows: where each row begins and ends,
--  and where the cursor is. Pure. Positions in the text are bytes; the
--  cursor, as in Fenestra's Text_Input, counts characters.
with Ada.Containers.Vectors;

package Entry_Layout is

   --  The text's bytes First .. Last; Last < First for an empty row.
   type Row is record
      First : Positive;
      Last  : Natural;
   end record;
   package Row_Vectors is new Ada.Containers.Vectors (Positive, Row);

   type Layout is record
      Rows       : Row_Vectors.Vector;   --  at least one
      Cursor_Row : Positive := 1;
      Cursor_Col : Natural := 0;         --  cells before the cursor; < Width
   end record;

   --  S (from 1) broken at its line breaks, and between words where a row
   --  is full; a longer word is broken within.
   function Lay_Out (S : String; Cursor : Natural; Width : Positive) return Layout
   with Pre => S'First = 1;

   --  The cursor (in characters) in row R, as near column Col as it gets.
   function Cursor_At (S : String; L : Layout; R : Positive; Col : Natural) return Natural
   with Pre => S'First = 1 and then R <= Natural (L.Rows.Length);

end Entry_Layout;
