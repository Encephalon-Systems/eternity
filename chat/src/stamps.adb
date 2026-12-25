package body Stamps is

   function Iso_Date (T : Time) return String is
     (Day_Clock.Digits_Of (Year (T), 4) & "-" & Day_Clock.Digits_Of (Month (T), 2) & "-" & Day_Clock.Digits_Of (Day (T), 2));

   function Long_Date (T : Time) return String is
      D : constant String := Day_Clock.Digits_Of (Day (T), 2);
      M : constant String :=
        (case Month (T) is
           when 1 => "January", when 2 => "February", when 3 => "March", when 4 => "April",
           when 5 => "May", when 6 => "June", when 7 => "July", when 8 => "August",
           when 9 => "September", when 10 => "October", when 11 => "November", when 12 => "December");
   begin
      return (if D (1) = '0' then D (2 .. 2) else D) & " " & M & " " & Day_Clock.Digits_Of (Year (T), 4);
   end Long_Date;

   function Exact_Time (T : Time) return String is
     (Day_Clock.Clock_Text (Day_Clock.Whole_Seconds (Seconds (T))));

   function File_Stamp (T : Time) return String is
      C : constant String := Exact_Time (T);
   begin
      return Iso_Date (T) & "-" & C (1 .. 2) & C (4 .. 5) & C (7 .. 8);
   end File_Stamp;

   function Precise (T : Time) return String is
      S    : constant Day_Duration := Seconds (T);
      Part : constant Natural := Natural ((S - Day_Duration (Day_Clock.Whole_Seconds (S))) * 1000);
   begin
      return Iso_Date (T) & " " & Exact_Time (T) & "." & Day_Clock.Digits_Of (Natural'Min (999, Part), 3);
   end Precise;

end Stamps;
