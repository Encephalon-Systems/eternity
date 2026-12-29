with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Streams.Stream_IO;
with Ada.Strings.Fixed;
with Ada.Unchecked_Deallocation;
with Prose_Text;

package body Prose_Files is

   function Path_Of (Name : String) return String is
     (if Name'Length >= 2 and then Name (Name'First .. Name'First + 1) = "~/"
      then Ada.Environment_Variables.Value ("HOME", "") & Name (Name'First + 1 .. Name'Last)
      else Name);

   function Is_Text_File (Name : String) return Boolean is
     (Ada.Directories.Exists (Path_Of (Name))
      and then Ada.Directories."=" (Ada.Directories.Kind (Path_Of (Name)), Ada.Directories.Ordinary_File));

   procedure Read (Name : String; Prose, Problem, Left_Out : out Unbounded_String) is
      use Ada.Streams, Ada.Streams.Stream_IO;

      type Buffer is access String;
      procedure Free is new Ada.Unchecked_Deallocation (String, Buffer);
      F    : File_Type;
      Buf  : Buffer := new String (1 .. Max_Read + 1);   --  one more tells a longer file
      Last : Natural := 0;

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
         Last := Prose_Text.Good_Cut (Buf (1 .. Max_Read));
         Left_Out := To_Unbounded_String
           ("The file is longer than Aeterna can keep: it read only the first " & KB (Long_Long_Integer (Last)) & " of "
            & KB (Long_Long_Integer (Size (F))) & ". To give Aeterna the rest, split it into smaller files.");
      end if;
      Close (F);
      if not Prose_Text.Is_Text (Buf (1 .. Last)) then
         Problem := To_Unbounded_String ("is not a text file");
         Free (Buf);
         return;
      end if;
      declare
         Out_Buf : Buffer := new String (1 .. Prose_Text.Room (Last));
         Used    : Natural;
      begin
         Prose_Text.Convert (Buf (1 .. Last), Out_Buf.all, Used);
         Prose := To_Unbounded_String (Out_Buf (1 .. Used));
         Free (Out_Buf);
      end;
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
