with Ada.Directories;
with Ada.IO_Exceptions;
with GNAT.OS_Lib;   use GNAT.OS_Lib;
with Interfaces.C;  use Interfaces.C;

package body Safe_Files is

   function C_Fsync (Fd : int) return int
     with Import, Convention => C, External_Name => "fsync";

   --  A file or a folder, as it is now, onto the disk.
   function Synced (Path : String) return Boolean is
      Fd : constant File_Descriptor := Open_Read (Path, Binary);
      Ok : Boolean;
   begin
      if Fd = Invalid_FD then
         return False;
      end if;
      Ok := C_Fsync (int (Fd)) = 0;
      Close (Fd);
      return Ok;
   end Synced;

   procedure Replace (Tmp, Path : String; Durable : Boolean := True) is
      Ok : Boolean;
   begin
      if Durable and then not Synced (Tmp) then
         raise Ada.IO_Exceptions.Use_Error with "cannot write " & Tmp & " to the disk";
      end if;
      --  Not Ada.Directories.Rename: it refuses to replace a file.
      Rename_File (Tmp, Path, Ok);
      if not Ok then
         raise Ada.IO_Exceptions.Use_Error with "cannot move " & Tmp & " to " & Path;
      end if;
      if Durable then
         --  Path is whole either way; some file systems cannot sync a folder.
         Ok := Synced (Ada.Directories.Containing_Directory (Path));
      end if;
   end Replace;

   procedure Drop (F : in out Ada.Streams.Stream_IO.File_Type; Tmp : String) is
   begin
      begin
         if Ada.Streams.Stream_IO.Is_Open (F) then
            Ada.Streams.Stream_IO.Close (F);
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

end Safe_Files;
