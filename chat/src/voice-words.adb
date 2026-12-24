with Ada.Characters.Handling; use Ada.Characters.Handling;
with Ada.Containers.Indefinite_Hashed_Maps;
with Ada.Directories;
with Ada.Strings.Hash;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;

package body Voice.Words is

   type Text is access constant String;

   package Dictionaries is new Ada.Containers.Indefinite_Hashed_Maps
     (Key_Type => String, Element_Type => String, Hash => Ada.Strings.Hash, Equivalent_Keys => "=");

   Dict      : Dictionaries.Map;
   Is_Loaded : Boolean := False;

   --  One dictionary file into Dict; a word already there is kept.
   procedure Read_File (Path : String) is
      use Ada.Text_IO;
      F : File_Type;
   begin
      Open (F, In_File, Path);
      while not End_Of_File (F) loop
         declare
            Line  : constant String := Get_Line (F);
            Space : Natural := 0;
            Hash  : Natural := Line'Last + 1;
         begin
            for I in Line'Range loop
               if Line (I) = ' ' and then Space = 0 then
                  Space := I;
               elsif Line (I) = '#' then
                  Hash := I;
                  exit;
               end if;
            end loop;
            --  "word(2)" is a variant: the first pronunciation is kept.
            if Space > Line'First
              and then (for all C of Line (Line'First .. Space - 1) => C /= '(')
            then
               declare
                  Word : constant String := Line (Line'First .. Space - 1);
                  Last : Natural := Hash - 1;
               begin
                  while Last > Space and then Line (Last) = ' ' loop
                     Last := Last - 1;
                  end loop;
                  if not Dict.Contains (Word) then
                     Dict.Insert (Word, Line (Space + 1 .. Last));
                  end if;
               end;
            end if;
         end;
      end loop;
      Close (F);
   exception
      when others =>
         if Is_Open (F) then
            Close (F);
         end if;
         raise;
   end Read_File;

   --  Her own words (aeterna.dict, beside the dictionary) first, so that
   --  they win: her name, Intellectus, Encephalon.
   procedure Load (Path : String; Ok : out Boolean) is
      Own : constant String := Ada.Directories.Containing_Directory (Path) & "/aeterna.dict";
   begin
      Ok := Is_Loaded;
      if Is_Loaded then
         return;
      end if;
      if Ada.Directories.Exists (Own) then
         Read_File (Own);
      end if;
      Read_File (Path);
      Is_Loaded := True;
      Ok := True;
   exception
      when others =>
         Ok := False;
   end Load;

   function Loaded return Boolean is (Is_Loaded);

   --  Words that take no pitch accent of their own.
   type Word_List is array (Positive range <>) of access constant String;
   W_The  : aliased constant String := "the";
   W_A    : aliased constant String := "a";
   W_An   : aliased constant String := "an";
   W_Is   : aliased constant String := "is";
   W_Are  : aliased constant String := "are";
   W_Was  : aliased constant String := "was";
   W_Were : aliased constant String := "were";
   W_To   : aliased constant String := "to";
   W_Of   : aliased constant String := "of";
   W_And  : aliased constant String := "and";
   W_Or   : aliased constant String := "or";
   W_In   : aliased constant String := "in";
   W_On   : aliased constant String := "on";
   W_At   : aliased constant String := "at";
   W_It   : aliased constant String := "it";
   W_Its  : aliased constant String := "its";
   W_I    : aliased constant String := "i";
   W_You  : aliased constant String := "you";
   W_Your : aliased constant String := "your";
   W_My   : aliased constant String := "my";
   W_Me   : aliased constant String := "me";
   W_That : aliased constant String := "that";
   W_For  : aliased constant String := "for";
   W_With : aliased constant String := "with";
   W_As   : aliased constant String := "as";
   W_By   : aliased constant String := "by";
   W_Be   : aliased constant String := "be";
   W_Has  : aliased constant String := "has";
   W_Have : aliased constant String := "have";
   W_Do   : aliased constant String := "do";
   W_Does : aliased constant String := "does";
   W_Can  : aliased constant String := "can";
   W_Will : aliased constant String := "will";
   W_From : aliased constant String := "from";
   W_But  : aliased constant String := "but";
   W_So   : aliased constant String := "so";
   W_If   : aliased constant String := "if";
   W_Im   : aliased constant String := "i'm";
   W_Its2 : aliased constant String := "it's";
   W_Him  : aliased constant String := "him";
   W_Her  : aliased constant String := "her";
   W_Them : aliased constant String := "them";
   W_They : aliased constant String := "they";
   W_We   : aliased constant String := "we";
   W_He   : aliased constant String := "he";
   W_She  : aliased constant String := "she";

   Function_Words : constant Word_List :=
     [W_The'Access, W_A'Access, W_An'Access, W_Is'Access, W_Are'Access, W_Was'Access, W_Were'Access,
      W_To'Access, W_Of'Access, W_And'Access, W_Or'Access, W_In'Access, W_On'Access, W_At'Access,
      W_It'Access, W_Its'Access, W_I'Access, W_You'Access, W_Your'Access, W_My'Access, W_Me'Access,
      W_That'Access, W_For'Access, W_With'Access, W_As'Access, W_By'Access, W_Be'Access, W_Has'Access,
      W_Have'Access, W_Do'Access, W_Does'Access, W_Can'Access, W_Will'Access, W_From'Access,
      W_But'Access, W_So'Access, W_If'Access, W_Im'Access, W_Its2'Access, W_Him'Access, W_Her'Access,
      W_Them'Access, W_They'Access, W_We'Access, W_He'Access, W_She'Access];

   function Is_Function_Word (W : String) return Boolean is
     (for some F of Function_Words => F.all = W);

   --  "Z AO1 R" as units.
   function Units_Of (Phones : String; Content : Boolean) return Unit_Vectors.Vector is
      Result : Unit_Vectors.Vector;
      Start  : Positive := Phones'First;
   begin
      for I in Phones'First .. Phones'Last + 1 loop
         if I > Phones'Last or else Phones (I) = ' ' then
            if I > Start then
               declare
                  Tok : constant String := Phones (Start .. I - 1);
                  Ph  : Phoneme;
                  Ok  : Boolean;
                  St  : Natural := 0;
               begin
                  Parse (Tok, Ph, Ok);
                  if Ok then
                     if Tok (Tok'Last) in '0' .. '2' then
                        St := Character'Pos (Tok (Tok'Last)) - Character'Pos ('0');
                     end if;
                     Result.Append (Unit'(Ph => Ph, Stress => St, Accent => Content and then St = 1, Pause => 0.0));
                  end if;
               end;
            end if;
            Start := I + 1;
         end if;
      end loop;
      return Result;
   end Units_Of;

   ------------------------------------------------------------ spelling

   function Spell_Out (Word : String) return Unit_Vectors.Vector is
      W      : constant String := To_Lower (Word);
      Out_S  : Unbounded_String;
      I      : Positive := W'First;
      First_Vowel_Done : Boolean := False;

      function At_Is (S : String) return Boolean is
        (I + S'Length - 1 <= W'Last and then W (I .. I + S'Length - 1) = S);

      function Is_Vowel (C : Character) return Boolean is (C in 'a' | 'e' | 'i' | 'o' | 'u');

      procedure Emit (Phones : String; Len : Positive) is
      begin
         Append (Out_S, ' ' & Phones);
         I := I + Len;
      end Emit;

      --  A vowel phoneme, stressed if it is the word's first.
      procedure Emit_V (Phone : String; Len : Positive) is
      begin
         Emit (Phone & (if First_Vowel_Done then "0" else "1"), Len);
         First_Vowel_Done := True;
      end Emit_V;

      --  Vowel, one consonant, final e: the long vowel ("bake", "line").
      function Magic_E return Boolean is
        (I + 2 = W'Last and then W (W'Last) = 'e' and then not Is_Vowel (W (I + 1)) and then W (I + 1) /= 'r');
   begin
      while I <= W'Last loop
         declare
            C    : constant Character := W (I);
            Next : constant Character := (if I < W'Last then W (I + 1) else ' ');
         begin
            if C = 'e' and then I = W'Last and then W'Length > 2 then
               I := I + 1;   --  a silent final e
            elsif At_Is ("tion") then
               Emit ("SH", 1); I := I + 1; Emit_V ("AH", 1); Emit ("N", 1);
            elsif At_Is ("sion") then
               Emit ("ZH", 1); I := I + 1; Emit_V ("AH", 1); Emit ("N", 1);
            elsif At_Is ("ough") or else At_Is ("augh") then Emit_V ("AO", 4);
            elsif At_Is ("eigh") then Emit_V ("EY", 4);
            elsif At_Is ("igh") then Emit_V ("AY", 3);
            elsif At_Is ("tch") then Emit ("CH", 3);
            elsif At_Is ("dge") then Emit ("JH", 3);
            elsif At_Is ("sch") then Emit ("S K", 3);
            elsif At_Is ("ch") then Emit ("CH", 2);
            elsif At_Is ("sh") then Emit ("SH", 2);
            elsif At_Is ("th") then Emit ("TH", 2);
            elsif At_Is ("ph") then Emit ("F", 2);
            elsif At_Is ("wh") then Emit ("W", 2);
            elsif At_Is ("ck") then Emit ("K", 2);
            elsif At_Is ("ng") then Emit ("NG", 2);
            elsif At_Is ("qu") then Emit ("K W", 2);
            elsif At_Is ("gh") then I := I + 2;
            elsif I = W'First and then At_Is ("kn") then Emit ("N", 2);
            elsif I = W'First and then At_Is ("wr") then Emit ("R", 2);
            elsif At_Is ("ee") or else At_Is ("ea") or else At_Is ("ie") then Emit_V ("IY", 2);
            elsif At_Is ("oo") then Emit_V ("UW", 2);
            elsif At_Is ("ou") then Emit_V ("AW", 2);
            elsif At_Is ("ow") then Emit_V ("OW", 2);
            elsif At_Is ("ai") or else At_Is ("ay") or else At_Is ("ei") then Emit_V ("EY", 2);
            elsif At_Is ("oa") then Emit_V ("OW", 2);
            elsif At_Is ("oi") or else At_Is ("oy") then Emit_V ("OY", 2);
            elsif At_Is ("au") or else At_Is ("aw") then Emit_V ("AO", 2);
            elsif At_Is ("ue") or else At_Is ("ew") then Emit_V ("UW", 2);
            elsif At_Is ("er") or else At_Is ("ir") or else At_Is ("ur") then Emit_V ("ER", 2);
            elsif At_Is ("ar") then Emit_V ("AA", 1); Emit ("R", 1);
            elsif At_Is ("or") then Emit_V ("AO", 1); Emit ("R", 1);
            elsif Is_Vowel (C) then
               if Magic_E then
                  Emit_V ((case C is
                              when 'a' => "EY", when 'e' => "IY", when 'i' => "AY",
                              when 'o' => "OW", when others => "UW"), 1);
               else
                  Emit_V ((case C is
                              when 'a' => "AE", when 'e' => "EH", when 'i' => "IH",
                              when 'o' => "AA", when others => "AH"), 1);
               end if;
            elsif C = 'y' then
               if I = W'First then
                  Emit ("Y", 1);
               elsif I = W'Last then
                  Emit_V ("IY", 1);
               else
                  Emit_V ("IH", 1);
               end if;
            elsif Next = C then
               I := I + 1;   --  a double consonant is said once
            else
               case C is
                  when 'b' => Emit ("B", 1);
                  when 'c' => Emit ((if Next in 'e' | 'i' | 'y' then "S" else "K"), 1);
                  when 'd' => Emit ("D", 1);
                  when 'f' => Emit ("F", 1);
                  when 'g' => Emit ((if Next in 'e' | 'i' | 'y' then "JH" else "G"), 1);
                  when 'h' => Emit ("HH", 1);
                  when 'j' => Emit ("JH", 1);
                  when 'k' => Emit ("K", 1);
                  when 'l' => Emit ("L", 1);
                  when 'm' => Emit ("M", 1);
                  when 'n' => Emit ("N", 1);
                  when 'p' => Emit ("P", 1);
                  when 'q' => Emit ("K", 1);
                  when 'r' => Emit ("R", 1);
                  when 's' =>
                     Emit ((if I > W'First and then Is_Vowel (W (I - 1)) and then Is_Vowel (Next)
                            then "Z" else "S"), 1);
                  when 't' => Emit ("T", 1);
                  when 'v' => Emit ("V", 1);
                  when 'w' => Emit ("W", 1);
                  when 'x' => Emit ("K S", 1);
                  when 'z' => Emit ("Z", 1);
                  when others => I := I + 1;
               end case;
            end if;
         end;
      end loop;
      declare
         S : constant String := To_String (Out_S);
      begin
         return Units_Of ((if S'Length > 0 then S (S'First + 1 .. S'Last) else ""), True);
      end;
   end Spell_Out;

   Letter_Names : constant array (Character range 'a' .. 'z') of Text :=
     ['a' => new String'("EY1"), 'b' => new String'("B IY1"), 'c' => new String'("S IY1"),
      'd' => new String'("D IY1"), 'e' => new String'("IY1"), 'f' => new String'("EH1 F"),
      'g' => new String'("JH IY1"), 'h' => new String'("EY1 CH"), 'i' => new String'("AY1"),
      'j' => new String'("JH EY1"), 'k' => new String'("K EY1"), 'l' => new String'("EH1 L"),
      'm' => new String'("EH1 M"), 'n' => new String'("EH1 N"), 'o' => new String'("OW1"),
      'p' => new String'("P IY1"), 'q' => new String'("K Y UW1"), 'r' => new String'("AA1 R"),
      's' => new String'("EH1 S"), 't' => new String'("T IY1"), 'u' => new String'("Y UW1"),
      'v' => new String'("V IY1"), 'w' => new String'("D AH1 B AH0 L Y UW0"), 'x' => new String'("EH1 K S"),
      'y' => new String'("W AY1"), 'z' => new String'("Z IY1")];

   --  One word (letters and apostrophes), as typed.
   function Word_Units (Typed : String) return Unit_Vectors.Vector is
      W       : constant String := To_Lower (Typed);
      Content : constant Boolean := not Is_Function_Word (W);
      Acronym : constant Boolean :=
        Typed'Length in 2 .. 5 and then (for all C of Typed => Is_Upper (C));
   begin
      if Acronym and then not Dict.Contains (W) then
         declare
            R : Unit_Vectors.Vector;
         begin
            for C of W loop
               R.Append (Units_Of (Letter_Names (C).all, True));
            end loop;
            return R;
         end;
      end if;
      if Dict.Contains (W) then
         return Units_Of (Dict.Element (W), Content);
      end if;
      --  "Joey's", "gorillas": the stem, then the ending.
      if W'Length > 2 and then W (W'Last - 1 .. W'Last) = "'s" and then Dict.Contains (W (W'First .. W'Last - 2)) then
         declare
            R : Unit_Vectors.Vector := Units_Of (Dict.Element (W (W'First .. W'Last - 2)), Content);
         begin
            R.Append (Unit'(Ph => Z, others => <>));
            return R;
         end;
      end if;
      if W'Length > 3 and then W (W'Last) = 's' and then Dict.Contains (W (W'First .. W'Last - 1)) then
         declare
            R    : Unit_Vectors.Vector := Units_Of (Dict.Element (W (W'First .. W'Last - 1)), Content);
            Last : constant Phoneme := (if R.Is_Empty then Sil else R.Last_Element.Ph);
         begin
            R.Append (Unit'(Ph => (if Last in P | T | K | F | TH then S else Z), others => <>));
            return R;
         end;
      end if;
      declare
         Plain : String (1 .. W'Length);
         N     : Natural := 0;
      begin
         for C of W loop
            if C in 'a' .. 'z' then
               N := N + 1;
               Plain (N) := C;
            end if;
         end loop;
         if N = 0 then
            return Unit_Vectors.Empty_Vector;
         elsif N = 1 then
            return Units_Of (Letter_Names (Plain (1)).all, True);
         end if;
         return Spell_Out (Plain (1 .. N));
      end;
   end Word_Units;

   function Pronounce (Word : String) return String is
      R : Unbounded_String;
   begin
      for U of Word_Units (Word) loop
         if Length (R) > 0 then
            Append (R, ' ');
         end if;
         Append (R, Phoneme'Image (U.Ph));
         if U.Ph in Vowel then
            Append (R, Character'Val (Character'Pos ('0') + U.Stress));
         end if;
      end loop;
      return To_String (R);
   end Pronounce;

   -------------------------------------------------------------- numbers

   Ones : constant array (0 .. 19) of Text :=
     [new String'("zero"), new String'("one"), new String'("two"), new String'("three"), new String'("four"),
      new String'("five"), new String'("six"), new String'("seven"), new String'("eight"), new String'("nine"),
      new String'("ten"), new String'("eleven"), new String'("twelve"), new String'("thirteen"),
      new String'("fourteen"), new String'("fifteen"), new String'("sixteen"), new String'("seventeen"),
      new String'("eighteen"), new String'("nineteen")];
   Tens : constant array (2 .. 9) of Text :=
     [new String'("twenty"), new String'("thirty"), new String'("forty"), new String'("fifty"),
      new String'("sixty"), new String'("seventy"), new String'("eighty"), new String'("ninety")];

   function Under_Thousand (N : Natural) return String is
     (if N < 20 then Ones (N).all
      elsif N < 100 then Tens (N / 10).all & (if N mod 10 = 0 then "" else " " & Ones (N mod 10).all)
      else Ones (N / 100).all & " hundred" & (if N mod 100 = 0 then "" else " " & Under_Thousand (N mod 100)));

   function Number_Words (Digits_Only : String) return String is
      V : Long_Long_Integer := 0;
   begin
      if Digits_Only'Length > 15 then
         --  Too long to read as a number: digit by digit.
         declare
            R : Unbounded_String;
         begin
            for C of Digits_Only loop
               Append (R, Ones (Character'Pos (C) - Character'Pos ('0')).all & " ");
            end loop;
            return To_String (R);
         end;
      end if;
      for C of Digits_Only loop
         V := V * 10 + Long_Long_Integer (Character'Pos (C) - Character'Pos ('0'));
      end loop;
      if V = 0 then
         return "zero";
      end if;
      declare
         R     : Unbounded_String;
         Names : constant array (0 .. 4) of Text :=
           [new String'(""), new String'(" thousand"), new String'(" million"), new String'(" billion"),
            new String'(" trillion")];
         Parts : array (0 .. 4) of Natural := [others => 0];
         W     : Long_Long_Integer := V;
      begin
         for P in Parts'Range loop
            Parts (P) := Natural (W mod 1000);
            W := W / 1000;
         end loop;
         for P in reverse Parts'Range loop
            if Parts (P) /= 0 then
               Append (R, " " & Under_Thousand (Parts (P)) & Names (P).all);
            end if;
         end loop;
         return Slice (R, 2, Length (R));
      end;
   end Number_Words;

   -------------------------------------------------------------- phrases

   function Phrases (Text : String) return Phrase_Vectors.Vector is
      Result  : Phrase_Vectors.Vector;
      Current : Phrase;
      I       : Positive := Text'First;

      procedure Add_Words (Words_Text : String) is
         Start : Positive := Words_Text'First;
      begin
         for J in Words_Text'First .. Words_Text'Last + 1 loop
            if J > Words_Text'Last or else Words_Text (J) = ' ' then
               if J > Start then
                  Current.Units.Append (Word_Units (Words_Text (Start .. J - 1)));
               end if;
               Start := J + 1;
            end if;
         end loop;
      end Add_Words;

      procedure Pause (Ms : Float) is
      begin
         if not Current.Units.Is_Empty and then Current.Units.Last_Element.Ph /= Sil then
            Current.Units.Append (Unit'(Ph => Sil, Pause => Ms, others => <>));
         end if;
      end Pause;

      procedure Finish (Question : Boolean) is
      begin
         while not Current.Units.Is_Empty and then Current.Units.Last_Element.Ph = Sil loop
            Current.Units.Delete_Last;
         end loop;
         if not Current.Units.Is_Empty then
            --  A question opened by a wh-word falls; only a yes/no question rises.
            Current.Question := Question;
            Result.Append (Current);
         end if;
         Current := (others => <>);
      end Finish;

      First_Word : Unbounded_String;
      In_Phrase  : Boolean := False;

      function Wh_Start return Boolean is
        (To_String (First_Word) in "what" | "who" | "where" | "when" | "why" | "how" | "which" | "whose");
   begin
      while I <= Text'Last loop
         declare
            C : constant Character := Text (I);
         begin
            if Is_Letter (C) or else (C = ''' and then I > Text'First and then Is_Letter (Text (I - 1))) then
               declare
                  J : Positive := I;
               begin
                  while J <= Text'Last
                    and then (Is_Letter (Text (J))
                              or else (Text (J) = ''' and then J < Text'Last and then Is_Letter (Text (J + 1))))
                  loop
                     J := J + 1;
                  end loop;
                  if not In_Phrase then
                     First_Word := To_Unbounded_String (To_Lower (Text (I .. J - 1)));
                     In_Phrase := True;
                  end if;
                  Current.Units.Append (Word_Units (Text (I .. J - 1)));
                  I := J;
               end;
            elsif Is_Digit (C) then
               declare
                  J      : Positive := I;
                  Digits_Only : Unbounded_String;
               begin
                  --  Digits with thousands commas: "1,234".
                  while J <= Text'Last
                    and then (Is_Digit (Text (J))
                              or else (Text (J) = ',' and then J < Text'Last and then Is_Digit (Text (J + 1))
                                       and then J > Text'First and then Is_Digit (Text (J - 1))))
                  loop
                     if Is_Digit (Text (J)) then
                        Append (Digits_Only, Text (J));
                     end if;
                     J := J + 1;
                  end loop;
                  In_Phrase := True;
                  Add_Words (Number_Words (To_String (Digits_Only)));
                  --  A decimal point: "3.5" is "three point five".
                  if J < Text'Last and then Text (J) = '.' and then Is_Digit (Text (J + 1)) then
                     Add_Words ("point");
                     J := J + 1;
                     while J <= Text'Last and then Is_Digit (Text (J)) loop
                        Add_Words (Ones (Character'Pos (Text (J)) - Character'Pos ('0')).all);
                        J := J + 1;
                     end loop;
                  end if;
                  I := J;
               end;
            else
               case C is
                  when ',' | ';' | ':' | '(' | ')' =>
                     Pause (180.0);
                  when '.' | '!' =>
                     Finish (False);
                     In_Phrase := False;
                  when '?' =>
                     Finish (not Wh_Start);
                     In_Phrase := False;
                  when ASCII.LF =>
                     Finish (False);
                     In_Phrase := False;
                  when '+' =>
                     Add_Words ("plus");
                  when '=' =>
                     Add_Words ("equals");
                  when '%' =>
                     Add_Words ("percent");
                  when '&' =>
                     Add_Words ("and");
                  when '*' | '-' | '/' =>
                     --  Spaced out it is arithmetic ("8 * 7", "9 - 2"); a dash
                     --  between words is a pause; Markdown's emphasis is dropped.
                     if I > Text'First and then I < Text'Last
                       and then Text (I - 1) = ' ' and then Text (I + 1) = ' '
                     then
                        if C = '*' then
                           Add_Words ("times");
                        elsif C = '/' then
                           Add_Words ("divided by");
                        elsif Current.Units.Is_Empty or else Current.Units.Last_Element.Ph = Sil then
                           Pause (180.0);
                        else
                           Add_Words ("minus");
                        end if;
                     end if;
                  when Character'Val (16#E2#) =>
                     --  An em or en dash (E2 80 94, E2 80 93) is a pause;
                     --  curly quotes (E2 80 9x) are dropped.
                     if I + 2 <= Text'Last and then Text (I + 2) in Character'Val (16#93#) | Character'Val (16#94#)
                     then
                        Pause (180.0);
                     end if;
                     I := I + 2;
                  when others =>
                     null;
               end case;
               I := I + 1;
            end if;
         end;
      end loop;
      Finish (False);
      return Result;
   end Phrases;

end Voice.Words;
