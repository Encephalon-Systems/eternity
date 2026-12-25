--  Dates and times as Aeterna writes them, local time. Always rounded down,
--  and each made from one reading of the clock, so no time is "24:00" and
--  none has the date of the day before or after.
with Ada.Calendar; use Ada.Calendar;
with Day_Clock;

package Stamps is

   --  Seconds since midnight, 0 .. 86_399.
   function Whole_Seconds (S : Day_Duration) return Natural is (Day_Clock.Whole_Seconds (S));

   function Iso_Date (T : Time) return String;     --  "2026-12-25"
   function Long_Date (T : Time) return String;    --  "25 December 2026"
   function Exact_Time (T : Time) return String;   --  "23:05:09"
   function File_Stamp (T : Time) return String;   --  "2026-12-25-230509"
   --  "2026-12-25 23:05:09.123": later is greater, also within a second.
   function Precise (T : Time) return String;

end Stamps;
