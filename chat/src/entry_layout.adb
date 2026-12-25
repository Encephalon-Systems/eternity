with Fenestra.UTF8;
with Fenestra.Width_Table; use Fenestra.Width_Table;

package body Entry_Layout is

   function Cells (S : String) return Natural is (Fenestra.UTF8.Width (S));

   function Lay_Out (S : String; Cursor : Natural; Width : Positive) return Layout is
      L     : Layout;
      Start : Positive := 1;      --  where this row begins
      Break : Natural := 0;       --  where the next could, after a space; 0 for nowhere
      Used  : Natural := 0;       --  cells in this row
      I     : Positive := 1;
      Next  : Positive;
      C     : Code_Point;
      At_I  : Natural := 0;       --  characters before I
      Place : Positive := S'Last + 1;   --  the cursor's byte
   begin
      while I <= S'Last loop
         if At_I = Cursor then
            Place := I;
         end if;
         Fenestra.UTF8.Decode (S, I, C, Next);
         if C = 10 then
            L.Rows.Append (Row'(Start, I - 1));
            Start := Next;
            Break := 0;
            Used := 0;
         else
            declare
               W : constant Natural := Cells (S (I .. Next - 1));
            begin
               --  The last cell is the cursor's, or a space's.
               if Used > 0 and then Used + W > (if C = 32 then Width else Width - 1) then
                  if C /= 32 and then Break > Start then
                     L.Rows.Append (Row'(Start, Break - 1));
                     Start := Break;
                  else
                     L.Rows.Append (Row'(Start, I - 1));
                     Start := I;
                  end if;
                  Used := Cells (S (Start .. I - 1));
                  Break := 0;
               end if;
               Used := Used + W;
               if C = 32 then
                  Break := Next;
               end if;
            end;
         end if;
         I := Next;
         At_I := At_I + 1;
      end loop;
      L.Rows.Append (Row'(Start, S'Last));
      if Used >= Width then
         L.Rows.Append (Row'(S'Last + 1, S'Last));   --  no cell left for the cursor
      end if;
      for R in reverse 1 .. Natural (L.Rows.Length) loop
         if L.Rows (R).First <= Place then
            L.Cursor_Row := R;
            L.Cursor_Col := Natural'Min (Cells (S (L.Rows (R).First .. Place - 1)), Width - 1);
            exit;
         end if;
      end loop;
      return L;
   end Lay_Out;

   function Cursor_At (S : String; L : Layout; R : Positive; Col : Natural) return Natural is
      I    : Positive := 1;
      Next : Positive;
      C    : Code_Point;
      N    : Natural := 0;
      Used : Natural := 0;
      --  The end of a row that ran over is where the next one begins.
      Runs_On : constant Boolean :=
        R < Natural (L.Rows.Length) and then L.Rows (R + 1).First = L.Rows (R).Last + 1;
      Stop    : constant Natural := L.Rows (R).Last;
   begin
      while I <= S'Last loop
         Fenestra.UTF8.Decode (S, I, C, Next);
         if I >= L.Rows (R).First then
            exit when I > Stop or else (Runs_On and then Next > Stop);
            Used := Used + Cells (S (I .. Next - 1));
            exit when Used > Col;
         end if;
         I := Next;
         N := N + 1;
      end loop;
      return N;
   end Cursor_At;

end Entry_Layout;
