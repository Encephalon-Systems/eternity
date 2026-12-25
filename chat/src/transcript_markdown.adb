with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Streams.Stream_IO;
with Safe_Files;

package body Transcript_Markdown is

   File_Path : Unbounded_String;
   Document  : Unbounded_String;

   --  Escaped wherever they stand: they open code, emphasis, links, raw HTML
   --  and entity references inside a paragraph.
   function Inline_Special (C : Character) return Boolean is
     (C in '\' | '`' | '*' | '_' | '[' | ']' | '<' | '>' | '&' | '~');

   --  Escaped at the start of the text: they open a heading, a blockquote, a
   --  list item, a thematic break, a table row or a fence there.
   function Leading_Special (C : Character) return Boolean is
     (C in '#' | '-' | '+' | '=' | '|');

   function Escape (S : String) return String is
      R     : Unbounded_String;
      First : Natural := S'First;
      Last  : Natural := S'Last;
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
                  C := ' ';   --  one entry is one paragraph
               end if;
               if Inline_Special (C)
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
      Document := To_Unbounded_String
        ("# Conversation with Aeterna" & ASCII.LF & ASCII.LF
         & "Eternity Edition, " & Escape (Date) & ", from " & Escape (Time) & "." & ASCII.LF);
      Write;
   end Open;

   --  What, line by line: each line escaped on its own (so each line's
   --  start is guarded), joined by a hard line break (a backslash before
   --  the newline, CommonMark 6.7), each joined line opening with Lead.
   --  Empty lines are dropped: one entry is one paragraph.
   function Lines_Of (What, Lead : String) return String is
      R     : Unbounded_String;
      First : Positive := What'First;
      procedure One (L : String) is
         T : constant String := Escape (L);
      begin
         if T'Length > 0 then
            if Length (R) > 0 then
               Append (R, "\" & ASCII.LF & Lead);
            end if;
            Append (R, T);
         end if;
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
      if Text'Length = 0 then
         return;
      end if;
      if Who'Length = 0 then
         Append (Document, ASCII.LF & "> " & Text & ASCII.LF);
      else
         Append (Document, ASCII.LF & "**" & Escape (Who) & "**, " & Escape (Stamp) & ASCII.LF
                 & ASCII.LF & Text & ASCII.LF);
      end if;
      Write;
   end Add;

   procedure Add_Code (Stamp, Lines : String) is
      Longest, Run : Natural := 0;
      Body_Text    : Unbounded_String;
   begin
      if Lines'Length = 0 then
         return;
      end if;
      for C of Lines loop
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
      declare
         Fence : constant String (1 .. Natural'Max (3, Longest + 1)) := [others => '`'];
      begin
         Append (Document, ASCII.LF & "**Command**, " & Escape (Stamp) & ASCII.LF & ASCII.LF
                 & Fence & "text" & ASCII.LF & Body_Text & ASCII.LF & Fence & ASCII.LF);
      end;
      Write;
   end Add_Code;

   function Path return String is (To_String (File_Path));

end Transcript_Markdown;
