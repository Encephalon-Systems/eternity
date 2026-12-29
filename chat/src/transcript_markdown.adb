with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Streams.Stream_IO;
with Safe_Files;

package body Transcript_Markdown is

   File_Path : Unbounded_String;
   Document  : Unbounded_String;
   In_Notes  : Boolean := False;   --  the last thing written was a note: the next one joins its quotation
   Said      : Natural := 0;       --  messages since Open
   Ended     : Boolean := False;

   --  Escaped wherever they stand: they open code, emphasis or a link, or
   --  are a backslash, inside a paragraph.
   function Inline_Special (C : Character) return Boolean is
     (C in '\' | '`' | '*' | '[' | ']' | '~');

   --  Escaped at the start of the text: they open a heading, a blockquote, a
   --  list item, a thematic break, a table row or a fence there.
   function Leading_Special (C : Character) return Boolean is
     (C in '#' | '-' | '+' | '=' | '|' | '>' | '_' | '*');

   function Is_Word (C : Character) return Boolean is (C in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9');

   function Escape (S : String) return String is
      R     : Unbounded_String;
      First : Natural := S'First;
      Last  : Natural := S'Last;

      --  Whether S (I), on its own terms, needs a backslash.
      function Needs (I : Positive) return Boolean is
         C      : constant Character := S (I);
         Before : constant Character := (if I > First then S (I - 1) else ' ');
         After  : constant Character := (if I < Last then S (I + 1) else ' ');
      begin
         case C is
            when '_' =>   --  between two letters or digits it cannot be emphasis
               return not (Is_Word (Before) and then Is_Word (After));
            when '*' =>   --  with a space on each side it can neither open nor close emphasis
               return not (Before = ' ' and then After = ' ');
            when '<' =>   --  only before what could open a tag or an address
               return Is_Word (After) or else After in '/' | '!' | '?';
            when '&' =>   --  only where it could begin an entity
               return Is_Word (After) or else After = '#';
            when others =>
               return Inline_Special (C);
         end case;
      end Needs;
   begin
      --  Leading spaces would make an indented code block; trailing ones a
      --  hard line break. Neither is part of what was said.
      while First <= Last and then S (First) in ' ' | ASCII.HT loop
         First := First + 1;
      end loop;
      while Last >= First and then S (Last) in ' ' | ASCII.HT | ASCII.CR | ASCII.LF loop
         Last := Last - 1;
      end loop;
      --  An ordered-list marker: up to nine digits, then "." or ")".
      declare
         D : Natural := First;
      begin
         while D <= Last and then D - First < 9 and then S (D) in '0' .. '9' loop
            D := D + 1;
         end loop;
         for I in First .. Last loop
            declare
               C : Character := S (I);
            begin
               if C in ASCII.HT | ASCII.CR | ASCII.LF then
                  C := ' ';   --  one line is one line
               end if;
               if Needs (I)
                 or else (I = First and then Leading_Special (C))
                 or else (D > First and then I = D and then C in '.' | ')')
               then
                  Append (R, '\');
               end if;
               Append (R, C);
            end;
         end loop;
      end;
      return To_String (R);
   end Escape;

   Failed : Boolean := False;

   --  Whole, to a file beside it that then takes its place: a crash leaves
   --  the old document or the new one. One that cannot be written is tried
   --  again, with all there is to write, at the next entry.
   procedure Write is
      use Ada.Streams.Stream_IO;
      F   : File_Type;
      Tmp : constant String := To_String (File_Path) & ".tmp";
   begin
      if Length (File_Path) = 0 then
         return;
      end if;
      Create (F, Out_File, Tmp);
      String'Write (Stream (F), To_String (Document));
      Close (F);
      Safe_Files.Replace (Tmp, To_String (File_Path));
      Failed := False;
   exception
      when others =>
         Failed := True;
         Safe_Files.Drop (F, Tmp);
   end Write;

   function Failing return Boolean is (Failed);

   procedure Open (Path, Date, Time : String) is
   begin
      File_Path := To_Unbounded_String (Path);
      In_Notes := False;
      Said := 0;
      Ended := False;
      Document := To_Unbounded_String
        ("# Conversation with Aeterna" & ASCII.LF & ASCII.LF
         & "Eternity Edition, " & Escape (Date) & ", from " & Escape (Time) & "." & ASCII.LF);
      Write;
   end Open;

   --  A list item's text, if L is one ("- ", "* ", "+ " or "1. " and so
   --  on, then text): Marker is what to write before it ("- " or "1. "),
   --  Item its text. Marker is "" when L is not an item.
   procedure List_Item (L : String; Marker, Item : out Unbounded_String) is
      --  "• " in UTF-8: the bullet some replies write their lists with.
      Bullet : constant String := Character'Val (16#E2#) & Character'Val (16#80#) & Character'Val (16#A2#) & ' ';
      F : Natural := L'First;
      D : Natural;
   begin
      Marker := Null_Unbounded_String;
      Item := Null_Unbounded_String;
      while F <= L'Last and then L (F) = ' ' loop
         F := F + 1;
      end loop;
      if F + 1 <= L'Last and then L (F) in '-' | '*' | '+' and then L (F + 1) = ' ' then
         Marker := To_Unbounded_String ("- ");
         Item := To_Unbounded_String (L (F + 2 .. L'Last));
      elsif F + 4 <= L'Last and then L (F .. F + 3) = Bullet then
         Marker := To_Unbounded_String ("- ");
         Item := To_Unbounded_String (L (F + 4 .. L'Last));
      else
         D := F;
         while D <= L'Last and then D - F < 9 and then L (D) in '0' .. '9' loop
            D := D + 1;
         end loop;
         if D > F and then D + 1 <= L'Last and then L (D) in '.' | ')' and then L (D + 1) = ' ' then
            Marker := To_Unbounded_String (L (F .. D - 1) & ". ");
            Item := To_Unbounded_String (L (D + 2 .. L'Last));
         end if;
      end if;
      if Length (Item) = 0 then
         Marker := Null_Unbounded_String;   --  a marker alone is not an item
      end if;
   end List_Item;

   --  What, line by line: each line escaped on its own (so each line's
   --  start is guarded). Lines of text are joined by a hard line break (a
   --  backslash before the newline, CommonMark 6.7); an empty line starts a
   --  new paragraph; a run of list items is a list, apart from the text
   --  around it. Every line written opens with Lead ("> " in a quotation).
   function Lines_Of (What, Lead : String) return String is
      R       : Unbounded_String;
      First   : Positive := What'First;
      Pending : Boolean := False;   --  a line of text is open: the next joins it
      Listing : Boolean := False;   --  the last line written was a list item
      Gap     : Boolean := False;   --  an empty line came since the last one written

      procedure One (L : String) is
         Marker, Item : Unbounded_String;
      begin
         if Escape (L)'Length = 0 then
            Gap := Length (R) > 0;
            return;
         end if;
         List_Item (L, Marker, Item);
         if Length (Marker) > 0 then
            if Length (R) > 0 then
               --  A list is apart from the text before it; its items follow one another.
               Append (R, (if Listing and then not Gap then "" else ASCII.LF & Lead) & ASCII.LF & Lead);
            end if;
            Append (R, To_String (Marker) & Escape (To_String (Item)));
            Listing := True;
            Pending := False;
         else
            if Length (R) > 0 then
               if Pending and then not Gap then
                  Append (R, "\" & ASCII.LF & Lead);
               else
                  Append (R, ASCII.LF & Lead & ASCII.LF & Lead);   --  a new paragraph
               end if;
            end if;
            Append (R, Escape (L));
            Pending := True;
            Listing := False;
         end if;
         Gap := False;
      end One;
   begin
      for I in What'Range loop
         if What (I) = ASCII.LF then
            One (What (First .. I - 1));
            First := I + 1;
         end if;
      end loop;
      if First <= What'Last then
         One (What (First .. What'Last));
      end if;
      return To_String (R);
   end Lines_Of;

   procedure Add (Who, Stamp, What : String) is
      Text : constant String := Lines_Of (What, (if Who'Length = 0 then "> " else ""));
   begin
      if Text'Length = 0 or else Ended then
         return;
      end if;
      if Who'Length = 0 then
         --  Notes in a row are one quotation, a paragraph each.
         Append (Document, (if In_Notes then ">" & ASCII.LF else "" & ASCII.LF) & "> " & Text & ASCII.LF);
         In_Notes := True;
      else
         --  The speaker as a small heading: every reader leaves room above
         --  one, so each turn stands apart from the one before.
         Append (Document, ASCII.LF & "#### " & Escape (Who) & ", " & Escape (Stamp) & ASCII.LF
                 & ASCII.LF & Text & ASCII.LF);
         In_Notes := False;
         Said := Said + 1;
      end if;
      Write;
   end Add;

   --  Where the first line of Lines ends (the index of its last character).
   function First_Line_End (Lines : String) return Natural is
      L : Natural := Lines'First - 1;
   begin
      while L + 1 <= Lines'Last and then Lines (L + 1) not in ASCII.LF | ASCII.CR loop
         L := L + 1;
      end loop;
      return L;
   end First_Line_End;

   --  The command a block shows, from its first line "> :name ...": ":name ...".
   function Command_Name (Lines : String) return String is
     (if Lines'Length >= 4 and then Lines (Lines'First .. Lines'First + 2) = "> :"
      then Lines (Lines'First + 2 .. First_Line_End (Lines)) else "");

   procedure Add_Code (Stamp, Lines : String) is
      Name      : constant String := Command_Name (Lines);
      --  The command is the heading; the block holds only what it printed.
      Shown     : constant String :=
        (if Name = "" then Lines
         elsif First_Line_End (Lines) + 1 < Lines'Last then Lines (First_Line_End (Lines) + 2 .. Lines'Last)
         else "");
      Longest, Run : Natural := 0;
      Body_Text    : Unbounded_String;
   begin
      if Lines'Length = 0 or else Ended then
         return;
      end if;
      In_Notes := False;
      for C of Shown loop
         if C = '`' then
            Run := Run + 1;
            Longest := Natural'Max (Longest, Run);
         else
            Run := 0;
         end if;
         if C /= ASCII.CR then
            Append (Body_Text, C);
         end if;
      end loop;
      Append (Document, ASCII.LF & "#### "
              & (if Name = "" then "Command"
                 elsif (for some C of Name => C = '`') then Escape (Name)
                 else "`" & Name & "`")   --  as code, unless a backtick in it would end the code
              & ", "
              & Escape (Stamp) & ASCII.LF);
      if Length (Body_Text) > 0 then
         declare
            Fence : constant String (1 .. Natural'Max (3, Longest + 1)) := [others => '`'];
         begin
            Append (Document, ASCII.LF & Fence & "text" & ASCII.LF & Body_Text & ASCII.LF & Fence & ASCII.LF);
         end;
      end if;
      Write;
   end Add_Code;

   procedure Close (Stamp : String) is
   begin
      if Length (File_Path) = 0 or else Ended then
         return;
      end if;
      Append (Document, ASCII.LF & "---" & ASCII.LF & ASCII.LF & "*Session ended at " & Escape (Stamp) & ", "
              & (if Said = 1 then "1 message" else Natural'Image (Said) (2 .. Natural'Image (Said)'Last) & " messages")
              & ".*" & ASCII.LF);
      Ended := True;
      In_Notes := False;
      Write;
   end Close;

   function Messages return Natural is (Said);

   function Path return String is (To_String (File_Path));

end Transcript_Markdown;
