--  The Ada side of the parity test: the same output as Encephalon's
--  crates/lexi/examples/eternity_sermo.rs, from the same cases, with every
--  float as its bits, so the two can be compared with diff.
--
--     sermo_oracle <sermo.bin> <cases.tsv>
with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Ada.Unchecked_Conversion;
with Interfaces;            use Interfaces;
with Sermo.Models;          use Sermo.Models;
with Sermo.Vocab;           use Sermo.Vocab;

procedure Sermo_Oracle is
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

   function Image (T : Ids) return String is
      R : Unbounded_String;
   begin
      for K in 1 .. Natural (T.Length) loop
         Append (R, (if K > 1 then " " else "") & Img (T (K)));
      end loop;
      return To_String (R);
   end Image;

   Scored : constant Reply_List :=
     [To_Unbounded_String ("That sounds lovely."), To_Unbounded_String ("What do you like to do?"),
      To_Unbounded_String ("I'm sorry to hear that."), To_Unbounded_String ("Hello!")];

   M     : Model;
   Cases : File_Type;
   Tab   : constant Character := ASCII.HT;
begin
   Load (M, Argument (1));
   Open (Cases, In_File, Argument (2));
   while not End_Of_File (Cases) loop
      declare
         Line : constant String := Get_Line (Cases);
         T    : constant Natural := Ada.Strings.Fixed.Index (Line, [Tab]);
      begin
         if Line'Length = 0 or else Line (Line'First) = '#' then
            null;
         elsif Line'Length >= 4 and then Line (Line'First .. Line'First + 3) = "tok" & Tab then
            declare
               E : constant Ids := Encode (Sermo.Models.Vocabulary (M), Line (Line'First + 4 .. Line'Last));
            begin
               Put_Line ("tok " & Image (E));
               Put_Line ("dec " & Decode (Sermo.Models.Vocabulary (M), E));
            end;
         else
            declare
               Previous : constant String := (if T > 0 then Line (Line'First .. T - 1) else "");
               Input    : constant String := (if T > 0 then Line (T + 1 .. Line'Last) else Line);
               P        : constant Ids := Prompt (M, Previous, Input);
               LP       : constant Log_Probs := Next (M, P);
               Taken    : array (LP'Range) of Boolean := [others => False];
               Top      : Unbounded_String;
            begin
               Put_Line ("case " & Line);
               Put_Line ("ids " & Image (P));
               --  The ten likeliest, ties by id.
               for K in 1 .. 10 loop
                  declare
                     Best : Integer := -1;
                  begin
                     for V in LP'Range loop
                        if not Taken (V) and then (Best < 0 or else LP (V) > LP (Best)) then
                           Best := V;
                        end if;
                     end loop;
                     Taken (Best) := True;
                     Append (Top, (if K > 1 then " " else "") & Img (Best) & ":" & Bits (LP (Best)));
                  end;
               end loop;
               Put_Line ("top " & To_String (Top));
               for C of Replies (M, P, Width => 4, Max_Tokens => 32) loop
                  Put_Line ("reply " & Bits (C.Score) & " " & To_String (C.Text));
               end loop;
               declare
                  S : constant Score_List := Score_All (M, P, Scored);
               begin
                  for K in S'Range loop
                     Put_Line ("score " & Bits (S (K)) & " " & To_String (Scored (K)));
                  end loop;
               end;
            end;
         end if;
      end;
   end loop;
   Close (Cases);
end Sermo_Oracle;
