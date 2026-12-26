with Interfaces.C;
with Ada.Directories;
with Ada.Environment_Variables;
with Ada.Text_IO;

with Interfaces.C.Strings;

package body Safeguards is

   use Interfaces.C;
   use type Interfaces.C.Strings.chars_ptr;

   function Geteuid return unsigned
     with Import, Convention => C, External_Name => "geteuid";

   function As_Root return Boolean is (Geteuid = 0);

   function Realpath (Path : Strings.chars_ptr; Resolved : Strings.chars_ptr) return Strings.chars_ptr
     with Import, Convention => C, External_Name => "realpath";
   procedure Free (P : Strings.chars_ptr)
     with Import, Convention => C, External_Name => "free";

   --  Path with its links followed; for a file not yet made, its folder's.
   function Resolved (Path : String) return String is
      C_Path : Strings.chars_ptr := Strings.New_String (Path);
      R      : constant Strings.chars_ptr := Realpath (C_Path, Strings.Null_Ptr);
   begin
      Strings.Free (C_Path);
      if R = Strings.Null_Ptr then
         declare
            Parent : constant String :=
              (if Path'Length > 0 then Ada.Directories.Containing_Directory (Path) else "");
         begin
            return (if Parent'Length > 0 and then Parent /= Path and then Ada.Directories.Exists (Parent)
                    then Resolved (Parent) & "/" & Ada.Directories.Simple_Name (Path)
                    else "");
         end;
      end if;
      declare
         S : constant String := Strings.Value (R);
      begin
         Free (R);
         return S;
      end;
   exception
      when others => return "";
   end Resolved;

   function Under (Path, Root : String) return Boolean is
     (Root'Length > 1
      and then (Path = Root
                or else (Path'Length > Root'Length
                         and then Path (Path'First .. Path'First + Root'Length - 1) = Root
                         and then Path (Path'First + Root'Length) = '/')));

   function In_Userspace (Path : String) return Boolean is
      Full : constant String := Resolved (Ada.Directories.Full_Name (Path));
      Home : constant String := Resolved (Ada.Environment_Variables.Value ("HOME", ""));
      Own  : constant String :=
        (if Ada.Environment_Variables.Exists ("AETERNA_HOME")
         then Resolved (Ada.Environment_Variables.Value ("AETERNA_HOME")) else "");
   begin
      return Full'Length > 0 and then (Under (Full, Home) or else Under (Full, Own));
   exception
      when others => return False;
   end In_Userspace;

   function Offline return Boolean is
      use Ada.Text_IO;
      F     : File_Type;
      Other : Boolean := False;
   begin
      --  /proc/net/dev lists this namespace's interfaces after two header
      --  lines; offline, the loopback is the only one.
      Open (F, In_File, "/proc/net/dev");
      for Header in 1 .. 2 loop
         if not End_Of_File (F) then
            Skip_Line (F);
         end if;
      end loop;
      while not End_Of_File (F) loop
         declare
            Line  : constant String := Get_Line (F);
            Colon : Natural := 0;
         begin
            for I in Line'Range loop
               if Line (I) = ':' then
                  Colon := I;
                  exit;
               end if;
            end loop;
            declare
               Name : constant String := (if Colon > 0 then Line (Line'First .. Colon - 1) else Line);
               First : Positive := Name'First;
            begin
               while First <= Name'Last and then Name (First) = ' ' loop
                  First := First + 1;
               end loop;
               if Name (First .. Name'Last) /= "lo" then
                  Other := True;
               end if;
            end;
         end;
      end loop;
      Close (F);
      return not Other;
   exception
      when others =>
         if Is_Open (F) then
            Close (F);
         end if;
         return False;
   end Offline;

end Safeguards;
