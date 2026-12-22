with Ada.Characters.Handling; use Ada.Characters.Handling;
with Ada.Strings.Fixed;       use Ada.Strings.Fixed;

package body Aeterna is

   function Has (S, Part : String) return Boolean is (Index (S, Part) > 0);

   --  Lower case, punctuation as spaces, single-spaced, padded with spaces
   --  so a phrase can be found as whole words.
   function Normal (S : String) return String is
      R    : String (1 .. S'Length + 2) := [others => ' '];
      N    : Natural := 1;
   begin
      for C of S loop
         declare
            L : constant Character := To_Lower (C);
         begin
            if Is_Alphanumeric (L) or else L = ''' or else Character'Pos (L) >= 128 then
               N := N + 1;
               R (N) := L;
            elsif R (N) /= ' ' then
               N := N + 1;
               R (N) := ' ';
            end if;
         end;
      end loop;
      if R (N) /= ' ' then
         N := N + 1;
      end if;
      return R (1 .. N);
   end Normal;

   function Identity_Reply (Input : String) return String is
      S : constant String := Normal (Input);
   begin
      if Has (S, " your name ") or else Has (S, " who are you ") or else Has (S, " who're you ")
        or else Has (S, " what are you called ")
        or else (Has (S, " what ") and then
                   (Has (S, " i call you ") or else Has (S, " we call you ")))
      then
         --  The user introducing themself as they ask: greet them back,
         --  without repeating a name we might have read wrongly.
         if Has (S, " i'm ") or else Has (S, " i am ") or else Has (S, " my name is ")
           or else Has (S, " call me ")
         then
            return "I'm " & Name & ". Nice to meet you.";
         end if;
         return "I'm " & Name & ".";
      end if;
      return "";
   end Identity_Reply;

   function Names_Itself (Reply : String) return Boolean is
      S : constant String := Normal (Reply);

      --  "I'm X" / "I am X" with X capitalised and not Aeterna.
      function Self_Named (Lead : String) return Boolean is
         From : Positive := Reply'First;
         At_L : Natural;
      begin
         loop
            At_L := Index (Reply (From .. Reply'Last), Lead);
            exit when At_L = 0;
            declare
               W : constant Positive := At_L + Lead'Length;
            begin
               if W <= Reply'Last and then Is_Upper (Reply (W))
                 and then not (W + Name'Length - 1 <= Reply'Last
                               and then Reply (W .. W + Name'Length - 1) = Name)
               then
                  return True;
               end if;
            end;
            From := At_L + 1;
         end loop;
         return False;
      end Self_Named;
   begin
      if (Has (S, " my name is ") or else Has (S, " my name's ") or else Has (S, " call me "))
        and then not Has (S, " " & To_Lower (Name) & " ")
      then
         return True;
      end if;
      return Self_Named ("I'm ") or else Self_Named ("I am ");
   end Names_Itself;

end Aeterna;
