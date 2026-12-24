with Ada.Strings.Wide_Wide_Unbounded; use Ada.Strings.Wide_Wide_Unbounded;

package body Intellectus.Reader is

   use Intellectus.Vocab;

   Mark : constant Wide_Wide_Character := Wide_Wide_Character'Val (16#2581#);

   --  As lexi_test::intellectus::pieces.
   function Pieces_Of (Text : Wide_Wide_String) return Piece_Vectors.Vector is
      Result : Piece_Vectors.Vector;
      Cur    : Unbounded_Wide_Wide_String;
      Space  : Boolean := True;

      procedure Flush is
      begin
         if Length (Cur) > 0 then
            Result.Append (To_Wide_Wide_String (Cur));
            Cur := Null_Unbounded_Wide_Wide_String;
         end if;
      end Flush;
   begin
      for C of Text loop
         if Is_White_Space (C) then
            Flush;
            Space := True;
         else
            declare
               Word      : constant Boolean := Is_Alphanumeric (C);
               Continues : constant Boolean :=
                 Word and then Length (Cur) > 0 and then Is_Alphanumeric (Element (Cur, Length (Cur)));
            begin
               if not Continues then
                  Flush;
                  if Space then
                     Append (Cur, Mark);
                  end if;
               end if;
               Append (Cur, C);
               Space := False;
               if not Word then
                  Flush;
               end if;
            end;
         end if;
      end loop;
      Flush;
      return Result;
   end Pieces_Of;

   function Encode (V : Vocabulary; Text : String) return Ids is
      Result  : Ids;
      Longest : constant Natural := Longest_Token (V);
   begin
      for P of Pieces_Of (To_Wide (Text)) loop
         if Find (V, P) >= 0 then
            Result.Append (Find (V, P));
         else
            declare
               I : Positive := P'First;
            begin
               while I <= P'Last loop
                  declare
                     Found : Integer := -1;
                     Upto  : Natural := 0;
                  begin
                     for J in reverse I .. Natural'Min (I + Longest - 1, P'Last) loop
                        Found := Find (V, P (I .. J));
                        if Found >= 0 then
                           Upto := J;
                           exit;
                        end if;
                     end loop;
                     if Found >= 0 then
                        Result.Append (Found);
                        I := Upto + 1;
                     else
                        Result.Append (UNK);
                        I := I + 1;
                     end if;
                  end;
               end loop;
            end;
         end if;
      end loop;
      return Result;
   end Encode;

   function Decode (V : Vocabulary; T : Ids) return String is
      S     : Unbounded_Wide_Wide_String;
      First : Positive := 1;
   begin
      for Id of T loop
         if Id >= Specials then
            for C of Token (V, Id) loop
               Append (S, (if C = Mark then ' ' else C));
            end loop;
         end if;
      end loop;
      while First <= Length (S) and then Is_White_Space (Element (S, First)) loop
         First := First + 1;
      end loop;
      return To_UTF8 (Slice (S, First, Length (S)));
   end Decode;

   function Prompt (V : Vocabulary; Context, Input : String) return Ids is
      Result : Ids;
   begin
      if Context'Length > 0 then
         Result.Append (CTX);
         Result.Append_Vector (Encode (V, Context));
      end if;
      Result.Append (INP);
      Result.Append_Vector (Encode (V, Input));
      Result.Append (READ);
      return Result;
   end Prompt;

   function Reading (M : Intellectus.Network.Model; Context, Input : String) return String is
      V : constant Vocabulary := Intellectus.Network.Vocabulary (M);
      P : constant Ids := Prompt (V, Context, Input);
      N : constant Natural := Intellectus.Network.Shape (M).Context;
   begin
      if Natural (P.Length) >= N then
         return "";
      end if;
      return Decode (V, Intellectus.Network.Greedy (M, P, STOP, N));
   end Reading;

end Intellectus.Reader;
