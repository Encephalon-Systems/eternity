--  What the terminal sends, told apart (keys, a paste, the mouse wheel), and
--  the entry box's rows. Without a terminal; tests/windows.py types into the
--  real chat.
with Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Entry_Layout;          use Entry_Layout;
with Fenestra.Input;        use Fenestra.Input;
with Fenestra.Terminals.Keys;
with Fenestra.UTF8;

procedure Test_Typing is
   package Keys renames Fenestra.Terminals.Keys;
   use all type Keys.Input_Kind;

   Failures : Natural := 0;

   procedure Expect (Ok : Boolean; What : String) is
   begin
      Put_Line ((if Ok then "ok   " else "FAIL ") & What);
      if not Ok then
         Failures := Failures + 1;
      end if;
   end Expect;

   ESC_Char : constant Character := Character'Val (27);
   Up_Key   : constant String := ESC_Char & "[A";
   Down_Key : constant String := ESC_Char & "OB";
   Open     : constant String := ESC_Char & "[200~";
   Close    : constant String := ESC_Char & "[201~";

   D : Keys.Decoder;

   --  What comes of Bytes (after what is pending), as words.
   function Read (Bytes : String; Quiet : Duration := 0.0) return String is
      I : Keys.Input;
      R : Unbounded_String;
   begin
      Append (D.Pending, Bytes);
      loop
         Keys.Decode (D, Quiet, I);
         case I.Kind is
            when None      => return To_String (R);
            when Key_Press => Append (R, (if I.K.Code = Char then Fenestra.UTF8.Encode (I.K.Ch) else I.K.Code'Image) & ";");
            when Paste     => Append (R, "<" & To_String (I.Text) & ">;");
            when Wheel     => Append (R, "wheel" & I.Lines'Image & ";");
            when Resize    => Append (R, "?");
         end case;
      end loop;
   end Read;

   function Rows_Of (S : String; Width : Positive) return String is
      L : constant Layout := Lay_Out (S, 0, Width);
      R : Unbounded_String;
   begin
      for Row of L.Rows (1 .. L.Count) loop
         Append (R, S (Row.First .. Row.Last) & "|");
      end loop;
      return To_String (R);
   end Rows_Of;

   function Place (S : String; Cursor : Natural; Width : Positive) return String is
      L : constant Layout := Lay_Out (S, Cursor, Width);
   begin
      return L.Cursor_Row'Image & L.Cursor_Col'Image;
   end Place;

   LF : Character renames ASCII.LF;
begin
   Expect (Read ("a" & ASCII.CR & "é") = "a;ENTER;é;", "typing is keys");
   Expect (Read (Open & "one" & ASCII.CR & "two" & Close & "x") = "<one" & LF & "two>;x;", "a paste comes whole, its Enter not a key");
   Expect (Read (Open & "one" & ASCII.CR) = "" and then Read (LF & "two" & ESC_Char & "[20") = ""
           and then Read ("1~") = "<one" & LF & "two>;", "also in pieces, cut anywhere");
   Expect (Read (Open & "lost", 0.5) = "" and then Read ("", 1.0) = "<lost>;", "one whose end is lost comes after a second");
   Expect (Read (ESC_Char & "", 0.0) = "" and then Read ("", 0.1) = "ESC;", "a lone Esc is a key after a pause");
   Expect (Read (Up_Key) = "" and then Read ("", 0.03) = "UP;", "one arrow is the key");
   Expect (Read (Down_Key & "x") = "DOWN;x;", "also with a letter after it");
   Expect (Read (Up_Key & Up_Key & Up_Key) = "wheel 3;", "three at once are the wheel");
   Expect (Read (Down_Key) = "wheel-1;", "so is one just after");
   Expect (Read ("", 0.2) = "" and then Read (Down_Key, 0.03) = "DOWN;", "but not once the wheel has stopped");
   Expect (Read (Up_Key & Up_Key & Down_Key & Down_Key) = "wheel 2;wheel-2;", "the wheel turned back");
   Expect (Read (ESC_Char & "[1;5A" & ESC_Char & "[5~" & ESC_Char & "[<0;1;1M") = "UP;PAGE_UP;", "other sequences as before");

   Expect (Keys.Clean ("a" & ASCII.CR & LF & "b" & LF & "c" & ASCII.CR & LF) = "a" & LF & "b" & LF & "c", "line breaks of any kind");
   Expect (Keys.Clean ("x" & ESC_Char & "[31m" & ASCII.BEL & ASCII.HT & "y" & ASCII.DEL & Character'Val (16#C2#) & Character'Val (16#9B#)) = "x[31m    y",
           "no control character gets in");
   Expect (Keys.Clean (" is " & LF) = " is ", "spaces at the ends stay");
   Expect (Keys.Clean ("é" & Character'Val (16#FF#)) = "é" & Fenestra.UTF8.Encode (Fenestra.UTF8.Replacement), "and it is UTF-8");
   Expect (Keys.Clean ("") = "" and then Read (Open & Close) = "<>;", "an empty paste");

   Expect (Rows_Of ("", 10) = "|" and then Place ("", 0, 10) = " 1 0", "an empty box has a row");
   Expect (Rows_Of ("the harbour is old", 10) = "the |harbour |is old|", "rows break between words");
   Expect (Rows_Of ("abcdefghijklmno", 6) = "abcde|fghij|klmno|", "a long word within");
   Expect (Rows_Of ("a" & LF & LF & "b" & LF, 10) = "a||b||", "a line break ends a row");
   Expect (Rows_Of ("鯨鯨鯨鯨", 6) = "鯨鯨|鯨鯨|", "wide characters take two cells");
   Expect (Place ("the harbour is old", 18, 10) = " 3 6" and then Place ("the harbour is old", 4, 10) = " 2 0", "the cursor's place");
   declare
      S : constant String := "the harbour" & LF & "é is old and the boats are " & LF & "  gone aaaaaaaaaaaaaaaaaaaaaaaaa 鯨x";
      N : Natural := 0;
      Ok, Covered, Held : Boolean := True;
   begin
      for C of S loop
         if Character'Pos (C) not in 16#80# .. 16#BF# then
            N := N + 1;
         end if;
      end loop;
      for Width in 3 .. 40 loop
         for Cursor in 0 .. N loop
            declare
               L    : constant Layout := Lay_Out (S, Cursor, Width);
               Next : Positive := 1;
            begin
               Ok := Ok and then L.Cursor_Col < Width;
               --  Found again from its row and column; one before, where a
               --  space before a line break holds the cursor's cell.
               Held := Held and then
                 (Cursor_At (S, L, L.Cursor_Row, L.Cursor_Col) = Cursor
                  or else (L.Cursor_Col = Width - 1
                           and then Cursor_At (S, L, L.Cursor_Row, L.Cursor_Col) = Cursor - 1));
               for R of L.Rows (1 .. L.Count) loop
                  Covered := Covered and then (R.First = Next or else (R.First = Next + 1 and then S (Next) = LF))
                    and then Fenestra.UTF8.Width (S (R.First .. R.Last)) <= Width;
                  Next := R.Last + 1;
               end loop;
               Covered := Covered and then Next = S'Last + 1;
            end;
         end loop;
      end loop;
      Expect (Covered, "every byte is in one row, and every row fits, at every width");
      Expect (Ok, "the cursor is always in view");
      Expect (Held, "and is found from its row and column");
   end;

   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Failures'Image & " FAILED");
   Ada.Command_Line.Set_Exit_Status (if Failures = 0 then Ada.Command_Line.Success else Ada.Command_Line.Failure);
end Test_Typing;
