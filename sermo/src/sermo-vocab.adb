with Sermo.Unicode; use Sermo.Unicode;

package body Sermo.Vocab is

   Mark : constant Wide_Wide_Character := Wide_Wide_Character'Val (16#2581#);

   function In_Table (T : Range_Array; C : Wide_Wide_Character) return Boolean is
      P      : constant Code_Point := Code_Point (Wide_Wide_Character'Pos (C));
      Lo, Hi : Integer;
   begin
      Lo := T'First;
      Hi := T'Last;
      while Lo <= Hi loop
         declare
            Mid : constant Integer := (Lo + Hi) / 2;
         begin
            if P < T (Mid).First then
               Hi := Mid - 1;
            elsif P > T (Mid).Last then
               Lo := Mid + 1;
            else
               return True;
            end if;
         end;
      end loop;
      return False;
   end In_Table;

   function Is_Alphanumeric (C : Wide_Wide_Character) return Boolean is (In_Table (Alphanumeric, C));
   function Is_White_Space (C : Wide_Wide_Character) return Boolean is (In_Table (White_Space, C));

   ------------------------------------------------------------------ UTF-8

   function To_Wide (S : String) return Wide_Wide_String is
      Result : Wide_Wide_String (1 .. S'Length);
      N      : Natural := 0;
      I      : Positive := S'First;
      function B (K : Positive) return Natural is (Character'Pos (S (K)));
   begin
      while I <= S'Last loop
         declare
            Lead : constant Natural := B (I);
            Len  : Natural;
            V    : Natural;
            Min  : Natural;
            Ok   : Boolean := True;
         begin
            if Lead < 16#80# then
               Len := 1; V := Lead; Min := 0;
            elsif Lead in 16#C2# .. 16#DF# then
               Len := 2; V := Lead - 16#C0#; Min := 16#80#;
            elsif Lead in 16#E0# .. 16#EF# then
               Len := 3; V := Lead - 16#E0#; Min := 16#800#;
            elsif Lead in 16#F0# .. 16#F4# then
               Len := 4; V := Lead - 16#F0#; Min := 16#10000#;
            else
               Len := 1; V := 16#FFFD#; Min := 0; Ok := False;
            end if;
            if Ok and then Len > 1 then
               if I + Len - 1 > S'Last then
                  Ok := False;
               else
                  for K in 1 .. Len - 1 loop
                     if B (I + K) not in 16#80# .. 16#BF# then
                        Ok := False;
                        exit;
                     end if;
                     V := V * 64 + B (I + K) - 16#80#;
                  end loop;
               end if;
               if Ok and then (V < Min or else V in 16#D800# .. 16#DFFF# or else V > 16#10FFFF#) then
                  Ok := False;
               end if;
               if not Ok then
                  Len := 1;
                  V := 16#FFFD#;
               end if;
            end if;
            N := N + 1;
            Result (N) := Wide_Wide_Character'Val (V);
            I := I + Len;
         end;
      end loop;
      return Result (1 .. N);
   end To_Wide;

   function To_UTF8 (S : Wide_Wide_String) return String is
      Result : String (1 .. 4 * S'Length);
      N      : Natural := 0;
      procedure Put (V : Natural) is
      begin
         N := N + 1;
         Result (N) := Character'Val (V);
      end Put;
   begin
      for C of S loop
         declare
            V : constant Natural := Wide_Wide_Character'Pos (C);
         begin
            if V < 16#80# then
               Put (V);
            elsif V < 16#800# then
               Put (16#C0# + V / 64); Put (16#80# + V mod 64);
            elsif V < 16#10000# then
               Put (16#E0# + V / 4096); Put (16#80# + V / 64 mod 64); Put (16#80# + V mod 64);
            else
               Put (16#F0# + V / 262144); Put (16#80# + V / 4096 mod 64);
               Put (16#80# + V / 64 mod 64); Put (16#80# + V mod 64);
            end if;
         end;
      end loop;
      return Result (1 .. N);
   end To_UTF8;

   -------------------------------------------------------------- vocabulary

   procedure Add (V : in out Vocabulary; Token : Wide_Wide_String) is
      Id : constant Token_Id := Natural (V.Tokens.Length);
   begin
      V.Tokens.Append (Token);
      --  As a Rust HashMap built from (token, id) pairs: a repeated token's
      --  LAST id wins.
      V.Index.Include (Token, Id);
      V.Longest := Natural'Max (V.Longest, Token'Length);
   end Add;

   function Length (V : Vocabulary) return Natural is (Natural (V.Tokens.Length));

   function Find (V : Vocabulary; Token : Wide_Wide_String) return Integer is
      C : constant Token_Maps.Cursor := V.Index.Find (Token);
   begin
      return (if Token_Maps.Has_Element (C) then Token_Maps.Element (C) else -1);
   end Find;

   function Longest_Token (V : Vocabulary) return Natural is (V.Longest);

   function Token (V : Vocabulary; Id : Token_Id) return Wide_Wide_String is
     (if Id < Length (V) then V.Tokens (Id + 1) else "");

   function Pieces (Text : Wide_Wide_String) return Piece_Vectors.Vector is
      Out_P : Piece_Vectors.Vector;
      I     : Natural := Text'First;
   begin
      while I <= Text'Last loop
         if Is_White_Space (Text (I)) then
            I := I + 1;
         else
            declare
               Word_End : Natural := I;
               First    : Boolean := True;
               K        : Natural := I;
            begin
               while Word_End + 1 <= Text'Last and then not Is_White_Space (Text (Word_End + 1)) loop
                  Word_End := Word_End + 1;
               end loop;
               while K <= Word_End loop
                  declare
                     J : Natural := K + 1;
                  begin
                     if Is_Alphanumeric (Text (K)) then
                        while J <= Word_End
                          and then (Is_Alphanumeric (Text (J))
                                    or else (Text (J) = ''' and then J + 1 <= Word_End
                                             and then Is_Alphanumeric (Text (J + 1))))
                        loop
                           J := J + 1;
                        end loop;
                     end if;
                     if First then
                        Out_P.Append (Mark & Text (K .. J - 1));
                        First := False;
                     else
                        Out_P.Append (Text (K .. J - 1));
                     end if;
                     K := J;
                  end;
               end loop;
               I := Word_End + 1;
            end;
         end if;
      end loop;
      return Out_P;
   end Pieces;

   procedure Encode_Piece (V : Vocabulary; Piece : Wide_Wide_String; Out_I : in out Ids) is
      I : Natural := Piece'First;
   begin
      while I <= Piece'Last loop
         declare
            Found : Boolean := False;
         begin
            for E in reverse I .. Natural'Min (Piece'Last, I + V.Longest - 1) loop
               declare
                  C : constant Token_Maps.Cursor := V.Index.Find (Piece (I .. E));
               begin
                  if Token_Maps.Has_Element (C) then
                     Out_I.Append (Token_Maps.Element (C));
                     I := E + 1;
                     Found := True;
                     exit;
                  end if;
               end;
            end loop;
            if not Found then
               declare
                  M : constant Token_Maps.Cursor := V.Index.Find ([1 => Mark]);
               begin
                  if I = Piece'First and then Piece (I) = Mark and then Token_Maps.Has_Element (M) then
                     Out_I.Append (Token_Maps.Element (M));
                  else
                     Out_I.Append (UNK);
                  end if;
                  I := I + 1;
               end;
            end if;
         end;
      end loop;
   end Encode_Piece;

   function Encode (V : Vocabulary; Text : String) return Ids is
      Result : Ids;
   begin
      for P of Pieces (To_Wide (Text)) loop
         Encode_Piece (V, P, Result);
      end loop;
      return Result;
   end Encode;

   function Decode (V : Vocabulary; T : Ids) return String is
      Buf : Piece_Vectors.Vector;
      Len : Natural := 0;
   begin
      for Id of T loop
         if Id >= Specials then
            Buf.Append (Token (V, Id));
            Len := Len + Token (V, Id)'Length;
         end if;
      end loop;
      declare
         S : Wide_Wide_String (1 .. Len);
         N : Natural := 0;
         First : Positive := 1;
         Last  : Natural;
      begin
         for P of Buf loop
            for C of P loop
               N := N + 1;
               S (N) := (if C = Mark then ' ' else C);
            end loop;
         end loop;
         Last := N;
         while First <= Last and then Is_White_Space (S (First)) loop
            First := First + 1;
         end loop;
         while Last >= First and then Is_White_Space (S (Last)) loop
            Last := Last - 1;
         end loop;
         return To_UTF8 (S (First .. Last));
      end;
   end Decode;

end Sermo.Vocab;
