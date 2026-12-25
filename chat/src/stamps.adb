package body Stamps is

   function Whole_Seconds (S : Day_Duration) return Natural is
      N : constant Natural := Natural (S);   --  to the nearest
   begin
      return Natural'Min (86_399, (if Day_Duration (N) > S then N - 1 else N));
   end Whole_Seconds;

   function Digits_Of (N : Natural; Width : Positive) return String is
      R : String (1 .. Width);
      V : Natural := N;
   begin
      for C of reverse R loop
         C := Character'Val (Character'Pos ('0') + V mod 10);
         V := V / 10;
      end loop;
      return R;
   end Digits_Of;

   function Iso_Date (T : Time) return String is
     (Digits_Of (Year (T), 4) & "-" & Digits_Of (Month (T), 2) & "-" & Digits_Of (Day (T), 2));

   function Long_Date (T : Time) return String is
      D : constant String := Digits_Of (Day (T), 2);
      M : constant String :=
        (case Month (T) is
           when 1 => "January", when 2 => "February", when 3 => "March", when 4 => "April",
           when 5 => "May", when 6 => "June", when 7 => "July", when 8 => "August",
           when 9 => "September", when 10 => "October", when 11 => "November", when 12 => "December");
   begin
      return (if D (1) = '0' then D (2 .. 2) else D) & " " & M & " " & Digits_Of (Year (T), 4);
   end Long_Date;

   function Exact_Time (T : Time) return String is
      S : constant Natural := Whole_Seconds (Seconds (T));
   begin
      return Digits_Of (S / 3600, 2) & ":" & Digits_Of (S / 60 mod 60, 2) & ":" & Digits_Of (S mod 60, 2);
   end Exact_Time;

   function File_Stamp (T : Time) return String is
      C : constant String := Exact_Time (T);
   begin
      return Iso_Date (T) & "-" & C (1 .. 2) & C (4 .. 5) & C (7 .. 8);
   end File_Stamp;

   function Precise (T : Time) return String is
      S    : constant Day_Duration := Seconds (T);
      Part : constant Natural := Natural ((S - Day_Duration (Whole_Seconds (S))) * 1000);
   begin
      return Iso_Date (T) & " " & Exact_Time (T) & "." & Digits_Of (Natural'Min (999, Part), 3);
   end Precise;

end Stamps;
