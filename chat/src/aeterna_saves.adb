with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Text_IO;
with Safe_Files;

package body Aeterna_Saves is

   TAB : constant Character := ASCII.HT;

   function Escape (S : String) return String is
      R : Unbounded_String;
   begin
      for C of S loop
         case C is
            when '\'      => Append (R, "\\");
            when ASCII.HT => Append (R, "\t");
            when ASCII.LF => Append (R, "\n");
            when ASCII.CR => Append (R, "\r");
            when others   => Append (R, C);
         end case;
      end loop;
      return To_String (R);
   end Escape;

   function Unescape (S : String) return String is
      R : Unbounded_String;
      I : Natural := S'First;
   begin
      while I <= S'Last loop
         if S (I) = '\' and then I < S'Last then
            case S (I + 1) is
               when 't'    => Append (R, ASCII.HT);
               when 'n'    => Append (R, ASCII.LF);
               when 'r'    => Append (R, ASCII.CR);
               when others => Append (R, S (I + 1));
            end case;
            I := I + 2;
         else
            Append (R, S (I));
            I := I + 1;
         end if;
      end loop;
      return To_String (R);
   end Unescape;

   --  The fields of a line, split at TABs (escaped TABs are not TABs).
   package String_Vectors is new Ada.Containers.Vectors (Positive, Unbounded_String);
   function Fields (L : String) return String_Vectors.Vector is
      V     : String_Vectors.Vector;
      First : Positive := L'First;
   begin
      for I in L'Range loop
         if L (I) = TAB then
            V.Append (To_Unbounded_String (Unescape (L (First .. I - 1))));
            First := I + 1;
         end if;
      end loop;
      V.Append (To_Unbounded_String (Unescape (L (First .. L'Last))));
      return V;
   end Fields;

   function Trimmed (N : Natural) return String is
     (Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Left));

   --  Close and remove what was being written, whatever state it is in.
   procedure Drop (F : in out Ada.Text_IO.File_Type; Tmp : String) is
   begin
      begin
         if Ada.Text_IO.Is_Open (F) then
            Ada.Text_IO.Close (F);
         end if;
      exception
         when others => null;   --  a full disk fails the close too
      end;
      if Ada.Directories.Exists (Tmp) then
         Ada.Directories.Delete_File (Tmp);
      end if;
   exception
      when others => null;
   end Drop;

   procedure Write (Path : String; Data : Save_Data) is
      Tmp   : constant String := Path & ".tmp";
      F     : Ada.Text_IO.File_Type;
      First : constant Positive :=
        Natural'Max (Data.Entries.First_Index, Data.Entries.Last_Index - Max_Entries + 1);
      procedure Line (Parts : String) is
      begin
         Ada.Text_IO.Put (F, Parts);
         Ada.Text_IO.New_Line (F);
      end Line;
   begin
      Ada.Text_IO.Create (F, Ada.Text_IO.Out_File, Tmp);
      Line (Magic & TAB & Trimmed (Version));
      Line ("created" & TAB & Escape (To_String (Data.Created)));
      Line ("updated" & TAB & Escape (To_String (Data.Updated)));
      if Length (Data.Memory_Name) > 0 then
         Line ("memory" & TAB & "user-name" & TAB & Escape (To_String (Data.Memory_Name)));
      end if;
      if Length (Data.Intro_Name) > 0 then
         Line ("conversation" & TAB & "user-name" & TAB & Escape (To_String (Data.Intro_Name)));
      end if;
      for F of Data.Facts loop
         Line ("memory" & TAB & "fact" & TAB & Escape (To_String (F.Subject)) & TAB & Escape (To_String (F.Relation))
               & TAB & Escape (To_String (F.Value)) & TAB & Escape (To_String (F.Said)));
      end loop;
      for I in First .. Data.Entries.Last_Index loop
         declare
            E : Saved_Entry renames Data.Entries (I);
         begin
            Line ("entry" & TAB & Escape (To_String (E.Date)) & TAB & Escape (To_String (E.Stamp))
                  & TAB & Escape (To_String (E.Tag)) & TAB & Escape (To_String (E.Text)));
         end;
      end loop;
      Ada.Text_IO.Close (F);
      Safe_Files.Replace (Tmp, Path);
   exception
      when others =>
         --  Path is as it was; half a file is no use to anyone.
         Drop (F, Tmp);
         raise;
   end Write;

   --  Until 25 December 2026 the old file was deleted before the new one
   --  took its name, so a crash could leave only <name>.aeterna.tmp, whole.
   --  Give such a file its name back. One beside its save file is left alone.
   procedure Recover (Dir : String) is
      use Ada.Directories;
      Found  : String_Vectors.Vector;
      Search : Search_Type;
      Item   : Directory_Entry_Type;
   begin
      Start_Search (Search, Dir, "*" & Extension & ".tmp", [Ordinary_File => True, others => False]);
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Item);
         Found.Append (To_Unbounded_String (Full_Name (Item)));
      end loop;
      End_Search (Search);
      for T of Found loop
         declare
            Tmp  : constant String := To_String (T);
            Path : constant String := Tmp (Tmp'First .. Tmp'Last - 4);
         begin
            if not Exists (Path) and then not Read (Tmp).Entries.Is_Empty then
               Safe_Files.Replace (Tmp, Path);
            end if;
         exception
            when others => null;   --  not a save file, or it cannot be moved
         end;
      end loop;
   end Recover;

   function Read (Path : String) return Save_Data is
      F    : Ada.Text_IO.File_Type;
      Data : Save_Data;
   begin
      Ada.Text_IO.Open (F, Ada.Text_IO.In_File, Path);
      if Ada.Text_IO.End_Of_File (F) then
         Ada.Text_IO.Close (F);
         raise Bad_Save;
      end if;
      declare
         Head : constant String_Vectors.Vector := Fields (Ada.Text_IO.Get_Line (F));
      begin
         if Natural (Head.Length) < 2 or else To_String (Head (1)) /= Magic
           or else To_String (Head (2)) /= Trimmed (Version)
         then
            Ada.Text_IO.Close (F);
            raise Bad_Save;
         end if;
      end;
      while not Ada.Text_IO.End_Of_File (F) loop
         declare
            V    : constant String_Vectors.Vector := Fields (Ada.Text_IO.Get_Line (F));
            N    : constant Natural := Natural (V.Length);
            Kind : constant String := To_String (V (1));
         begin
            if Kind = "created" and then N >= 2 then
               Data.Created := V (2);
            elsif Kind = "updated" and then N >= 2 then
               Data.Updated := V (2);
            elsif Kind = "memory" and then N >= 3 and then To_String (V (2)) = "user-name" then
               Data.Memory_Name := V (3);
            elsif Kind = "memory" and then N >= 6 and then To_String (V (2)) = "fact" then
               Data.Facts.Append (Saved_Fact'(V (3), V (4), V (5), V (6)));
            elsif Kind = "conversation" and then N >= 3 and then To_String (V (2)) = "user-name" then
               Data.Intro_Name := V (3);
            elsif Kind = "entry" and then N >= 5 then
               Data.Entries.Append (Saved_Entry'(V (2), V (3), V (4), V (5)));
            end if;   --  anything else: a later version's record
         end;
      end loop;
      Ada.Text_IO.Close (F);
      return Data;
   exception
      when Bad_Save =>
         raise;
      when others =>
         if Ada.Text_IO.Is_Open (F) then
            Ada.Text_IO.Close (F);
         end if;
         raise Bad_Save;
   end Read;

   function List (Dir : String) return Info_Vectors.Vector is
      use Ada.Directories;
      Result : Info_Vectors.Vector;
      Search : Search_Type;
      Item   : Directory_Entry_Type;
   begin
      if not Exists (Dir) then
         return Result;
      end if;
      Recover (Dir);
      Start_Search (Search, Dir, "*" & Extension, [Ordinary_File => True, others => False]);
      while More_Entries (Search) loop
         Get_Next_Entry (Search, Item);
         declare
            Path : constant String := Full_Name (Item);
            File : constant String := Simple_Name (Item);
         begin
            declare
               D     : constant Save_Data := Read (Path);
               Info  : Save_Info;
            begin
               Info.Name := To_Unbounded_String (File (File'First .. File'Last - Extension'Length));
               Info.Path := To_Unbounded_String (Path);
               Info.Updated := D.Updated;
               Info.User := (if Length (D.Intro_Name) > 0 then D.Intro_Name else D.Memory_Name);
               for E of D.Entries loop
                  if To_String (E.Tag) = "USER" then
                     Info.Turns := Info.Turns + 1;
                  end if;
               end loop;
               --  Newest first: insert before the first older one.
               declare
                  At_Index : Positive := Result.Last_Index + 1;
               begin
                  for I in Result.First_Index .. Result.Last_Index loop
                     if Result (I).Updated < Info.Updated then
                        At_Index := I;
                        exit;
                     end if;
                  end loop;
                  Result.Insert (At_Index, Info);
               end;
            end;
         exception
            when Bad_Save => null;   --  not one of ours
         end;
      end loop;
      End_Search (Search);
      return Result;
   end List;

   function Clean_Name (S : String) return String is
      R : Unbounded_String;
   begin
      for C of Ada.Strings.Fixed.Trim (S, Ada.Strings.Both) loop
         if C in 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '-' | '_' then
            Append (R, C);
         elsif C = ' ' then
            Append (R, '-');
         end if;
      end loop;
      return To_String (R);
   end Clean_Name;

end Aeterna_Saves;
