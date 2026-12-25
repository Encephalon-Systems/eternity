package body Day_Clock with SPARK_Mode is

   pragma Assertion_Policy (Ignore);

   function Whole_Seconds (S : Day_Time) return Day_Second is
      N : constant Natural := Natural (S);   --  to the nearest
      R : constant Natural := (if Duration (N) > S then N - 1 else N);
   begin
      return Natural'Min (Day_Second'Last, R);
   end Whole_Seconds;

   function Digits_Of (N : Natural; Width : Positive) return String is
      R : String (1 .. Width) := [others => '0'];
      V : Natural := N;
   begin
      for I in reverse R'Range loop
         R (I) := Character'Val (48 + V mod 10);
         V := V / 10;
         pragma Loop_Invariant (for all C of R => Is_Digit (C));
         pragma Loop_Invariant (if I = Width then V = N / 10 and then R (Width) = Character'Val (48 + N mod 10));
         pragma Loop_Invariant
           (if Width = 2 and then I = 1
            then R (2) = Character'Val (48 + N mod 10) and then R (1) = Character'Val (48 + N / 10 mod 10));
      end loop;
      return R;
   end Digits_Of;

   function Clock_Text (S : Day_Second) return String is
      H    : constant String := Digits_Of (S / 3600, 2);
      M    : constant String := Digits_Of (S / 60 mod 60, 2);
      Sec  : constant String := Digits_Of (S mod 60, 2);
   begin
      return [H (1), H (2), ':', M (1), M (2), ':', Sec (1), Sec (2)];
   end Clock_Text;

end Day_Clock;
