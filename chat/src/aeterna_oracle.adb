--  The Ada side of Aeterna's plan test (tests/aeterna/run.sh): the same
--  lines as Encephalon's crates/lexi/examples/eternity_aeterna.rs
--  (plan-cases mode), from her Prolog rules, then what she would say.
--
--     aeterna_oracle <turns.tsv> <eternity/prolog>
with Ada.Command_Line;        use Ada.Command_Line;
with Ada.Characters.Handling; use Ada.Characters.Handling;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;   use Ada.Strings.Unbounded;
with Ada.Text_IO;             use Ada.Text_IO;
with Aeterna;                 use Aeterna;

procedure Aeterna_Oracle is
   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Left));

   Turns  : File_Type;
   Misses : Natural := 0;
begin
   if Argument_Count /= 2 then
      Put_Line (Standard_Error, "usage: aeterna_oracle <turns.tsv> <eternity/prolog>");
      Set_Exit_Status (2);
      return;
   end if;
   Start (Argument (2));
   Open (Turns, In_File, Argument (1));
   while not End_Of_File (Turns) loop
      declare
         Line : constant String := Get_Line (Turns);
         T    : constant Natural := Ada.Strings.Fixed.Index (Line, [ASCII.HT]);
      begin
         if Ada.Strings.Fixed.Trim (Line, Ada.Strings.Both)'Length > 0 and then Line (Line'First) /= '#' then
            declare
               Previous : constant String := (if T > 0 then Line (Line'First .. T - 1) else "");
               Input    : constant String := (if T > 0 then Line (T + 1 .. Line'Last) else Line);
            begin
               Put_Line ("turn " & Line);
               for F of Fit_Lines (Input) loop
                  Put_Line ("fit " & (if F.Fits then "yes " else "no ") & To_String (F.Text));
               end loop;
               for C of Candidates (Input) loop
                  Put_Line ("cand " & Img (C.Slots) & " " & To_String (C.Text));
               end loop;
               --  Not compared with Lexi: what she would say.
               declare
                  E : constant Response := Converse (Input, Previous, Misses);
               begin
                  Put_Line ("said " & To_Lower (E.Kind'Image) & " " & To_String (E.Text));
               end;
            end;
         end if;
      end;
   end loop;
   Close (Turns);
end Aeterna_Oracle;
