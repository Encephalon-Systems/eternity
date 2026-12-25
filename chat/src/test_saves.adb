--  Save files (Aeterna_Saves): what is written is read back; a save is
--  never missing or partial while it is rewritten; one that cannot be
--  written leaves the old one; one an old crash stranded is recovered. Works
--  in a new folder of its own under the temporary folder, removed at the end.
with Ada.Command_Line;
with Ada.Directories;       use Ada.Directories;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;           use Ada.Text_IO;
with Aeterna_Saves;         use Aeterna_Saves;
with GNAT.OS_Lib;

procedure Test_Saves is
   Failures : Natural := 0;

   procedure Expect (Ok : Boolean; What : String) is
   begin
      Put_Line ((if Ok then "ok   " else "FAIL ") & What);
      if not Ok then
         Failures := Failures + 1;
      end if;
   end Expect;

   Dir  : constant String :=
     Ada.Environment_Variables.Value ("TMPDIR", "/tmp") & "/test_saves-"
     & Ada.Strings.Fixed.Trim
         (Integer'Image (GNAT.OS_Lib.Pid_To_Integer (GNAT.OS_Lib.Current_Process_Id)), Ada.Strings.Left);
   Path : constant String := Dir & "/talk" & Aeterna_Saves.Extension;

   function U (S : String) return Unbounded_String renames To_Unbounded_String;

   --  A conversation of N turns; Updated names N, to tell a partial file.
   function Talk (N : Positive) return Save_Data is
      D : Save_Data;
   begin
      D.Created := U ("2026-12-25 10:00");
      D.Updated := U (N'Image);
      D.Memory_Name := U ("Joey");
      D.Facts.Append (Saved_Fact'(U ("user"), U ("named:dog"), U ("Rex"), U ("Your dog is called Rex.")));
      for I in 1 .. N loop
         D.Entries.Append (Saved_Entry'(U ("2026-12-25"), U ("10:00"), U ("USER"),
                                        U ("a tab" & ASCII.HT & "a line" & ASCII.LF & "a \ and" & I'Image),
                                        (if I mod 2 = 0 then U ("Rule: r/2" & ASCII.LF & "Entry: e")
                                         else Null_Unbounded_String)));
      end loop;
      return D;
   end Talk;

   function Whole (P : String) return Boolean is
      D : Save_Data;
   begin
      D := Read (P);
      return To_String (D.Updated) = Natural'Image (Natural (D.Entries.Length));
   exception
      when others => return False;
   end Whole;
begin
   Create_Directory (Dir);

   Write (Path, Talk (3));
   declare
      use type Entry_Vectors.Vector, Fact_Vectors.Vector;
      D : constant Save_Data := Read (Path);
   begin
      Expect (D.Entries = Talk (3).Entries and then D.Facts = Talk (3).Facts
              and then To_String (D.Memory_Name) = "Joey", "what is written is read back");
   end;
   Write (Path, Talk (4));
   Expect (Whole (Path) and then Natural (Read (Path).Entries.Length) = 4, "a save replaces the one before");
   Expect (not Exists (Path & ".tmp"), "no temporary file is left");

   --  Rewritten over and over while this task looks at it.
   declare
      Looks, Bad : Natural := 0;
      protected Finished is
         procedure Set;
         function Get return Boolean;
      private
         Is_Set : Boolean := False;
      end Finished;
      protected body Finished is
         procedure Set is
         begin
            Is_Set := True;
         end Set;
         function Get return Boolean is (Is_Set);
      end Finished;
   begin
      declare
         task Writer;
         task body Writer is
         begin
            for I in 1 .. 400 loop
               Write (Path, Talk (1 + I mod 40));
            end loop;
            Finished.Set;
         exception
            when others => Finished.Set;
         end Writer;
      begin
         while not Finished.Get loop
            Looks := Looks + 1;
            if not Whole (Path) then
               Bad := Bad + 1;
            end if;
         end loop;
      end;
      Expect (Looks > 100 and then Bad = 0,
              "never missing or partial while rewritten (" & Bad'Image & " of" & Looks'Image & " looks )");
   end;

   --  It cannot be written: a folder has the temporary file's name.
   Write (Path, Talk (5));
   Create_Directory (Path & ".tmp");
   declare
      Raised : Boolean := False;
   begin
      begin
         Write (Path, Talk (6));
      exception
         when others => Raised := True;
      end;
      Expect (Raised and then Whole (Path) and then Natural (Read (Path).Entries.Length) = 5,
              "a save that fails leaves the one before");
   end;
   Delete_Directory (Path & ".tmp");

   --  What an older version's crash could leave.
   Write (Dir & "/lost" & Aeterna_Saves.Extension, Talk (7));
   Rename (Dir & "/lost" & Aeterna_Saves.Extension, Dir & "/lost" & Aeterna_Saves.Extension & ".tmp");
   Expect (Natural (List (Dir).Length) = 2 and then Whole (Dir & "/lost" & Aeterna_Saves.Extension),
           "a save stranded under its temporary name is recovered");
   Write (Dir & "/spare" & Aeterna_Saves.Extension, Talk (8));
   Rename (Dir & "/spare" & Aeterna_Saves.Extension, Path & ".tmp");
   Expect (Natural (List (Dir).Length) = 2 and then Natural (Read (Path).Entries.Length) = 5,
           "a temporary file never replaces a save that is there");

   Delete_Tree (Dir);
   New_Line;
   Put_Line (if Failures = 0 then "all passed" else Natural'Image (Failures) & " failed");
   Ada.Command_Line.Set_Exit_Status (if Failures = 0 then 0 else 1);
end Test_Saves;
