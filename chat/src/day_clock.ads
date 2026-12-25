--  The time of day as text, always rounded down: a clock never says 24:00,
--  nor a minute that has not come. In SPARK: proved (tools/prove.sh).
package Day_Clock with SPARK_Mode, Pure is

   pragma Assertion_Policy (Pre => Check, Post => Ignore);

   subtype Day_Second is Natural range 0 .. 86_399;
   subtype Day_Time is Duration range 0.0 .. 86_400.0;   --  as Ada.Calendar's Day_Duration

   function Whole_Seconds (S : Day_Time) return Day_Second
   with Post => Duration (Whole_Seconds'Result) <= S
     and then (S < Duration (Whole_Seconds'Result) + 1.0 or else S = 86_400.0);

   function Is_Digit (C : Character) return Boolean is (C in '0' .. '9');
   function Value (Tens, Units : Character) return Natural is
     ((Character'Pos (Tens) - 48) * 10 + Character'Pos (Units) - 48)
   with Pre => Is_Digit (Tens) and then Is_Digit (Units);

   --  N's last Width digits, zeros before them.
   function Digits_Of (N : Natural; Width : Positive) return String
   with Pre  => Width <= 10,
        Post => Digits_Of'Result'First = 1 and then Digits_Of'Result'Last = Width
     and then (for all C of Digits_Of'Result => Is_Digit (C))
     and then (if Width = 2 then Value (Digits_Of'Result (1), Digits_Of'Result (2)) = N mod 100);

   --  "23:05:59"
   function Clock_Text (S : Day_Second) return String
   with Post => Clock_Text'Result'First = 1 and then Clock_Text'Result'Last = 8
     and then Clock_Text'Result (3) = ':' and then Clock_Text'Result (6) = ':'
     and then (for all I in 1 .. 8 => (if I not in 3 | 6 then Is_Digit (Clock_Text'Result (I))))
     and then Value (Clock_Text'Result (1), Clock_Text'Result (2)) = S / 3600
     and then Value (Clock_Text'Result (4), Clock_Text'Result (5)) = S / 60 mod 60
     and then Value (Clock_Text'Result (7), Clock_Text'Result (8)) = S mod 60;

end Day_Clock;
