--  The Ada side of tests/intellectus_parity.sh: for each case
--  (context TAB input), the prompt's ids, the greedy reading's ids and its
--  text, as Encephalon's eternity_intellectus example prints them.
with Ada.Command_Line;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with Intellectus;
with Intellectus.Network;
with Intellectus.Reader;
with Intellectus.Vocab; use Intellectus.Vocab;

procedure Intellectus_Oracle is
   M : Intellectus.Network.Model;
   F : File_Type;

   function Image (T : Ids) return String is
      use Ada.Strings.Unbounded;
      Result : Unbounded_String;
   begin
      for I in 1 .. Natural (T.Length) loop
         if I > 1 then
            Append (Result, " ");
         end if;
         Append (Result, Ada.Strings.Fixed.Trim (Natural'Image (T (I)), Ada.Strings.Left));
      end loop;
      return To_String (Result);
   end Image;
begin
   if Ada.Command_Line.Argument_Count /= 2 then
      Put_Line (Standard_Error, "usage: intellectus_oracle <intellectus.bin> <cases.tsv>");
      Ada.Command_Line.Set_Exit_Status (2);
      return;
   end if;
   Intellectus.Network.Load (M, Ada.Command_Line.Argument (1));
   Open (F, In_File, Ada.Command_Line.Argument (2));
   while not End_Of_File (F) loop
      declare
         Line : constant String := Get_Line (F);
         Tab  : constant Natural := Ada.Strings.Fixed.Index (Line, [1 => ASCII.HT]);
         Ctx  : constant String := (if Tab = 0 then "" else Line (Line'First .. Tab - 1));
         Inp  : constant String := (if Tab = 0 then Line else Line (Tab + 1 .. Line'Last));
         V    : constant Vocabulary := Intellectus.Network.Vocabulary (M);
         P    : constant Ids := Intellectus.Reader.Prompt (V, Ctx, Inp);
         N    : constant Natural := Intellectus.Network.Shape (M).Context;
      begin
         Put_Line ("prompt " & Image (P));
         if Natural (P.Length) >= N then
            Put_Line ("read too long");
         else
            declare
               T : constant Ids := Intellectus.Network.Greedy (M, P, Intellectus.STOP, N);
            begin
               Put_Line ("ids " & Image (T));
               Put_Line ("read " & Intellectus.Reader.Decode (V, T));
            end;
         end if;
      end;
   end loop;
   Close (F);
end Intellectus_Oracle;
