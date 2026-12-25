--  What the machine is doing, for the chat's hardware panel: load on each
--  CPU core, memory, the GPU when it reports itself (AMD's
--  gpu_busy_percent and VRAM counters), the disks, temperatures from hwmon,
--  and this process's own share. Linux only: read from /proc and /sys. Anything the
--  machine does not expose is reported as absent, never guessed.
package Hardware is

   Max_Cores : constant := 256;
   type Load_Array is array (1 .. Max_Cores) of Float;   --  0.0 .. 1.0

   type Snapshot is record
      Cores      : Natural := 0;
      Core_Load  : Load_Array := [others => 0.0];
      CPU_Load   : Float := 0.0;
      CPU_Temp   : Integer := -1;        --  degrees C; -1 when unknown
      Mem_Used   : Long_Float := 0.0;    --  bytes
      Mem_Total  : Long_Float := 0.0;
      GPU_Busy   : Integer := -1;        --  percent; -1 when no GPU reports it
      GPU_Temp   : Integer := -1;
      VRAM_Used  : Long_Float := -1.0;   --  bytes; -1 when unknown
      VRAM_Total : Long_Float := -1.0;
      Self_CPU   : Float := 0.0;         --  this process, share of the whole machine
      Self_RSS   : Long_Float := 0.0;    --  bytes
      Self_Threads : Natural := 0;       --  0 when unknown
      Disk_Used  : Long_Float := -1.0;   --  bytes, of the file system Watch_Disk names
      Disk_Total : Long_Float := -1.0;
      Disk_Busy  : Float := -1.0;        --  the busiest disk's share of the time at work; -1 when none reports it
      Disk_Temp  : Integer := -1;
      Load_Avg   : String (1 .. 14) := [others => ' '];   --  "0.85 1.35 2.12"
   end record;

   --  The latest reading. Rates (CPU load) are measured between readings, so
   --  the first call reports zero load; a call less than a second after the
   --  last returns the last reading unchanged.
   function Current return Snapshot;

   --  Report the space on the file system Path is on (at first, "/").
   procedure Watch_Disk (Path : String);

end Hardware;
