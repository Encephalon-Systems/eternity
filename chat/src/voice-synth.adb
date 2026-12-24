with Ada.Numerics; use Ada.Numerics;
with Ada.Numerics.Elementary_Functions; use Ada.Numerics.Elementary_Functions;
with Ada.Unchecked_Deallocation;
with Interfaces; use Interfaces;
with Voice.Phonemes; use Voice.Phonemes;

package body Voice.Synth is

   use Voice.Words;

   Fs : constant Float := Float (Rate);

   --  The speaker: a woman's pitch and a slightly breathy voice.
   Base_F0       : constant Float := 212.0;   --  Hz at the start of a sentence
   Fall_By       : constant Float := 34.0;    --  declination across it
   Accent_F0     : constant Float := 26.0;    --  a stressed content syllable
   Open_Quotient : constant Float := 0.68;
   Breath        : constant Float := 0.035;   --  aspiration in the voiced source
   Tempo         : constant Float := 0.92;    --  durations are scaled by this

   --  A woman's schwa, where unstressed vowels go.
   Schwa_F1 : constant Float := 560.0;
   Schwa_F2 : constant Float := 1650.0;
   Schwa_F3 : constant Float := 2850.0;

   --  How fast the pitch moves to its target each sample: a time constant
   --  of about 30 ms, so the contour glides rather than steps.
   F0_Glide : constant Float := 1.0 / (0.030 * Float (Rate));

   F4 : constant Float := 4300.0;
   F5 : constant Float := 5200.0;

   ------------------------------------------------------------ resonators

   --  Klatt's two-pole resonator: unity gain at 0 Hz.
   type Resonator is record
      A, B, C : Float := 0.0;
      Y1, Y2  : Float := 0.0;
   end record;

   procedure Tune (R : in out Resonator; F, Bw : Float) is
      T : constant Float := 1.0 / Fs;
      Fc : constant Float := Float'Min (F, Fs / 2.0 - 200.0);
   begin
      R.C := -Exp (-2.0 * Pi * Bw * T);
      R.B := 2.0 * Exp (-Pi * Bw * T) * Cos (2.0 * Pi * Fc * T);
      R.A := 1.0 - R.B - R.C;
   end Tune;

   function Step (R : in out Resonator; X : Float) return Float is
      Y : constant Float := R.A * X + R.B * R.Y1 + R.C * R.Y2;
   begin
      R.Y2 := R.Y1;
      R.Y1 := Y;
      return Y;
   end Step;

   ------------------------------------------------------------------ noise

   Seed : Unsigned_32 := 1;

   function Noise return Float is
   begin
      Seed := Seed * 1_664_525 + 1_013_904_223;
      return Float (Seed / 256) / Float (2 ** 23) - 1.0;   --  -1 .. 1
   end Noise;

   --------------------------------------------------------------- segments

   --  A phoneme's span of the utterance, with what is said during it.
   type Segment is record
      Ph       : Phoneme := Sil;
      Samples  : Natural := 0;
      Accent   : Boolean := False;
      Height   : Float := 0.0;       --  the accent's height over the baseline, Hz
      Nuclear  : Boolean := False;   --  the phrase's last accent: it falls (or rises)
      Reduced  : Boolean := False;   --  an unstressed vowel, centralised
      Released : Boolean := True;    --  a stop before a vowel or sonorant
      Final    : Boolean := False;   --  the phrase's last vowel
      Question : Boolean := False;
      Phrase_Start, Phrase_Len : Natural := 0;   --  in samples
   end record;

   package Segment_Vectors is new Ada.Containers.Vectors (Positive, Segment);

   function Ms (S : Float) return Natural is (Natural (S * Tempo * Fs / 1000.0));

   function Plan (Phrases : Phrase_Vectors.Vector) return Segment_Vectors.Vector is
      Result : Segment_Vectors.Vector;
   begin
      Result.Append (Segment'(Ph => Sil, Samples => Ms (60.0), others => <>));
      for P of Phrases loop
         declare
            First     : constant Positive := Result.Last_Index + 1;
            Last_Vowel : Natural := 0;
            Total     : Natural := 0;
         begin
            for U of P.Units loop
               declare
                  Base : constant Float := Library (U.Ph).Duration;
                  D    : Float :=
                    (if U.Ph = Sil then U.Pause
                     elsif U.Ph in Vowel then
                       (case U.Stress is when 1 => Base, when 2 => Base * 0.8, when others => Base * 0.55)
                     else Base);
               begin
                  if U.Ph in Vowel and then not U.Accent and then U.Stress = 1 then
                     D := D * 0.8;   --  a function word's vowel
                  end if;
                  Result.Append (Segment'(Ph => U.Ph, Samples => Ms (D), Accent => U.Accent and then U.Ph in Vowel,
                                  Reduced => U.Ph in Vowel and then U.Stress = 0,
                                  Question => P.Question, others => <>));
                  if U.Ph in Vowel then
                     Last_Vowel := Result.Last_Index;
                  end if;
               end;
            end loop;
            --  Accents step down through the phrase, as English does: the
            --  first is the highest, each later one lower, and the last, the
            --  nucleus, is where the phrase's fall (or a question's rise)
            --  starts. Equal peaks on every content word sound sing-song.
            --  An accent's height is held through the consonants after it,
            --  so the pitch does not jump back between syllables.
            declare
               Count : Natural := 0;
               Seen  : Natural := 0;
               Hold  : Float := 0.0;
            begin
               for I in First .. Result.Last_Index loop
                  if Result (I).Accent then
                     Count := Count + 1;
                  end if;
               end loop;
               for I in First .. Result.Last_Index loop
                  if Result (I).Accent then
                     Seen := Seen + 1;
                     Result (I).Height :=
                       (if Seen = 1 then Accent_F0 else Accent_F0 * 0.75 * 0.85 ** (Seen - 2));
                     Result (I).Nuclear := Seen = Count;
                     Hold := Result (I).Height * 0.6;
                  elsif Result (I).Ph in Vowel then
                     Hold := 0.0;
                  else
                     Result (I).Height := Hold;
                  end if;
               end loop;
            end;
            --  A stop releases audibly only into a vowel or a sonorant;
            --  before a pause or another consonant it is held, so no vowel
            --  is heard after it ("dog", not "dog-uh").
            for I in First .. Result.Last_Index loop
               if Library (Result (I).Ph).Kind = Stop then
                  Result (I).Released :=
                    I < Result.Last_Index
                    and then Library (Result (I + 1).Ph).Kind in Vowel_Sound | Glide | Liquid;
               end if;
            end loop;
            --  The last syllable of a phrase is drawn out.
            if Last_Vowel /= 0 then
               Result (Last_Vowel).Samples := Natural (Float (Result (Last_Vowel).Samples) * 1.45);
               Result (Last_Vowel).Final := True;
            end if;
            for I in First .. Result.Last_Index loop
               Total := Total + Result (I).Samples;
            end loop;
            declare
               Start : Natural := 0;
            begin
               for I in Result.First_Index .. First - 1 loop
                  Start := Start + Result (I).Samples;
               end loop;
               for I in First .. Result.Last_Index loop
                  Result (I).Phrase_Start := Start;
                  Result (I).Phrase_Len := Natural'Max (Total, 1);
               end loop;
            end;
            Result.Append (Segment'(Ph => Sil, Samples => Ms (330.0), others => <>));
         end;
      end loop;
      return Result;
   end Plan;

   ------------------------------------------------------------------ render

   --  A resonator's gain at its own frequency, so noise through it can be
   --  set to a level whatever its band.
   function Peak_Gain (R : Resonator; F : Float) return Float is
      W  : constant Float := 2.0 * Pi * F / Fs;
      Re : constant Float := 1.0 - R.B * Cos (W) - R.C * Cos (2.0 * W);
      Im : constant Float := R.B * Sin (W) + R.C * Sin (2.0 * W);
   begin
      return R.A / Float'Max (Sqrt (Re * Re + Im * Im), 1.0E-6);
   end Peak_Gain;

   function Smooth (K : Float) return Float is (K * K * (3.0 - 2.0 * K));

   function Render (Phrases : Phrase_Vectors.Vector) return Sample_Vectors.Vector is
      Segs  : constant Segment_Vectors.Vector := Plan (Phrases);
      Total : Natural := 0;
   begin
      for S of Segs loop
         Total := Total + S.Samples;
      end loop;
      declare
         type Float_Array is array (Natural range <>) of Float;
         type Float_Access is access Float_Array;
         procedure Free is new Ada.Unchecked_Deallocation (Float_Array, Float_Access);
         --  On the heap: a long reply is seconds of samples, and this runs
         --  in the speaking task, whose stack is small.
         Buf : Float_Access := new Float_Array'(0 .. Total - 1 => 0.0);
         Pos : Natural := 0;

         R1, R2, R3, R4, R5, Rn, Rf : Resonator;
         Fric_Norm : Float := 1.0;
         C1 : Float := 500.0;
         C2 : Float := 1500.0;
         C3 : Float := 2500.0;
         Av, Af, Ah, Nas : Float := 0.0;
         F0    : Float := Base_F0;
         Phase : Float := 0.0;
         Tilt  : Float := 0.0;
         Dc_X, Dc_Y : Float := 0.0;
         Peak  : Float := 0.0;
      begin
         Seed := 1;
         Tune (Rn, 270.0, 100.0);
         Tune (R4, F4, 250.0);
         Tune (R5, F5, 300.0);
         for Idx in Segs.First_Index .. Segs.Last_Index loop
            declare
               S    : constant Segment := Segs (Idx);
               L    : constant Sound := Library (S.Ph);
               Nx   : Sound := Library (Sil);
               S1   : constant Float := C1;
               S2   : constant Float := C2;
               S3   : constant Float := C3;
               T1, T2, T3 : Float;
               N    : constant Natural := S.Samples;
               Tr   : constant Float := Float'Max (1.0, Float'Min (0.035 * Fs, Float (N) * 0.5));
            begin
               for J in Idx + 1 .. Segs.Last_Index loop
                  if Segs (J).Ph /= Sil then
                     Nx := Library (Segs (J).Ph);
                     exit;
                  end if;
               end loop;
               if L.Kind = Aspirate or else L.Kind = Silence then
                  T1 := Nx.F1; T2 := Nx.F2; T3 := Nx.F3;
               else
                  T1 := L.F1; T2 := L.F2; T3 := L.F3;
               end if;
               --  An unstressed vowel moves towards schwa: AH0 all the way
               --  ("about", "the"), the others part of it; IY0 ("happy"),
               --  ER0 and the diphthongs keep their colour.
               if S.Reduced and then S.Ph not in IY | ER | EY | AY | AW | OY | OW then
                  declare
                     K : constant Float := (if S.Ph = Voice.Phonemes.AH then 1.0 else 0.4);
                  begin
                     T1 := T1 + (Schwa_F1 - T1) * K;
                     T2 := T2 + (Schwa_F2 - T2) * K;
                     T3 := T3 + (Schwa_F3 - T3) * K;
                  end;
               end if;
               if L.Noise_Hz > 0.0 then
                  Tune (Rf, L.Noise_Hz, Float'Max (600.0, L.Noise_Hz * 0.3));
                  Fric_Norm := 1.0 / Peak_Gain (Rf, L.Noise_Hz);
               end if;
               for T in 0 .. N - 1 loop
                  declare
                     U  : constant Float := Float (T) / Float (Natural'Max (N, 1));
                     K  : constant Float := Smooth (Float'Min (1.0, Float (T) / Tr));
                     G1 : Float := T1;
                     G2 : Float := T2;
                     Want_Av, Want_Af, Want_Ah, Want_Nas : Float := 0.0;
                     Want_F0 : Float;
                     Src, X, Y, Glottal : Float := 0.0;
                  begin
                     --  A diphthong glides to its second target.
                     if L.To1 > 0.0 then
                        G1 := T1 + (L.To1 - T1) * Smooth (U);
                        G2 := T2 + (L.To2 - T2) * Smooth (U);
                     end if;
                     C1 := S1 + (G1 - S1) * K;
                     C2 := S2 + (G2 - S2) * K;
                     C3 := S3 + (T3 - S3) * K;

                     case L.Kind is
                        when Silence =>
                           null;
                        when Vowel_Sound =>
                           Want_Av := 1.0;
                        when Glide | Liquid =>
                           Want_Av := 0.75;
                        when Nasal =>
                           Want_Av := 0.6;
                           Want_Nas := 1.0;
                        when Fricative =>
                           Want_Af := L.Noise_Amp;
                           Want_Av := (if L.Voiced then 0.35 else 0.0);
                        when Stop =>
                           if not S.Released then
                              --  Held: the closure, then a faint release.
                              if U < 0.7 then
                                 Want_Av := (if L.Voiced then 0.1 else 0.0);
                              elsif U < 0.8 then
                                 Want_Af := L.Noise_Amp * 0.5;
                              end if;
                           elsif U < 0.6 then
                              Want_Av := (if L.Voiced then 0.1 else 0.0);
                           elsif U < 0.75 then
                              Want_Af := L.Noise_Amp * 1.3;
                              Want_Av := (if L.Voiced then 0.45 else 0.0);
                           elsif L.Voiced then
                              Want_Av := 0.8;
                           else
                              Want_Ah := 0.4;
                           end if;
                        when Affricate =>
                           if U < 0.4 then
                              Want_Av := (if L.Voiced then 0.1 else 0.0);
                           else
                              Want_Af := L.Noise_Amp;
                              Want_Av := (if L.Voiced then 0.3 else 0.0);
                           end if;
                        when Aspirate =>
                           Want_Ah := L.Noise_Amp;
                     end case;
                     Av  := Av + (Want_Av - Av) * 0.009;
                     Ah  := Ah + (Want_Ah - Ah) * 0.009;
                     Nas := Nas + (Want_Nas - Nas) * 0.009;
                     Af  := Af + (Want_Af - Af) * 0.03;

                     --  Pitch.
                     if S.Phrase_Len > 0 then
                        declare
                           P : constant Float :=
                             Float'Min (1.0, Float (Pos - S.Phrase_Start) / Float (S.Phrase_Len));
                        begin
                           Want_F0 := Base_F0 - Fall_By * P;
                        end;
                        if S.Accent and then S.Nuclear and then not S.Question then
                           --  The nucleus: high at its start, falling through it.
                           Want_F0 := Want_F0 + S.Height * (1.0 - Smooth (U));
                        elsif S.Accent and then S.Nuclear then
                           Want_F0 := Want_F0 - 8.0 * U;   --  a question's low before its rise
                        else
                           Want_F0 := Want_F0 + S.Height;
                        end if;
                        if S.Final then
                           Want_F0 := (if S.Question then Want_F0 + 75.0 * U else Want_F0 - 32.0 * U);
                        end if;
                     else
                        Want_F0 := F0;
                     end if;
                     F0 := F0 + (Want_F0 - F0) * F0_Glide;

                     if T mod 16 = 0 then
                        Tune (R1, C1, (if Nas > 0.5 then 200.0 else 90.0));
                        Tune (R2, C2, 110.0);
                        Tune (R3, C3, 170.0);
                     end if;

                     --  The glottal pulse: the derivative of a polynomial
                     --  flow (KLGLOTT88), ending in an abrupt closure.
                     Phase := Phase + F0 / Fs;
                     if Phase >= 1.0 then
                        Phase := Phase - 1.0;
                     end if;
                     if Phase < Open_Quotient then
                        declare
                           Q : constant Float := Phase / Open_Quotient;
                        begin
                           Glottal := 6.75 * (2.0 * Q - 3.0 * Q * Q) + Breath * 20.0 * Noise;
                        end;
                     end if;
                     Src := Av * Glottal;
                     Tilt := 0.45 * Src + 0.55 * Tilt;   --  a soft voice: less treble
                     X := Tilt + Ah * Noise * 2.5;
                     Y := Step (R5, Step (R4, Step (R3, Step (R2, Step (R1, X)))));
                     Y := Y * (1.0 - 0.6 * Nas) + Step (Rn, Tilt) * Nas * 1.2;
                     if Af > 0.0005 then
                        Y := Y + Step (Rf, Noise) * Fric_Norm * Af * 2.2;
                     end if;
                     --  Remove any DC.
                     declare
                        Z : constant Float := Y - Dc_X + 0.995 * Dc_Y;
                     begin
                        Dc_X := Y;
                        Dc_Y := Z;
                        Buf (Pos) := Z;
                        Peak := Float'Max (Peak, abs Z);
                     end;
                     Pos := Pos + 1;
                  end;
               end loop;
            end;
         end loop;

         declare
            Result : Sample_Vectors.Vector;
            Gain   : constant Float := (if Peak > 0.0 then 0.8 * 32_767.0 / Peak else 0.0);
         begin
            Result.Reserve_Capacity (Ada.Containers.Count_Type (Total));
            for V of Buf.all loop
               Result.Append (Integer_16 (Float'Max (-32_767.0, Float'Min (32_767.0, V * Gain))));
            end loop;
            Free (Buf);
            return Result;
         end;
      end;
   end Render;

end Voice.Synth;
