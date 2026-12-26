with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Streams.Stream_IO;
with Ada.Strings.Fixed;
with Ada.Unchecked_Deallocation;

package body Prose_Files is

   function Path_Of (Name : String) return String is
     (if Name'Length >= 2 and then Name (Name'First .. Name'First + 1) = "~/"
      then Ada.Environment_Variables.Value ("HOME", "") & Name (Name'First + 1 .. Name'Last)
      else Name);

   function Is_Text_File (Name : String) return Boolean is
     (Ada.Directories.Exists (Path_Of (Name))
      and then Ada.Directories."=" (Ada.Directories.Kind (Path_Of (Name)), Ada.Directories.Ordinary_File));

   --  How much of the full buffer S to keep: up to its last whole line or
   --  sentence, else its last space, else all of it.
   function Good_Cut (S : String) return Natural is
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

   procedure Read (Name : String; Prose, Problem, Left_Out : out Unbounded_String) is
      use Ada.Streams, Ada.Streams.Stream_IO;

      type Buffer is access String;
      procedure Free is new Ada.Unchecked_Deallocation (String, Buffer);
      F    : File_Type;
      Buf  : Buffer := new String (1 .. Max_Read + 1);   --  one more tells a longer file
      Last : Natural := 0;
      Para : Unbounded_String;

      procedure Close_Para is
         T : constant String := Ada.Strings.Fixed.Trim (To_String (Para), Ada.Strings.Both);
      begin
         if T'Length > 0 then
            Append (Prose, T);
            if T (T'Last) not in '.' | '!' | '?' | ':' | ';' then
               Append (Prose, ".");
            end if;
            Append (Prose, " ");
         end if;
         Para := Null_Unbounded_String;
      end Close_Para;

      procedure Add_Line (Raw : String) is
         Line  : Unbounded_String;
         First : Positive := Raw'First;
      begin
         --  Leading marks: spaces, #, >, a bullet.
         while First <= Raw'Last and then Raw (First) in ' ' | '#' | '>' | ASCII.HT loop
            First := First + 1;
         end loop;
         if First < Raw'Last and then Raw (First) in '-' | '*' | '+' and then Raw (First + 1) = ' ' then
            Close_Para;
            First := First + 2;
         end if;
         for I in First .. Raw'Last loop
            case Raw (I) is
               when ASCII.HT | ASCII.CR => Append (Line, ' ');
               when '*' | '`' | '_' =>
                  --  Emphasis and code marks; a snake_case word keeps its _.
                  if Raw (I) = '_' and then I > Raw'First and then I < Raw'Last
                    and then Raw (I - 1) /= ' ' and then Raw (I + 1) /= ' '
                  then
                     Append (Line, '_');
                  end if;
               when others => Append (Line, Raw (I));
            end case;
         end loop;
         declare
            T : constant String := Ada.Strings.Fixed.Trim (To_String (Line), Ada.Strings.Both);
         begin
            if T'Length = 0 then
               Close_Para;
            elsif Raw'Length > 0 and then Raw (Raw'First) = '#' then
               Close_Para;
               Para := To_Unbounded_String (T);
               Close_Para;
            else
               if Length (Para) > 0 then
                  Append (Para, " ");
               end if;
               Append (Para, T);
            end if;
         end;
      end Add_Line;

      function KB (Bytes : Long_Long_Integer) return String is
        (Ada.Strings.Fixed.Trim (Long_Long_Integer'Image ((Bytes + 1023) / 1024), Ada.Strings.Left) & " KB");
   begin
      Prose := Null_Unbounded_String;
      Problem := Null_Unbounded_String;
      Left_Out := Null_Unbounded_String;
      Open (F, In_File, Path_Of (Name));
      while Last < Buf'Last loop
         declare
            Chunk : Stream_Element_Array (1 .. Stream_Element_Offset (Natural'Min (65_536, Buf'Last - Last)));
            Got   : Stream_Element_Offset;
         begin
            Read (F, Chunk, Got);
            exit when Got = 0;
            for I in 1 .. Got loop
               Last := Last + 1;
               Buf (Last) := Character'Val (Chunk (I));
            end loop;
         end;
      end loop;
      if Last > Max_Read then
         Last := Good_Cut (Buf (1 .. Max_Read));
         Left_Out := To_Unbounded_String
           ("The file is longer than Aeterna can keep: it read only the first " & KB (Long_Long_Integer (Last)) & " of "
            & KB (Long_Long_Integer (Size (F))) & ". To give Aeterna the rest, split it into smaller files.");
      end if;
      Close (F);
      if (for some I in 1 .. Last => Buf (I) = ASCII.NUL) then
         Problem := To_Unbounded_String ("is not a text file");
         Free (Buf);
         return;
      end if;
      declare
         First : Positive := 1;
      begin
         for I in 1 .. Last loop
            if Buf (I) = ASCII.LF then
               Add_Line (Buf (First .. I - 1));
               First := I + 1;
            end if;
         end loop;
         if First <= Last then
            Add_Line (Buf (First .. Last));
         end if;
      end;
      Close_Para;
      Free (Buf);
      if Length (Prose) = 0 then
         Problem := To_Unbounded_String ("has no text in it");
      end if;
   exception
      when others =>
         if Is_Open (F) then
            Close (F);
         end if;
         Free (Buf);
         Problem := To_Unbounded_String ("could not be read");
   end Read;

end Prose_Files;
