with Ada.Directories;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with GNAT.OS_Lib;           use GNAT.OS_Lib;
with Interfaces.C;          use Interfaces.C;
with Interfaces;

package body Save_Locks is

   --  POSIX lockf, from the file's current position on.
   function C_Lockf (Fd, Cmd : int; Len : long) return int
     with Import, Convention => C, External_Name => "lockf";
   function C_Lseek (Fd : int; Offset : long; Whence : int) return long
     with Import, Convention => C, External_Name => "lseek";
   F_ULOCK : constant := 0;
   F_TLOCK : constant := 2;
   F_TEST  : constant := 3;
   EAGAIN  : constant := 11;
   EACCES  : constant := 13;

   --  One descriptor, never closed while a claim is held: closing any
   --  descriptor of a file ends all the process's locks on it.
   Lock_File : Unbounded_String;
   Fd        : File_Descriptor := Invalid_FD;

   --  The descriptor at Path's own byte. False when there is none to use.
   function At_Byte (Path : String) return Boolean is
      use type Interfaces.Unsigned_64;
      File : constant String := Ada.Directories.Containing_Directory (Path) & "/.lock";
      H    : Interfaces.Unsigned_64 := 16#CBF2_9CE4_8422_2325#;   --  FNV-1a
      Spot : Long_Integer;
   begin
      if To_String (Lock_File) /= File then
         if Fd /= Invalid_FD then
            Close (Fd);
         end if;
         Fd := Open_Read_Write (File, Binary);
         if Fd = Invalid_FD then
            Fd := Create_New_File (File, Binary);
         end if;
         if Fd = Invalid_FD then
            Fd := Open_Read_Write (File, Binary);   --  another window made it just now
         end if;
         Lock_File := (if Fd = Invalid_FD then Null_Unbounded_String else To_Unbounded_String (File));
      end if;
      if Fd = Invalid_FD then
         return False;
      end if;
      for C of Ada.Directories.Simple_Name (Path) loop
         H := (H xor Character'Pos (C)) * 16#100_0000_01B3#;
      end loop;
      --  40 bits: within every file system's largest offset.
      Spot := Long_Integer (H mod 2 ** 40);
      return C_Lseek (int (Fd), long (Spot), 0) = long (Spot);
   end At_Byte;

   function Claim (Path : String) return Claim_Result is
   begin
      if not At_Byte (Path) then
         return Cannot_Tell;
      end if;
      if C_Lockf (int (Fd), F_TLOCK, 1) = 0 then
         return Claimed;
      end if;
      return (if Errno in EAGAIN | EACCES then In_Use_Elsewhere else Cannot_Tell);
   end Claim;

   procedure Release (Path : String) is
      Ignored : int;
   begin
      if At_Byte (Path) then
         Ignored := C_Lockf (int (Fd), F_ULOCK, 1);
      end if;
   end Release;

   function In_Use (Path : String) return Boolean is
     (At_Byte (Path) and then C_Lockf (int (Fd), F_TEST, 1) /= 0 and then Errno in EAGAIN | EACCES);

end Save_Locks;
