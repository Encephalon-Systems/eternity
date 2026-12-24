--  Aeterna's sound library: the 39 phonemes of American English (the CMU
--  Pronouncing Dictionary's ARPAbet) and, for each, the targets the
--  synthesizer moves towards. Formants are a woman's: vowels from the
--  averages measured for women speakers (Hillenbrand et al., 1995, rounded);
--  consonants from the loci and noise bands of the formant-synthesis
--  literature (Klatt 1980), raised for a shorter vocal tract.
package Voice.Phonemes is

   type Phoneme is
     (Sil,
      AA, AE, AH, AO, AW, AY, EH, ER, EY, IH, IY, OW, OY, UH, UW,
      B, CH, D, DH, F, G, HH, JH, K, L, M, N, NG, P, R, S, SH, T, TH, V, W, Y, Z, ZH);

   subtype Vowel is Phoneme range AA .. UW;

   type Manner is (Silence, Vowel_Sound, Glide, Liquid, Nasal, Stop, Fricative, Affricate, Aspirate);

   type Sound is record
      Kind      : Manner;
      F1, F2, F3 : Float;             --  formant targets, Hz
      To1, To2  : Float := 0.0;       --  a diphthong's end targets (F1, F2)
      Duration  : Float;              --  ms, stressed
      Voiced    : Boolean;
      Noise_Hz  : Float := 0.0;       --  centre of the frication band
      Noise_Amp : Float := 0.0;       --  0 .. 1
   end record;

   Library : constant array (Phoneme) of Sound :=
     [Sil => (Silence, 500.0, 1500.0, 2500.0, Duration => 60.0, Voiced => False, others => <>),
      --  Vowels.
      IY => (Vowel_Sound, 440.0, 2760.0, 3370.0, Duration => 150.0, Voiced => True, others => <>),
      IH => (Vowel_Sound, 480.0, 2370.0, 3050.0, Duration => 100.0, Voiced => True, others => <>),
      EY => (Vowel_Sound, 540.0, 2530.0, 3050.0, 450.0, 2700.0, Duration => 170.0, Voiced => True, others => <>),
      EH => (Vowel_Sound, 730.0, 2060.0, 2980.0, Duration => 120.0, Voiced => True, others => <>),
      AE => (Vowel_Sound, 670.0, 2350.0, 2970.0, Duration => 160.0, Voiced => True, others => <>),
      AA => (Vowel_Sound, 940.0, 1550.0, 2820.0, Duration => 160.0, Voiced => True, others => <>),
      AO => (Vowel_Sound, 780.0, 1140.0, 2820.0, Duration => 160.0, Voiced => True, others => <>),
      OW => (Vowel_Sound, 560.0, 1040.0, 2830.0, 470.0, 950.0, Duration => 170.0, Voiced => True, others => <>),
      UH => (Vowel_Sound, 520.0, 1230.0, 2830.0, Duration => 100.0, Voiced => True, others => <>),
      UW => (Vowel_Sound, 460.0, 1110.0, 2740.0, Duration => 150.0, Voiced => True, others => <>),
      AH => (Vowel_Sound, 750.0, 1430.0, 2930.0, Duration => 100.0, Voiced => True, others => <>),
      ER => (Vowel_Sound, 520.0, 1590.0, 1930.0, Duration => 150.0, Voiced => True, others => <>),
      AY => (Vowel_Sound, 900.0, 1450.0, 2850.0, 480.0, 2500.0, Duration => 200.0, Voiced => True, others => <>),
      AW => (Vowel_Sound, 900.0, 1400.0, 2850.0, 520.0, 1100.0, Duration => 200.0, Voiced => True, others => <>),
      OY => (Vowel_Sound, 620.0, 1000.0, 2800.0, 480.0, 2400.0, Duration => 200.0, Voiced => True, others => <>),
      --  Glides and liquids.
      W  => (Glide, 340.0, 760.0, 2500.0, Duration => 70.0, Voiced => True, others => <>),
      Y  => (Glide, 310.0, 2600.0, 3300.0, Duration => 70.0, Voiced => True, others => <>),
      L  => (Liquid, 380.0, 1100.0, 2900.0, Duration => 70.0, Voiced => True, others => <>),
      R  => (Liquid, 370.0, 1300.0, 1800.0, Duration => 70.0, Voiced => True, others => <>),
      --  Nasals: a low first formant and a murmur.
      M  => (Nasal, 300.0, 1200.0, 2700.0, Duration => 80.0, Voiced => True, others => <>),
      N  => (Nasal, 300.0, 1750.0, 2850.0, Duration => 70.0, Voiced => True, others => <>),
      NG => (Nasal, 300.0, 2100.0, 2850.0, Duration => 90.0, Voiced => True, others => <>),
      --  Stops: the formants are the place's locus; the noise is the burst.
      P  => (Stop, 400.0, 950.0, 2400.0, Duration => 90.0, Voiced => False,
             Noise_Hz => 1200.0, Noise_Amp => 0.35, others => <>),
      B  => (Stop, 400.0, 950.0, 2400.0, Duration => 70.0, Voiced => True,
             Noise_Hz => 1200.0, Noise_Amp => 0.25, others => <>),
      T  => (Stop, 400.0, 1900.0, 2900.0, Duration => 80.0, Voiced => False,
             Noise_Hz => 4800.0, Noise_Amp => 0.45, others => <>),
      D  => (Stop, 400.0, 1900.0, 2900.0, Duration => 60.0, Voiced => True,
             Noise_Hz => 4500.0, Noise_Amp => 0.3, others => <>),
      K  => (Stop, 400.0, 2200.0, 2800.0, Duration => 90.0, Voiced => False,
             Noise_Hz => 2600.0, Noise_Amp => 0.45, others => <>),
      G  => (Stop, 400.0, 2200.0, 2800.0, Duration => 70.0, Voiced => True,
             Noise_Hz => 2500.0, Noise_Amp => 0.3, others => <>),
      --  Fricatives.
      F  => (Fricative, 400.0, 1100.0, 2600.0, Duration => 100.0, Voiced => False,
             Noise_Hz => 6500.0, Noise_Amp => 0.18, others => <>),
      V  => (Fricative, 400.0, 1100.0, 2600.0, Duration => 70.0, Voiced => True,
             Noise_Hz => 6500.0, Noise_Amp => 0.1, others => <>),
      TH => (Fricative, 400.0, 1500.0, 2800.0, Duration => 100.0, Voiced => False,
             Noise_Hz => 6000.0, Noise_Amp => 0.15, others => <>),
      DH => (Fricative, 400.0, 1500.0, 2800.0, Duration => 55.0, Voiced => True,
             Noise_Hz => 5500.0, Noise_Amp => 0.08, others => <>),
      S  => (Fricative, 400.0, 1800.0, 2900.0, Duration => 110.0, Voiced => False,
             Noise_Hz => 7500.0, Noise_Amp => 0.55, others => <>),
      Z  => (Fricative, 400.0, 1800.0, 2900.0, Duration => 80.0, Voiced => True,
             Noise_Hz => 7200.0, Noise_Amp => 0.3, others => <>),
      SH => (Fricative, 400.0, 1900.0, 2500.0, Duration => 110.0, Voiced => False,
             Noise_Hz => 3200.0, Noise_Amp => 0.55, others => <>),
      ZH => (Fricative, 400.0, 1900.0, 2500.0, Duration => 80.0, Voiced => True,
             Noise_Hz => 3200.0, Noise_Amp => 0.3, others => <>),
      --  Affricates: a stop's closure, then the fricative.
      CH => (Affricate, 400.0, 1900.0, 2500.0, Duration => 120.0, Voiced => False,
             Noise_Hz => 3200.0, Noise_Amp => 0.55, others => <>),
      JH => (Affricate, 400.0, 1900.0, 2500.0, Duration => 100.0, Voiced => True,
             Noise_Hz => 3200.0, Noise_Amp => 0.3, others => <>),
      --  H takes the next vowel's formants, excited by breath.
      HH => (Aspirate, 500.0, 1500.0, 2800.0, Duration => 70.0, Voiced => False,
             Noise_Amp => 0.5, others => <>)];

   --  "AA1" -> AA; False when the text is not a phoneme.
   procedure Parse (Text : String; Ph : out Phoneme; Ok : out Boolean);

end Voice.Phonemes;
