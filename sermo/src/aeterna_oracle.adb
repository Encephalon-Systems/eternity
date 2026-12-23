--  The Ada side of Aeterna's parity test: the same lines as Encephalon's
--  crates/lexi/examples/eternity_aeterna.rs (cases mode), from her Prolog
--  rules and Sermo in Ada.
--
--     aeterna_oracle <sermo.bin> <turns.tsv> <eternity/prolog>
with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Environment_Variables;
with Ada.Characters.Handling; use Ada.Characters.Handling;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Interfaces;            use Interfaces;
with Aeterna;               use Aeterna;
with Sermo.Models;          use Sermo.Models;

procedure Aeterna_Oracle is
   function To_Bits is new Ada.Unchecked_Conversion (Float, Unsigned_32);

   function Bits (X : Float) return String is
      Hex : constant String := "0123456789abcdef";
      V   : Unsigned_32 := To_Bits (X);
      S   : String (1 .. 8);
   begin
      for K in reverse S'Range loop
         S (K) := Hex (Natural (V and 15) + 1);
         V := Shift_Right (V, 4);
      end loop;
      return S;
   end Bits;

   function Img (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (Natural'Image (N), Ada.Strings.Left));

   M     : Model;
   Turns  : File_Type;
   Misses : Natural := 0;
begin
   Load (M, Argument (1));
   Start (Argument (3));
   declare
      V : constant String := Ada.Environment_Variables.Value ("AETERNA_GUARDS", "on");
   begin
      Guards := (if V = "off" then Off elsif V = "targeted" then Targeted else Full);
   end;
   Open (Turns, In_File, Argument (2));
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
               for C of Chosen (M, Input, Previous) loop
                  Put_Line ("chosen " & Bits (C.Score) & " " & To_String (C.Text));
               end loop;
               for C of Replies (M, Prompt (M, Previous, Input), WIDTH, MAX_TOKENS) loop
                  declare
                     Reply   : constant String := To_String (C.Text);
                     Written : constant String := Plan_Of (Reply);
                  begin
                     if Written'Length > 0 then
                        Put_Line ("beam " & Bits (C.Score) & " plan:"
                                  & (if Plan_Said (Input, Reply)'Length > 0 then "fits" else "unfit")
                                  & ":" & Written & " | " & Reply);
                     else
                        Put_Line ("beam " & Bits (C.Score) & " free:"
                                  & (if Free_Fits (Input, Reply) then "yes" else "no")
                                  & " guard:" & (if Free_Guard (Input, Reply) then "yes" else "no")
                                  & " | " & Reply);
                     end if;
                  end;
               end loop;
               declare
                  R : constant Response := Respond (M, Input, Previous);
               begin
                  case R.Kind is
                     when By_Plan  => Put_Line ("said plan " & To_String (R.Text));
                     when By_Sermo => Put_Line ("said free " & To_String (R.Text));
                     when Silent   => Put_Line ("said none");
                     when By_Rule  => Put_Line ("said rule " & To_String (R.Text));
                     when By_Knowledge | By_Reasoning | By_Intellectus | By_Calculation | By_Memory => null;
                  end case;
               end;
               --  Not compared with Lexi: what she says with aeterna_ext.pl.
               declare
                  E : constant Response := Converse (M, Input, Previous, Misses);
               begin
                  Put_Line ("ext " & To_Lower (E.Kind'Image) & " " & To_String (E.Text));
               end;
            end;
         end if;
      end;
   end loop;
   Close (Turns);
end Aeterna_Oracle;
