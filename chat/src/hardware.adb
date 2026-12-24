with Ada.Calendar;            use Ada.Calendar;
with Ada.Directories;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;   use Ada.Strings.Unbounded;
with Ada.Text_IO;

package body Hardware is

   type Tick_Array is array (0 .. Max_Cores) of Long_Long_Integer;   --  0 is the total

   Last       : Snapshot;
   Last_At    : Time := Time_Of (1970, 1, 1);
   Busy_Prev  : Tick_Array := [others => 0];
   All_Prev   : Tick_Array := [others => 0];
   Self_Prev  : Long_Long_Integer := 0;
   Sampled    : Boolean := False;

   --  Kernel clock ticks per second (USER_HZ), 100 on every Linux build
   --  that matters here.
   Ticks_Per_Second : constant := 100.0;

   --  The first line of a file, or "" when it cannot be read.
   function First_Line (Path : String) return String is
      F : Ada.Text_IO.File_Type;
   begin
      Ada.Text_IO.Open (F, Ada.Text_IO.In_File, Path);
      declare
         L : constant String := (if Ada.Text_IO.End_Of_File (F) then "" else Ada.Text_IO.Get_Line (F));
      begin
         Ada.Text_IO.Close (F);
         return L;
      end;
   exception
      when others =>
         if Ada.Text_IO.Is_Open (F) then
            Ada.Text_IO.Close (F);
         end if;
         return "";
   end First_Line;

   --  The whole-number fields of S, in order (non-digits separate them).
   type Number_Array is array (Positive range <>) of Long_Long_Integer;
   function Numbers (S : String; Max : Positive := 32) return Number_Array is
      Result : Number_Array (1 .. Max) := [others => 0];
      N      : Natural := 0;
      I      : Natural := S'First;
   begin
      while I <= S'Last and then N < Max loop
         if S (I) in '0' .. '9' then
            N := N + 1;
            while I <= S'Last and then S (I) in '0' .. '9' loop
               Result (N) := Result (N) * 10 + Long_Long_Integer (Character'Pos (S (I)) - 48);
               I := I + 1;
            end loop;
         else
            I := I + 1;
         end if;
      end loop;
      return Result (1 .. N);
   end Numbers;

   function Read_Number (Path : String) return Long_Long_Integer is
      N : constant Number_Array := Numbers (First_Line (Path), 1);
   begin
      return (if N'Length = 0 then -1 else N (N'First));
   end Read_Number;

   --  "cpuN ..." lines of /proc/stat: busy and total ticks for the whole
   --  machine (index 0) and each core.
   procedure Read_CPU (Busy, Total : out Tick_Array; Cores : out Natural) is
      F : Ada.Text_IO.File_Type;
   begin
      Busy := [others => 0];
      Total := [others => 0];
      Cores := 0;
      Ada.Text_IO.Open (F, Ada.Text_IO.In_File, "/proc/stat");
      while not Ada.Text_IO.End_Of_File (F) loop
         declare
            L : constant String := Ada.Text_IO.Get_Line (F);
         begin
            exit when L'Length < 3 or else L (L'First .. L'First + 2) /= "cpu";
            declare
               Space : constant Natural := Ada.Strings.Fixed.Index (L, " ");
               Name  : constant String := L (L'First + 3 .. Space - 1);
               Index : constant Natural := (if Name'Length = 0 then 0 else Natural'Value (Name) + 1);
               --  user nice system idle iowait irq softirq steal
               V     : constant Number_Array := Numbers (L (Space .. L'Last), 8);
               Sum   : Long_Long_Integer := 0;
            begin
               if Index <= Max_Cores and then V'Length >= 5 then
                  for X of V loop
                     Sum := Sum + X;
                  end loop;
                  Total (Index) := Sum;
                  Busy (Index) := Sum - V (4) - V (5);   --  less idle and iowait
                  Cores := Natural'Max (Cores, Index);
               end if;
            end;
         end;
      end loop;
      Ada.Text_IO.Close (F);
   exception
      when others =>
         if Ada.Text_IO.Is_Open (F) then
            Ada.Text_IO.Close (F);
         end if;
   end Read_CPU;

   --  "MemTotal:" and the like from /proc/meminfo or /proc/self/status, in bytes.
   function Field_KB (Path, Key : String) return Long_Float is
      F : Ada.Text_IO.File_Type;
   begin
      Ada.Text_IO.Open (F, Ada.Text_IO.In_File, Path);
      while not Ada.Text_IO.End_Of_File (F) loop
         declare
            L : constant String := Ada.Text_IO.Get_Line (F);
         begin
            if L'Length > Key'Length and then L (L'First .. L'First + Key'Length - 1) = Key then
               Ada.Text_IO.Close (F);
               declare
                  N : constant Number_Array := Numbers (L, 1);
               begin
                  return (if N'Length = 0 then 0.0 else Long_Float (N (1)) * 1024.0);
               end;
            end if;
         end;
      end loop;
      Ada.Text_IO.Close (F);
      return 0.0;
   exception
      when others =>
         if Ada.Text_IO.Is_Open (F) then
            Ada.Text_IO.Close (F);
         end if;
         return 0.0;
   end Field_KB;

   --  This process's user + system ticks (/proc/self/stat fields 14 and 15,
   --  counted after the command name, which may hold spaces).
   function Self_Ticks return Long_Long_Integer is
      L     : constant String := First_Line ("/proc/self/stat");
      Paren : constant Natural := Ada.Strings.Fixed.Index (L, ")", Ada.Strings.Backward);
   begin
      if Paren = 0 then
         return 0;
      end if;
      declare
         --  Fields from 3 (state) on; the state letter is not a number, so
         --  field N is number N - 3 here.
         V : constant Number_Array := Numbers (L (Paren + 1 .. L'Last), 14);
      begin
         return (if V'Length >= 12 then V (11) + V (12) else 0);
      end;
   end Self_Ticks;

   --  The first hwmon sensor whose name is one of Names, temp1, in degrees C.
   function Temperature (Names : String) return Integer is
      use Ada.Directories;
      Search : Search_Type;
      Item   : Directory_Entry_Type;
      Found  : Integer := -1;
   begin
      if not Exists ("/sys/class/hwmon") then
         return -1;
      end if;
      Start_Search (Search, "/sys/class/hwmon", "hwmon*");
      while Found < 0 and then More_Entries (Search) loop
         Get_Next_Entry (Search, Item);
         declare
            Dir  : constant String := Full_Name (Item);
            Name : constant String := First_Line (Dir & "/name");
         begin
            if Name'Length > 0 and then Ada.Strings.Fixed.Index (Names, " " & Name & " ") > 0 then
               declare
                  Milli : constant Long_Long_Integer := Read_Number (Dir & "/temp1_input");
               begin
                  if Milli >= 0 then
                     Found := Integer (Milli / 1000);
                  end if;
               end;
            end if;
         end;
      end loop;
      End_Search (Search);
      return Found;
   exception
      when others =>
         return Found;
   end Temperature;

   --  The first DRM card that reports gpu_busy_percent (AMD), as a path to
   --  its device directory, or "".
   GPU_Dir   : Unbounded_String;
   GPU_Found : Boolean := False;
   function GPU_Device return String is
      use Ada.Directories;
   begin
      if not GPU_Found then
         GPU_Found := True;
         for N in 0 .. 7 loop
            declare
               Dir : constant String := "/sys/class/drm/card" & Ada.Strings.Fixed.Trim (N'Image, Ada.Strings.Left)
                 & "/device";
            begin
               if Exists (Dir & "/gpu_busy_percent") then
                  GPU_Dir := To_Unbounded_String (Dir);
                  exit;
               end if;
            end;
         end loop;
      end if;
      return To_String (GPU_Dir);
   exception
      when others =>
         return "";
   end GPU_Device;

   function Current return Snapshot is
      Now : constant Time := Clock;
   begin
      if Sampled and then Now - Last_At < 1.0 then
         return Last;
      end if;
      declare
         Busy, Total : Tick_Array;
         Cores       : Natural;
         Self        : constant Long_Long_Integer := Self_Ticks;
         Elapsed     : constant Duration := Now - Last_At;
         S           : Snapshot;
         function Share (I : Natural) return Float is
            DT : constant Long_Long_Integer := Total (I) - All_Prev (I);
            DB : constant Long_Long_Integer := Busy (I) - Busy_Prev (I);
         begin
            return (if not Sampled or else DT <= 0 then 0.0
                    else Float'Min (1.0, Float'Max (0.0, Float (DB) / Float (DT))));
         end Share;
      begin
         Read_CPU (Busy, Total, Cores);
         S.Cores := Cores;
         S.CPU_Load := Share (0);
         for I in 1 .. Cores loop
            S.Core_Load (I) := Share (I);
         end loop;
         S.Mem_Total := Field_KB ("/proc/meminfo", "MemTotal:");
         S.Mem_Used := S.Mem_Total - Field_KB ("/proc/meminfo", "MemAvailable:");
         S.Self_RSS := Field_KB ("/proc/self/status", "VmRSS:");
         if Sampled and then Elapsed > 0.0 and then Cores > 0 then
            S.Self_CPU := Float'Min (1.0, Float (Self - Self_Prev) / Ticks_Per_Second
                                     / Float (Elapsed) / Float (Cores));
         end if;
         S.CPU_Temp := Temperature (" k10temp coretemp zenpower cpu_thermal ");
         S.GPU_Temp := Temperature (" amdgpu nouveau radeon i915 xe ");
         declare
            Dir : constant String := GPU_Device;
         begin
            if Dir'Length > 0 then
               S.GPU_Busy := Integer (Read_Number (Dir & "/gpu_busy_percent"));
               declare
                  U : constant Long_Long_Integer := Read_Number (Dir & "/mem_info_vram_used");
                  T : constant Long_Long_Integer := Read_Number (Dir & "/mem_info_vram_total");
               begin
                  if U >= 0 and then T > 0 then
                     S.VRAM_Used := Long_Float (U);
                     S.VRAM_Total := Long_Float (T);
                  end if;
               end;
            end if;
         end;
         declare
            L : constant String := First_Line ("/proc/loadavg");
            N : Natural := 0;   --  the first three fields
            E : Natural := L'First - 1;
         begin
            for I in L'Range loop
               if L (I) = ' ' then
                  N := N + 1;
                  if N = 3 then
                     E := I - 1;
                     exit;
                  end if;
               end if;
            end loop;
            if E >= L'First then
               Ada.Strings.Fixed.Move (L (L'First .. E), S.Load_Avg, Drop => Ada.Strings.Right);
            end if;
         end;
         Busy_Prev := Busy;
         All_Prev := Total;
         Self_Prev := Self;
         Last := S;
         Last_At := Now;
         Sampled := True;
         return S;
      end;
   end Current;

end Hardware;
