package body Terminal_Text with SPARK_Mode is

   pragma Assertion_Policy (Ignore);

   function Clean (S : String) return String is
      Malformed : constant String (1 .. 3) := [Character'Val (16#EF#), Character'Val (16#BF#), Character'Val (16#BD#)];
      R    : String (1 .. 4 * S'Length) := [others => ' '];
      N    : Natural := 0;           --  bytes of R written
      Done : Natural := 0;           --  bytes of S read
      From : Positive := 1;

      --  One character or a few, already fit to keep.
      procedure Put (T : String)
      with Pre  => T'Length in 1 .. 4 and then N <= R'Last - T'Length and then T'Last < Integer'Last
                     and then Is_Clean (T) and then Byte (T (T'Last)) /= 16#C2#
                     and then T (T'First) not in Continuation
                     and then Is_Clean (R (1 .. N)) and then (if N > 0 then Byte (R (N)) /= 16#C2#),
           Post => N = N'Old + T'Length
                     and then Is_Clean (R (1 .. N)) and then Byte (R (N)) /= 16#C2#
      is
      begin
         R (N + 1 .. N + T'Length) := T;
         N := N + T'Length;
      end Put;
   begin
      while Done < S'Length loop
         pragma Loop_Invariant (N <= 4 * Done and then Is_Clean (R (1 .. N)));
         pragma Loop_Invariant (if N > 0 then Byte (R (N)) /= 16#C2#);
         pragma Loop_Variant (Increases => Done);
         declare
            I : constant Positive := S'First + Done;
            L : constant Natural := Well_Formed (S, I);
            C : constant Code_Point := Code_At (S, I);
         begin
            if L = 0 then
               Put (Malformed);
            elsif C = 13 then
               Put ([ASCII.LF]);
               if I < S'Last and then S (I + 1) = ASCII.LF then
                  Done := Done + 1;
               end if;
            elsif C = 10 or else C in 16#2028# .. 16#2029# then
               Put ([ASCII.LF]);
            elsif C = 9 then
               Put ("    ");
            elsif C >= 32 and then C not in 127 .. 159 then
               Put (S (I .. I + L - 1));
            end if;
            Done := Done + Integer'Max (1, L);
         end;
      end loop;
      while N >= From and then R (N) = ASCII.LF loop
         pragma Loop_Invariant (N <= R'Last and then Is_Clean (R (1 .. N)));
         pragma Loop_Variant (Decreases => N);
         N := N - 1;
      end loop;
      while From <= N and then R (From) = ASCII.LF loop
         pragma Loop_Invariant (From <= N);
         pragma Loop_Variant (Increases => From);
         From := From + 1;
      end loop;
      return R (From .. N);
   end Clean;

   function Arrows (S : String; I : Positive) return Positive is
      N : Positive := 1;
   begin
      while S'Last - I + 1 >= 3 * (N + 1) and then Arrow (S, I + 3 * N) = Arrow (S, I) loop
         N := N + 1;
         pragma Loop_Invariant (N <= (S'Last - I + 1) / 3);
         pragma Loop_Invariant (for all K in 0 .. N - 1 => Arrow (S, I + 3 * K) = Arrow (S, I));
         pragma Loop_Variant (Increases => N);
      end loop;
      return N;
   end Arrows;

end Terminal_Text;
