package body Weight_Format with SPARK_Mode is

   pragma Assertion_Policy (Ignore);

   function Single_Bits (H : Unsigned_16) return Unsigned_32 is
      Sign : constant Unsigned_32 := Shift_Left (Unsigned_32 (H and 16#8000#), 16);
      Exp  : constant Unsigned_32 := Unsigned_32 (Shift_Right (H, 10) and 16#1F#);
      Frac : constant Unsigned_32 := Unsigned_32 (H and 16#3FF#);
   begin
      if Exp = 0 and then Frac = 0 then
         return Sign;
      elsif Exp = 0 then
         declare
            E : Unsigned_32 := 127 - 15 + 1;
            F : Unsigned_32 := Frac;
         begin
            while (F and 16#400#) = 0 loop
               pragma Loop_Invariant (F in 1 .. 16#3FF# and then E in 104 .. 113);
               pragma Loop_Invariant (F >= Shift_Left (Unsigned_32'(1), Natural (113 - E)));
               pragma Loop_Variant (Decreases => E);
               F := Shift_Left (F, 1);
               E := E - 1;
            end loop;
            return Sign or Shift_Left (E, 23) or Shift_Left (F and 16#3FF#, 13);
         end;
      elsif Exp = 16#1F# then
         return Sign or (if Frac = 0 then 16#7F80_0000# else 16#7FC0_0000#);
      else
         return Sign or Shift_Left (Exp + 127 - 15, 23) or Shift_Left (Frac, 13);
      end if;
   end Single_Bits;

end Weight_Format;
