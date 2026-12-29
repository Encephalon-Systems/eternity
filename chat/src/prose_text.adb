package body Prose_Text with SPARK_Mode is

   function Good_Cut (S : String) return Positive is
   begin
      for I in reverse S'First + 1 .. S'Last loop
         if S (I) = ASCII.LF or else (S (I) = ' ' and then S (I - 1) in '.' | '!' | '?') then
            return I;
         end if;
      end loop;
      for I in reverse S'Range loop
         if S (I) = ' ' then
            return I;
         end if;
      end loop;
      return S'Last;
   end Good_Cut;

   procedure Convert (Text : String; Prose : out String; Used : out Natural) is
      Open_Para : Boolean := False;   --  a paragraph is being written: Prose (Used) is its last character

      --  Room is enough for everything written; a write past it is dropped
      --  rather than trusted (for the prover).
      procedure Put (C : Character)
      with Pre  => Prose'First = 1 and then Used <= Prose'Length,
           Post => Used <= Prose'Length and then Used >= Used'Old
      is
      begin
         if Used < Prose'Length then
            Used := Used + 1;
            Prose (Used) := C;
         end if;
      end Put;

      --  The end of the open paragraph, if there is one, written.
      procedure End_Para
      with Pre  => Prose'First = 1 and then Used <= Prose'Length,
           Post => Used <= Prose'Length
      is
      begin
         if Open_Para then
            if Used = 0 or else Prose (Used) not in '.' | '!' | '?' | ':' | ';' then
               Put ('.');
            end if;
            Put (' ');
         end if;
      end End_Para;

      procedure Close_Para
      with Pre  => Prose'First = 1 and then Used <= Prose'Length,
           Post => Used <= Prose'Length and then not Open_Para
      is
      begin
         End_Para;
         Open_Para := False;
      end Close_Para;

      procedure Add_Line (Raw : String)
      with Pre  => Prose'First = 1 and then Used <= Prose'Length and then Raw'Last < Integer'Last,
           Post => Used <= Prose'Length
      is
         First       : Integer := Raw'First;
         Line        : String (1 .. Raw'Length) := [others => ' '];
         Line_Last   : Natural := 0;
         Start, Stop : Natural;
      begin
         --  Leading marks: spaces, #, >, a bullet.
         while First <= Raw'Last and then Raw (First) in ' ' | '#' | '>' | ASCII.HT loop
            pragma Loop_Invariant (First in Raw'Range);
            pragma Loop_Variant (Increases => First);
            First := First + 1;
         end loop;
         if First < Raw'Last and then Raw (First) in '-' | '*' | '+' and then Raw (First + 1) = ' ' then
            Close_Para;
            First := First + 2;
         end if;
         for I in First .. Raw'Last loop
            pragma Loop_Invariant (Line_Last <= I - First and then Line_Last <= Line'Length);
            case Raw (I) is
               when ASCII.HT | ASCII.CR =>
                  Line_Last := Line_Last + 1;
                  Line (Line_Last) := ' ';
               when '*' | '`' | '_' =>
                  --  Emphasis and code marks; a snake_case word keeps its _.
                  if Raw (I) = '_' and then I > Raw'First and then I < Raw'Last
                    and then Raw (I - 1) /= ' ' and then Raw (I + 1) /= ' '
                  then
                     Line_Last := Line_Last + 1;
                     Line (Line_Last) := '_';
                  end if;
               when others =>
                  Line_Last := Line_Last + 1;
                  Line (Line_Last) := Raw (I);
            end case;
         end loop;
         --  The line without the spaces at either end.
         Start := 1;
         while Start <= Line_Last and then Line (Start) = ' ' loop
            pragma Loop_Invariant (Start in 1 .. Line_Last);
            pragma Loop_Variant (Increases => Start);
            Start := Start + 1;
         end loop;
         Stop := Line_Last;
         while Stop >= Start and then Line (Stop) = ' ' loop
            pragma Loop_Invariant (Stop in Start .. Line_Last);
            pragma Loop_Variant (Decreases => Stop);
            Stop := Stop - 1;
         end loop;
         if Stop < Start then
            Close_Para;
            return;
         end if;
         if Raw'Length > 0 and then Raw (Raw'First) = '#' then
            End_Para;   --  a heading is a paragraph of its own
         elsif Open_Para then
            Put (' ');
         end if;
         for I in Start .. Stop loop
            pragma Loop_Invariant (Used <= Prose'Length);
            Put (Line (I));
         end loop;
         Open_Para := True;
         if Raw'Length > 0 and then Raw (Raw'First) = '#' then
            Close_Para;
         end if;
      end Add_Line;

      First : Integer := Text'First;
   begin
      Prose := [others => ' '];
      Used := 0;
      for I in Text'Range loop
         pragma Loop_Invariant (Used <= Prose'Length and then First in Text'First .. I);
         if Text (I) = ASCII.LF then
            Add_Line (Text (First .. I - 1));
            First := I + 1;
         end if;
      end loop;
      if First <= Text'Last then
         Add_Line (Text (First .. Text'Last));
      end if;
      End_Para;
   end Convert;

end Prose_Text;
