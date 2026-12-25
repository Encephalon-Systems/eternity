package body Save_Text with SPARK_Mode is

   pragma Assertion_Policy (Ignore);

   --  Place only grows.
   procedure Place_Grows (S : String; K, L : Natural)
   with Ghost,
        Pre  => S'First = 1 and then S'Last in 0 .. Max_Length and then K <= L and then L <= S'Last,
        Post => Place (S, L) >= Place (S, K) + (L - K)
   is
   begin
      for I in K + 1 .. L loop
         pragma Loop_Invariant (Place (S, I) >= Place (S, K) + (I - K));
      end loop;
   end Place_Grows;

   function Escaped_Length (S : String) return Natural
   with Pre  => S'First = 1 and then S'Last in 0 .. Max_Length,
        Post => Escaped_Length'Result = Place (S, S'Last)
   is
      N : Natural := 0;
   begin
      for K in S'Range loop
         N := N + (if Is_Special (S (K)) then 2 else 1);
         pragma Loop_Invariant (N = Place (S, K));
      end loop;
      return N;
   end Escaped_Length;

   function Escape (S : String) return String is
      R : String (1 .. Escaped_Length (S)) := [others => ' '];
      N : Natural := 0;   --  characters of R written
   begin
      for K in S'Range loop
         pragma Loop_Invariant (N = Place (S, K - 1));
         pragma Loop_Invariant (for all C of R => C not in ASCII.HT | ASCII.LF | ASCII.CR);
         pragma Loop_Invariant
           (for all J in 1 .. K - 1 =>
              Place (S, J - 1) + (if Is_Special (S (J)) then 2 else 1) <= N
              and then (if Is_Special (S (J))
                        then R (Place (S, J - 1) + 1) = '\' and then R (Place (S, J - 1) + 2) = Letter (S (J))
                        else R (Place (S, J - 1) + 1) = S (J)));
         Place_Grows (S, K, S'Last);
         if Is_Special (S (K)) then
            R (N + 1) := '\';
            R (N + 2) := Letter (S (K));
            N := N + 2;
         else
            R (N + 1) := S (K);
            N := N + 1;
         end if;
      end loop;
      return R;
   end Escape;

   function Unescape (T : String) return String is
      R : String (1 .. T'Last) := [others => ' '];
      N : Natural := 0;    --  characters read
      I : Positive := 1;   --  where the next one starts
   begin
      while I <= T'Last loop
         pragma Loop_Invariant (N < I and then I = After (T, N));
         pragma Loop_Invariant
           (for all M in 1 .. N => After (T, M - 1) <= T'Last and then R (M) = Char_At (T, After (T, M - 1)));
         pragma Loop_Variant (Increases => I);
         R (N + 1) := Char_At (T, I);
         N := N + 1;
         I := I + Size_At (T, I);
      end loop;
      return R (1 .. N);
   end Unescape;

   procedure Round_Trip (S : String) is
      T : constant String := Escape (S);
      R : constant String := Unescape (T);
   begin
      for K in S'Range loop
         pragma Loop_Invariant (for all J in 0 .. K - 1 => After (T, J) = Place (S, J) + 1);
         Place_Grows (S, K, S'Last);
         pragma Assert (After (T, K - 1) = Place (S, K - 1) + 1);
         pragma Assert (Size_At (T, After (T, K - 1)) = (if Is_Special (S (K)) then 2 else 1));
         pragma Assert (Char_At (T, After (T, K - 1)) = S (K));
         pragma Assert (After (T, K) = Place (S, K) + 1);
      end loop;
      if R'Last < S'Last then
         Place_Grows (S, R'Last, S'Last);
         pragma Assert (After (T, R'Last) = Place (S, R'Last) + 1);
      end if;
      pragma Assert (R'Last = S'Last);
      for K in S'Range loop
         pragma Loop_Invariant (for all J in 1 .. K - 1 => R (J) = S (J));
         Place_Grows (S, K, S'Last);
         pragma Assert (After (T, K - 1) = Place (S, K - 1) + 1);
         pragma Assert (R (K) = Char_At (T, After (T, K - 1)));
      end loop;
   end Round_Trip;

   function Clean_Name (S : String) return String is
      R : String (1 .. S'Last) := [others => '-'];
      N : Natural := 0;
   begin
      for I in S'Range loop
         if In_Name (S (I)) or else S (I) = ' ' then
            N := N + 1;
            R (N) := (if S (I) = ' ' then '-' else S (I));
         end if;
         pragma Loop_Invariant (N <= I);
         pragma Loop_Invariant (for all C of R => In_Name (C));
      end loop;
      return R (1 .. N);
   end Clean_Name;

end Save_Text;
