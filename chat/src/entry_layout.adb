with Terminal_Text; use Terminal_Text;

package body Entry_Layout with SPARK_Mode is

   pragma Assertion_Policy (Ignore);

   --  The cells of S (First .. Last).
   function Cells_Of (S : String; First : Positive; Last : Natural) return Natural
   with Pre  => Fits (S) and then Last <= S'Last and then First <= Last + 1,
        Post => Cells_Of'Result <= 3 * (Last - First + 1)
   is
      I : Positive := First;
      N : Natural := 0;
   begin
      while I <= Last loop
         pragma Loop_Invariant (I in First .. Last and then N <= 3 * (I - First));
         pragma Loop_Variant (Increases => I);
         N := N + Cells (S, I);
         I := I + Step (S, I);
      end loop;
      return N;
   end Cells_Of;

   function Lay_Out (S : String; Cursor : Natural; Width : Positive) return Layout is
      L     : Layout (S'Last + 2);
      Done  : Natural := 0;       --  rows finished
      Start : Positive := 1;      --  where this row begins
      Break : Natural := 0;       --  where the next could, after a space; 0 for nowhere
      Used  : Natural := 0;       --  cells in this row
      I     : Positive := 1;
      Next  : Positive;
      At_I  : Natural := 0;       --  characters before I
      Place : Positive := S'Last + 1;   --  the cursor's byte

      --  The rows so far hold the text before Start.
      function Kept return Boolean is
        (Done <= S'Last and then Start <= S'Last + 1
         and then (if Done = 0 then Start = 1
                   else L.Rows (1).First = 1 and then Follows (S, L.Rows (Done), (Start, S'Last)))
         and then (for all R in 1 .. Done =>
                     L.Rows (R).First <= S'Last + 1 and then L.Rows (R).Last <= S'Last
                     and then L.Rows (R).First <= L.Rows (R).Last + 1)
         and then (for all R in 2 .. Done => Follows (S, L.Rows (R - 1), L.Rows (R))))
      with Ghost, Pre => Fits (S);

      --  This row ends at Last; the next begins at Then_From.
      procedure End_Row (Last : Natural; Then_From : Positive)
      with Pre  => Fits (S) and then Done <= S'Last and then Done < Start and then Start <= S'Last
                     and then Last <= S'Last and then Start <= Last + 1 and then Then_From > Start
                     and then Then_From <= S'Last + 1
                     and then (Then_From = Last + 1
                               or else (Last < S'Last and then S (Last + 1) = ASCII.LF and then Then_From = Last + 2))
                     and then Kept and then L.Cursor_Row = 1,
           Post => Done = Done'Old + 1 and then Done < Start and then Start = Then_From and then Break = 0
                     and then Kept and then L.Cursor_Row = 1
      is
      begin
         Done := Done + 1;
         L.Rows (Done) := (Start, Last);
         Start := Then_From;
         Break := 0;
      end End_Row;

   begin
      while I <= S'Last loop
         pragma Loop_Invariant (Kept and then L.Cursor_Row = 1 and then Done < Start and then Start <= I);
         pragma Loop_Invariant (Break = 0 or else Break in Start + 1 .. I);
         pragma Loop_Invariant (Used <= 3 * (I - Start) and then At_I < I);
         pragma Loop_Invariant (Place <= S'Last + 1);
         pragma Loop_Variant (Increases => I);
         if At_I = Cursor then
            Place := I;
         end if;
         Next := I + Step (S, I);
         if S (I) = ASCII.LF then
            End_Row (I - 1, Next);
            Used := 0;
         else
            declare
               W : constant Natural := Cells (S, I);
            begin
               --  The last cell is the cursor's, or a space's.
               if Used > 0 and then Used > (if S (I) = ' ' then Width else Width - 1) - W then
                  if S (I) /= ' ' and then Break > 0 then
                     End_Row (Break - 1, Break);
                  else
                     End_Row (I - 1, I);
                  end if;
                  Used := Cells_Of (S, Start, I - 1);
               end if;
               Used := Used + W;
               if S (I) = ' ' then
                  Break := Next;
               end if;
            end;
         end if;
         I := Next;
         At_I := At_I + 1;
      end loop;
      Done := Done + 1;
      L.Rows (Done) := (Start, S'Last);
      if Used >= Width then
         Done := Done + 1;
         L.Rows (Done) := (S'Last + 1, S'Last);   --  no cell left for the cursor
      end if;
      L.Count := Done;
      while L.Cursor_Row < L.Count and then L.Rows (L.Cursor_Row + 1).First <= Place loop
         pragma Loop_Invariant (L.Cursor_Row < L.Count and then L.Count = L.Count'Loop_Entry);
         pragma Loop_Invariant (for all R in 1 .. L.Count => L.Rows (R) = L.Rows'Loop_Entry (R));
         pragma Loop_Invariant (L.Rows (L.Cursor_Row).First <= Place);
         pragma Loop_Variant (Increases => L.Cursor_Row);
         L.Cursor_Row := L.Cursor_Row + 1;
      end loop;
      L.Cursor_Col := Natural'Min (Cells_Of (S, L.Rows (L.Cursor_Row).First, Place - 1), Width - 1);
      return L;
   end Lay_Out;

   function Cursor_At (S : String; L : Layout; R : Positive; Col : Natural) return Natural is
      I    : Positive := 1;
      Next : Positive;
      N    : Natural := 0;
      Used : Natural := 0;
      Stop : constant Natural := L.Rows (R).Last;
      --  The end of a row that ran over is where the next one begins.
      Runs_On : constant Boolean := R < L.Count and then L.Rows (R + 1).First = Stop + 1;
   begin
      while I <= S'Last loop
         pragma Loop_Invariant (N < I and then Used <= 3 * (I - 1));
         pragma Loop_Variant (Increases => I);
         Next := I + Step (S, I);
         if I >= L.Rows (R).First then
            exit when I > Stop or else (Runs_On and then Next > Stop);
            Used := Used + Cells (S, I);
            exit when Used > Col;
         end if;
         I := Next;
         N := N + 1;
      end loop;
      return N;
   end Cursor_At;

end Entry_Layout;
