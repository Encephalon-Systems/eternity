--  The numbers in an Intellectus weight file. In SPARK: proved
--  (tools/prove.sh) that no sizes a file can claim overflow the sum of what
--  they need, and that a finite half-precision weight stays finite.
with Interfaces; use Interfaces;

package Weight_Format with SPARK_Mode, Pure is

   pragma Assertion_Policy (Pre => Check, Post => Ignore);

   --  Largest shapes believed. Far above any Intellectus trained (vocabulary
   --  16_384, width 512, 12 layers, context 256).
   Max_Vocab  : constant := 4_000_000;
   Max_Width  : constant := 65_536;
   Max_Layers : constant := 1_024;

   subtype Wide is Long_Long_Integer;

   --  The bytes of every weight of a model of this shape, two each.
   function Weight_Bytes (Vocab, D_Model, Layers, D_FF, Context : Positive) return Wide is
     (2 * ((Wide (Vocab) + Wide (Context)) * Wide (D_Model)
           + Wide (Layers) * (4 * Wide (D_Model) * Wide (D_Model) + 2 * Wide (D_Model) * Wide (D_FF)
                              + 9 * Wide (D_Model) + Wide (D_FF))
           + 2 * Wide (D_Model)))
   with Pre  => Vocab <= Max_Vocab and then D_Model <= Max_Width and then Layers <= Max_Layers
                  and then D_FF <= 4 * Max_Width and then Context <= Max_Vocab,
        Post => Weight_Bytes'Result in 1 .. 2 ** 58;

   --  The 8-bit file (INTELLECTUS2): each matrix in groups of Group
   --  values, a half-precision scale and then one signed byte per value;
   --  every other tensor in half precision.
   Group : constant := 64;

   --  The bytes of a matrix of N values in the 8-bit file.
   function Grouped_Bytes (N : Wide) return Wide is
     (N + 2 * ((N + (Group - 1)) / Group))
   with Pre  => N in 1 .. 2 ** 56,
        Post => Grouped_Bytes'Result in N .. 2 * N + 2;

   --  The bytes of every weight of a model of this shape in the 8-bit file.
   function Weight_Bytes_8 (Vocab, D_Model, Layers, D_FF, Context : Positive) return Wide is
     (Grouped_Bytes (Wide (Vocab) * Wide (D_Model)) + Grouped_Bytes (Wide (Context) * Wide (D_Model))
      + Wide (Layers) * (Grouped_Bytes (3 * Wide (D_Model) * Wide (D_Model))
                         + Grouped_Bytes (Wide (D_Model) * Wide (D_Model))
                         + 2 * Grouped_Bytes (Wide (D_Model) * Wide (D_FF))
                         + 2 * (9 * Wide (D_Model) + Wide (D_FF)))
      + 4 * Wide (D_Model))
   with Pre  => Vocab <= Max_Vocab and then D_Model <= Max_Width and then Layers <= Max_Layers
                  and then D_FF <= 4 * Max_Width and then Context <= Max_Vocab,
        Post => Weight_Bytes_8'Result in 1 .. 2 ** 58;

   --  IEEE half precision, as the bits of the same number in single.
   function Single_Bits (H : Unsigned_16) return Unsigned_32
   with Post => (if (H and 16#7C00#) /= 16#7C00# then (Single_Bits'Result and 16#7F80_0000#) /= 16#7F80_0000#)
     and then (Single_Bits'Result and 16#8000_0000#) = Shift_Left (Unsigned_32 (H and 16#8000#), 16);

end Weight_Format;
