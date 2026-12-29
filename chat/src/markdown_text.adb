package body Markdown_Text with SPARK_Mode is

   --  Escaped wherever they stand: they open code, emphasis or a link, or
   --  are a backslash, inside a paragraph.
   function Inline_Special (C : Character) return Boolean is
     (C in '\' | '`' | '*' | '[' | ']' | '~');

   --  Escaped at the start of the text: they open a heading, a blockquote, a
   --  list item, a thematic break, a table row or a fence there.
   function Leading_Special (C : Character) return Boolean is
     (C in '#' | '-' | '+' | '=' | '|' | '>' | '_' | '*');

   function Is_Word (C : Character) return Boolean is (C in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9');

   --  Whether C, between Before and After, needs a backslash on its own terms.
   function Needs (Before, C, After : Character) return Boolean is
     (case C is
         when '_' => not (Is_Word (Before) and then Is_Word (After)),   --  in a word it is no emphasis
         when '*' => not (Before = ' ' and then After = ' '),   --  spaced, it neither opens nor closes
         when '<' => Is_Word (After) or else After in '/' | '!' | '?',   --  only what could open a tag
         when '&' => Is_Word (After) or else After = '#',   --  only what could begin an entity
         when others => Inline_Special (C));

   function Escape (S : String) return String is
      First : Integer := S'First;
      Last  : Integer := S'Last;
      R     : String (1 .. 2 * S'Length) := [others => ' '];
      Used  : Natural := 0;
      D     : Integer;
   begin
      --  Leading spaces would make an indented code block; trailing ones a
      --  hard line break. Neither is part of what was said.
      while First <= Last and then S (First) in ' ' | ASCII.HT loop
         pragma Loop_Invariant (First in S'First .. Last);
         pragma Loop_Variant (Increases => First);
         First := First + 1;
      end loop;
      while Last >= First and then S (Last) in ' ' | ASCII.HT | ASCII.CR | ASCII.LF loop
         pragma Loop_Invariant (Last in First .. S'Last);
         pragma Loop_Variant (Decreases => Last);
         Last := Last - 1;
      end loop;
      if Last < First then
         return "";
      end if;
      --  An ordered-list marker: up to nine digits, then "." or ")".
      D := First;
      while D <= Last and then D - First < 9 and then S (D) in '0' .. '9' loop
         pragma Loop_Invariant (D in First .. Last and then D - First < 9);
         pragma Loop_Variant (Increases => D);
         D := D + 1;
      end loop;
      for I in First .. Last loop
         pragma Loop_Invariant (Used <= 2 * (I - First)
                                and then (for all J in 1 .. Used => R (J) not in ASCII.LF | ASCII.CR | ASCII.HT));
         declare
            function Plain (C : Character) return Character is
              (if C in ASCII.HT | ASCII.CR | ASCII.LF then ' ' else C);   --  one line is one line
            C      : constant Character := Plain (S (I));
            Before : constant Character := (if I > First then Plain (S (I - 1)) else ' ');
            After  : constant Character := (if I < Last then Plain (S (I + 1)) else ' ');
         begin
            if Needs (Before, C, After)
              or else (I = First and then Leading_Special (C))
              or else (D > First and then I = D and then C in '.' | ')')
            then
               Used := Used + 1;
               R (Used) := '\';
            end if;
            Used := Used + 1;
            R (Used) := C;
         end;
      end loop;
      return R (1 .. Used);
   end Escape;

   procedure List_Item
     (L : String; Kind : out Item_Kind; Number_First, Number_Last, Text_First : out Natural)
   is
      --  "• " in UTF-8: the bullet some replies write their lists with.
      Dot : constant String (1 .. 4) :=
        Character'Val (16#E2#) & Character'Val (16#80#) & Character'Val (16#A2#) & ' ';
      F : Integer := L'First;
      D : Integer;
   begin
      Kind := Not_An_Item;
      Number_First := 0;
      Number_Last := 0;
      Text_First := 0;
      while F <= L'Last and then L (F) = ' ' loop
         pragma Loop_Invariant (F in L'Range);
         pragma Loop_Variant (Increases => F);
         F := F + 1;
      end loop;
      if F > L'Last then
         return;
      end if;
      --  A marker alone (nothing after its space) is not an item.
      if F < L'Last - 1 and then L (F) in '-' | '*' | '+' and then L (F + 1) = ' ' then
         Kind := Bullet;
         Text_First := F + 2;
      elsif L'Last - F >= 4 and then L (F .. F + 3) = Dot then
         Kind := Bullet;
         Text_First := F + 4;
      else
         D := F;
         while D <= L'Last and then D - F < 9 and then L (D) in '0' .. '9' loop
            pragma Loop_Invariant (D in F .. L'Last and then D - F < 9
                                   and then (for all I in F .. D => L (I) in '0' .. '9'));
            pragma Loop_Variant (Increases => D);
            D := D + 1;
         end loop;
         if D > F and then D < L'Last - 1 and then L (D) in '.' | ')' and then L (D + 1) = ' ' then
            Kind := Numbered;
            Number_First := F;
            Number_Last := D - 1;
            Text_First := D + 2;
         end if;
      end if;
   end List_Item;

end Markdown_Text;
