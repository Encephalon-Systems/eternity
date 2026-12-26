--  Damaged files: a weight file or a save file cut short, with bits changed,
--  or with any number in it made absurd, is refused with the one exception
--  its reader promises, or (where the format cannot show the damage) read as
--  a model that runs. Works in a new folder of its own under the temporary
--  folder, removed at the end. The damage is the same in every run.
with Ada.Command_Line;
with Ada.Directories;       use Ada.Directories;
with Ada.Environment_Variables;
with Ada.Exceptions;
with Ada.Streams.Stream_IO;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Aeterna_Saves;         use Aeterna_Saves;
with GNAT.OS_Lib;
with GNAT.SHA256;
with Intellectus.Network;
with Intellectus.Vocab;
with Interfaces;            use Interfaces;

procedure Test_Damage is
   type Unsigned_32_Array is array (Positive range <>) of Unsigned_32;
   type Name_List is array (Positive range <>) of Unbounded_String;

   Failures : Natural := 0;

   procedure Expect (Ok : Boolean; What : String) is
   begin
      Put_Line ((if Ok then "ok   " else "FAIL ") & What);
      if not Ok then
         Failures := Failures + 1;
      end if;
   end Expect;

   Dir     : constant String :=
     Ada.Environment_Variables.Value ("TMPDIR", "/tmp") & "/test_damage-"
     & Ada.Strings.Fixed.Trim
         (Integer'Image (GNAT.OS_Lib.Pid_To_Integer (GNAT.OS_Lib.Current_Process_Id)), Ada.Strings.Left);
   Weights : constant String := Dir & "/tiny.bin";
   Path    : constant String := Dir & "/talk" & Aeterna_Saves.Extension;

   function U (S : String) return Unbounded_String renames To_Unbounded_String;

   --  xorshift, seeded alike each run.
   State : Unsigned_64 := 16#2545_F491_4F6C_DD1D#;
   function Pick (N : Positive) return Natural is   --  0 .. N - 1
   begin
      State := State xor Shift_Left (State, 13);
      State := State xor Shift_Right (State, 7);
      State := State xor Shift_Left (State, 17);
      return Natural (Shift_Right (State, 33) mod Unsigned_64 (N));
   end Pick;

   procedure Put_File (Name, Text : String) is
      use Ada.Streams.Stream_IO;
      F : Ada.Streams.Stream_IO.File_Type;
   begin
      Create (F, Out_File, Name);
      String'Write (Stream (F), Text);
      Close (F);
   end Put_File;

   function Get_File (Name : String) return String is
      use Ada.Streams.Stream_IO;
      F : Ada.Streams.Stream_IO.File_Type;
      S : String (1 .. Natural (Ada.Directories.Size (Name)));
   begin
      Open (F, In_File, Name);
      String'Read (Stream (F), S);
      Close (F);
      return S;
   end Get_File;

   function Word (V : Unsigned_32) return String is
     [Character'Val (V and 255), Character'Val (Shift_Right (V, 8) and 255),
      Character'Val (Shift_Right (V, 16) and 255), Character'Val (Shift_Right (V, 24))];

   Head  : constant := 12 + 6 * 4;
   Vocab : constant := 10;
   Width : constant := 4;
   Deep  : constant := 2;
   FF    : constant := 8;
   Room  : constant := 6;

   function Tiny_Model return String is
      R : Unbounded_String := U ("INTELLECTUS1");
   begin
      for N of Unsigned_32_Array'(Vocab, Width, Deep, 2, FF, Room) loop
         Append (R, Word (N));
      end loop;
      for K in 1 .. Vocab loop
         Append (R, Word (2) & "t" & Character'Val (47 + K));
      end loop;
      for K in 1 .. (Vocab + Room) * Width
                    + Deep * (4 * Width * Width + 2 * Width * FF + 9 * Width + FF) + 2 * Width
      loop
         --  Halves between 2 ** (-7) and 1, of either sign.
         Append (R, Character'Val (Pick (256)) & Character'Val (16#20# + Pick (28) + 128 * Pick (2)));
      end loop;
      return To_String (R);
   end Tiny_Model;

   --  The same shape in the 8-bit file: each matrix in groups of 64 (here
   --  all shorter than one), a half (the scale) and a signed byte a value.
   function Tiny_Model_8 return String is
      R : Unbounded_String := U ("INTELLECTUS2");
      procedure Halves (N : Natural) is
      begin
         for K in 1 .. N loop
            Append (R, Character'Val (Pick (256)) & Character'Val (16#20# + Pick (28) + 128 * Pick (2)));
         end loop;
      end Halves;
      procedure Matrix (N : Natural) is
         K : Natural := 0;
      begin
         while K < N loop
            Halves (1);
            for J in 1 .. Natural'Min (64, N - K) loop
               Append (R, Character'Val (Pick (256)));
            end loop;
            K := K + 64;
         end loop;
      end Matrix;
   begin
      for N of Unsigned_32_Array'(Vocab, Width, Deep, 2, FF, Room) loop
         Append (R, Word (N));
      end loop;
      for K in 1 .. Vocab loop
         Append (R, Word (2) & "t" & Character'Val (47 + K));
      end loop;
      Matrix (Vocab * Width);
      Matrix (Room * Width);
      for L in 1 .. Deep loop
         Halves (2 * Width);
         Matrix (Width * 3 * Width);
         Halves (3 * Width);
         Matrix (Width * Width);
         Halves (3 * Width);
         Matrix (Width * FF);
         Halves (FF);
         Matrix (FF * Width);
         Halves (Width);
      end loop;
      Halves (2 * Width);
      return To_String (R);
   end Tiny_Model_8;

   Refused, Read_Anyway, Wrong : Natural := 0;

   procedure Count_From_Zero is
   begin
      Refused := 0;
      Read_Anyway := 0;
      Wrong := 0;
   end Count_From_Zero;

   procedure Try_Weights (Text : String) is
      use Intellectus.Network;
      M : Model;
   begin
      Put_File (Weights, Text);
      begin
         Load (M, Weights);
      exception
         when Format_Error =>
            Refused := Refused + 1;
            if Shape (M).Vocab /= 0 then
               Wrong := Wrong + 1;   --  M was touched
            end if;
            return;
      end;
      Read_Anyway := Read_Anyway + 1;
      declare
         P : Intellectus.Vocab.Ids;
      begin
         P.Append (3);
         P.Append (4);
         if Natural (Greedy (M, P, 5, 100).Length) > Shape (M).Context then
            Wrong := Wrong + 1;
         end if;
      end;
   exception
      when E : others =>
         Wrong := Wrong + 1;
         Put_Line ("     " & Ada.Exceptions.Exception_Information (E));
   end Try_Weights;

   procedure Try_Save (Text : String) is
   begin
      Put_File (Path, Text);
      declare
         D : constant Save_Data := Read (Path);
      begin
         if Length (D.Updated) = 0 then
            Wrong := Wrong + 1;
         end if;
      end;
      Read_Anyway := Read_Anyway + 1;
   exception
      when Bad_Save => Refused := Refused + 1;
      when E : others =>
         Wrong := Wrong + 1;
         Put_Line ("     " & Ada.Exceptions.Exception_Information (E));
   end Try_Save;

   function Flipped (S : String; At_C : Positive; Bit : Natural) return String is
      R : String := S;
   begin
      R (At_C) := Character'Val (Unsigned_8 (Character'Pos (R (At_C))) xor Shift_Left (Unsigned_8 (1), Bit));
      return R;
   end Flipped;

   --  One to four of: bytes changed, a piece cut out, doubled, or zeroed.
   function Mangled (S : String) return String is
      R : Unbounded_String := U (S);
   begin
      for K in 0 .. Pick (4) loop
         exit when Length (R) < 2;
         declare
            From : constant Positive := 1 + Pick (Length (R));
            To   : constant Positive := Positive'Min (Length (R), From + Pick (40));
         begin
            case Pick (4) is
               when 0 => Replace_Element (R, From, Character'Val (Pick (256)));
               when 1 => Delete (R, From, To);
               when 2 => Insert (R, From, Slice (R, From, To));
               when others => Replace_Slice (R, From, To, [From .. To => ASCII.NUL]);
            end case;
         end;
      end loop;
      return To_String (R);
   end Mangled;

   function Counts return String is
     (" (" & Refused'Image & " refused," & Read_Anyway'Image & " read )");

   Good : constant String := Tiny_Model;
begin
   Create_Directory (Dir);

   ---------------------------------------------------------- the weights
   Try_Weights (Good);
   Expect (Read_Anyway = 1 and then Wrong = 0, "a whole weight file is read");

   Count_From_Zero;
   for N in 0 .. Good'Length - 1 loop
      Try_Weights (Good (1 .. N));
   end loop;
   Try_Weights (Good & "x");
   Expect (Read_Anyway = 0 and then Wrong = 0, "weights cut short anywhere, or too long, are refused" & Counts);

   --  Every number of the header and every token length made absurd.
   Count_From_Zero;
   for K in 0 .. 5 + Vocab loop
      for V of Unsigned_32_Array'(0, 1, 3, 255, 65_536, 16#0100_0000#, 16#7FFF_FFFF#, 16#8000_0000#, 16#FFFF_FFFF#) loop
         declare
            At_N : constant Positive := (if K <= 5 then 13 + 4 * K else Head + 1 + 6 * (K - 6));
         begin
            if Good (At_N .. At_N + 3) /= Word (V) then
               Try_Weights (Good (1 .. At_N - 1) & Word (V) & Good (At_N + 4 .. Good'Last));
            end if;
         end;
      end loop;
   end loop;
   --  One head in place of two fits the file, so it is read.
   Expect (Read_Anyway = 1 and then Wrong = 0, "absurd sizes are refused before memory is reserved" & Counts);

   Count_From_Zero;
   for I in Good'Range loop
      for Bit in 0 .. 7 loop
         Try_Weights (Flipped (Good, I, Bit));
      end loop;
   end loop;
   Expect (Wrong = 0, "any one bit of the weights changed: refused, or a model that runs" & Counts);

   --  The 8-bit file, likewise.
   declare
      Good_8 : constant String := Tiny_Model_8;
   begin
      Count_From_Zero;
      Try_Weights (Good_8);
      Expect (Read_Anyway = 1 and then Wrong = 0, "a whole 8-bit weight file is read");
      Count_From_Zero;
      for N in 0 .. Good_8'Length - 1 loop
         Try_Weights (Good_8 (1 .. N));
      end loop;
      Try_Weights (Good_8 & "x");
      Expect (Read_Anyway = 0 and then Wrong = 0, "8-bit weights cut short anywhere, or too long, are refused" & Counts);
      Count_From_Zero;
      for I in Good_8'Range loop
         for Bit in 0 .. 7 loop
            Try_Weights (Flipped (Good_8, I, Bit));
         end loop;
      end loop;
      Expect (Wrong = 0 and then Refused > 0,
              "any one bit of the 8-bit weights changed: refused, or a model that runs" & Counts);
   end;

   Count_From_Zero;
   for K in 1 .. 20_000 loop
      Try_Weights (Mangled (Good));
   end loop;
   Expect (Wrong = 0, "weights mangled at random: refused, or a model that runs" & Counts);

   Put_File (Weights & ".sha256", GNAT.SHA256.Digest (Good) & "  tiny.bin" & ASCII.LF);
   Count_From_Zero;
   Try_Weights (Good);
   Expect (Read_Anyway = 1 and then Wrong = 0, "weights that match their checksum are read");
   Count_From_Zero;
   for I in Good'Range loop
      for Bit in 0 .. 7 loop
         Try_Weights (Flipped (Good, I, Bit));
      end loop;
   end loop;
   Expect (Read_Anyway = 0 and then Wrong = 0, "with a checksum, any one bit changed is refused" & Counts);
   Put_File (Weights & ".sha256", "");
   Count_From_Zero;
   Try_Weights (Good);
   Expect (Refused = 1 and then Wrong = 0, "an empty checksum file is not taken for a match");

   declare
      M : Intellectus.Network.Model;
      Clean : Natural := 0;
   begin
      for Name of Name_List'(U (Dir & "/none.bin"), U (Dir)) loop
         begin
            Intellectus.Network.Load (M, To_String (Name));
         exception
            when Intellectus.Network.Format_Error => Clean := Clean + 1;
         end;
      end loop;
      Expect (Clean = 2, "a missing file and a folder are refused as weights");
   end;

   ------------------------------------------------------------ the saves
   declare
      D : Save_Data;
   begin
      D.Created := U ("2026-12-25 10:00");
      D.Updated := U ("2026-12-25 10:01");
      D.Memory_Name := U ("Joey");
      D.Facts.Append (Saved_Fact'(U ("user"), U ("named:dog"), U ("Rex"), U ("Your dog is called Rex.")));
      for I in 1 .. 4 loop
         D.Entries.Append (Saved_Entry'(U ("2026-12-25"), U ("10:00"), U ("USER"),
                                        U ("a tab" & ASCII.HT & "a line" & ASCII.LF & "a \ and" & I'Image),
                                        (if I mod 2 = 0 then U ("Rule: r/2" & ASCII.LF & "Entry: e")
                                         else Null_Unbounded_String)));
      end loop;
      Write (Path, D);
   end;
   declare
      Save : constant String := Get_File (Path);
      Sum_At : constant Natural := Ada.Strings.Fixed.Index (Save, "sum" & ASCII.HT);
      Seal_At : constant Natural := Ada.Strings.Fixed.Index (Save, ASCII.HT & "sealed");
      Old  : constant String := Save (1 .. Seal_At - 1) & Save (Seal_At + 7 .. Sum_At - 1);
   begin
      Count_From_Zero;
      Try_Save (Save);
      Try_Save (Old);
      Expect (Read_Anyway = 2 and then Wrong = 0, "a save is read, and so is one from before sums");

      Count_From_Zero;
      for N in 0 .. Save'Length - 1 loop
         Try_Save (Save (1 .. N));
      end loop;
      Try_Save (Save & "x");
      Try_Save (Save (1 .. Seal_At - 1) & Save (Seal_At + 7 .. Save'Last));
      for I in Save'Range loop
         for Bit in 0 .. 7 loop
            Try_Save (Flipped (Save, I, Bit));
         end loop;
      end loop;
      Expect (Read_Anyway = 0 and then Wrong = 0,
              "a save cut short anywhere, or with any one bit changed, is refused" & Counts);

      Count_From_Zero;
      for K in 1 .. 20_000 loop
         Try_Save (Mangled (Old));
      end loop;
      Expect (Wrong = 0, "old saves mangled at random: refused, or read without a fault" & Counts);

      Count_From_Zero;
      for K in 1 .. 20_000 loop
         declare
            Bad : constant String := Mangled (Save);
         begin
            if not Standard."=" (Bad, Save) then
               Try_Save (Bad);
            end if;
         end;
      end loop;
      Expect (Read_Anyway = 0 and then Wrong = 0, "saves mangled at random are refused" & Counts);

      Put_File (Path, Save);
      Put_File (Dir & "/hurt" & Aeterna_Saves.Extension, Flipped (Save, Save'Length / 2, 3));
      declare
         Found : Info_Vectors.Vector;
         Bad   : Name_Vectors.Vector;
      begin
         List (Dir, Found, Bad);
         Expect (Natural (Found.Length) = 1 and then Natural (Bad.Length) = 1
                 and then To_String (Bad (1)) = "hurt" & Aeterna_Saves.Extension,
                 "a damaged save is named, and the others still listed");
      end;
   end;

   Delete_Tree (Dir);
   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Natural'Image (Failures) & " failed");
   Ada.Command_Line.Set_Exit_Status (if Failures = 0 then 0 else 1);
end Test_Damage;
