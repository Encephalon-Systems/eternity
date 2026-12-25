package body Small_Text is

   function Trimmed (N : Natural) return String is
      S : constant String := Natural'Image (N);
   begin
      return S (S'First + 1 .. S'Last);
   end Trimmed;

   function Fixed (X : Float) return String is
      N : constant Integer := Integer (X * 100.0);
      A : constant Natural := abs N;
      F : constant String := Natural'Image (A mod 100);
   begin
      return (if N < 0 then "-" else "") & Natural'Image (A / 100) (2 .. Natural'Image (A / 100)'Last)
        & "." & (if A mod 100 < 10 then "0" & F (2 .. F'Last) else F (2 .. F'Last));
   end Fixed;

   function Upper (S : String) return String is
      R : String := S;
   begin
      for C of R loop
         if C in 'a' .. 'z' then
            C := Character'Val (Character'Pos (C) - 32);
         end if;
      end loop;
      return R;
   end Upper;

end Small_Text;
