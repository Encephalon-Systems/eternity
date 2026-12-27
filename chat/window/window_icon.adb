with Ada.Numerics.Elementary_Functions; use Ada.Numerics.Elementary_Functions;
with Interfaces;                        use Interfaces;
with Interfaces.C;                      use Interfaces.C;
with System;

package body Window_Icon is

   use type System.Address;

   --  SDL, as Tabula has it.
   type Window_List is array (0 .. 15) of System.Address with Convention => C;
   function SDL_GetWindows (Count : out int) return System.Address
   with Import, Convention => C, External_Name => "SDL_GetWindows";
   procedure SDL_Free (At_Address : System.Address)
   with Import, Convention => C, External_Name => "SDL_free";
   function SDL_CreateSurfaceFrom (W, H : int; Format : Unsigned_32; Pixels : System.Address; Pitch : int) return System.Address
   with Import, Convention => C, External_Name => "SDL_CreateSurfaceFrom";
   procedure SDL_DestroySurface (S : System.Address)
   with Import, Convention => C, External_Name => "SDL_DestroySurface";
   function SDL_SetWindowIcon (W, S : System.Address) return Interfaces.C.C_bool
   with Import, Convention => C, External_Name => "SDL_SetWindowIcon";

   ARGB : constant := 16#1636_2004#;   --  SDL_PIXELFORMAT_ARGB8888

   Side : constant := 128;
   type Pixels is array (0 .. Side - 1, 0 .. Side - 1) of Unsigned_32 with Convention => C;

   type Paint is (None, Navy, Blue, Silver);

   --  What is at a point of the drawing, which is 256 across, from its centre.
   function At_Point (X, Y : Float) return Paint is
      Corner : constant := 52.0;               --  of the rounded square
      Ring   : constant := 108.0;
      Loop_R : constant := 32.0;               --  the loop's two circles
      Half   : constant := 11.0;               --  half the band's width
      Middle : constant Float := Loop_R * Sqrt (2.0);
      Cut    : constant Float := 12.0 * Sqrt (2.0);   --  where the band goes under itself
      Over   : constant Float := (X + Y) / Sqrt (2.0);
      Under  : constant Float := (X - Y) / Sqrt (2.0);
      Out_X  : constant Float := Float'Max (abs X - (128.0 - Corner), 0.0);
      Out_Y  : constant Float := Float'Max (abs Y - (128.0 - Corner), 0.0);
      From   : constant Float := abs X - Middle;      --  of the nearer circle
   begin
      if Sqrt (Out_X ** 2 + Out_Y ** 2) > Corner then
         return None;
      elsif (abs Under <= Half and then abs Over <= Loop_R)
        or else (abs Over <= Half and then abs Under in Cut .. Loop_R)
        or else (From >= -abs Y and then abs (Sqrt (From ** 2 + Y ** 2) - Loop_R) <= Half)
      then
         return Silver;
      elsif abs (Sqrt (X ** 2 + Y ** 2) - Ring) <= 5.0 then
         return Blue;
      else
         return Navy;
      end if;
   end At_Point;

   --  Sixteen points to a pixel, so that its edges are smooth.
   function Pixel (Column, Row : Natural) return Unsigned_32 is
      Red   : constant array (Paint) of Natural := [0, 16#01#, 16#5D#, 16#C0#];
      Green : constant array (Paint) of Natural := [0, 16#11#, 16#A7#, 16#C4#];
      Blues : constant array (Paint) of Natural := [0, 16#22#, 16#D3#, 16#CA#];
      R, G, B, Shown : Natural := 0;
      Step  : constant Float := 256.0 / Float (Side * 4);
   begin
      for I in 0 .. 3 loop
         for J in 0 .. 3 loop
            declare
               P : constant Paint := At_Point ((Float (Column * 4 + I) + 0.5) * Step - 128.0,
                                               (Float (Row * 4 + J) + 0.5) * Step - 128.0);
            begin
               if P /= None then
                  Shown := Shown + 1;
                  R := R + Red (P);
                  G := G + Green (P);
                  B := B + Blues (P);
               end if;
            end;
         end loop;
      end loop;
      if Shown = 0 then
         return 0;
      end if;
      return Shift_Left (Unsigned_32 (Shown * 255 / 16), 24) or Shift_Left (Unsigned_32 (R / Shown), 16)
        or Shift_Left (Unsigned_32 (G / Shown), 8) or Unsigned_32 (B / Shown);
   end Pixel;

   procedure Show is
      Image   : aliased Pixels;
      Surface : System.Address;
      Count   : int;
      Listed  : System.Address;
      Ignored : Interfaces.C.C_bool;
   begin
      for Row in Image'Range (1) loop
         for Column in Image'Range (2) loop
            Image (Row, Column) := Pixel (Column, Row);
         end loop;
      end loop;
      Surface := SDL_CreateSurfaceFrom (Side, Side, ARGB, Image'Address, Side * 4);
      if Surface = System.Null_Address then
         return;
      end if;
      Listed := SDL_GetWindows (Count);
      if Listed /= System.Null_Address then
         declare
            Windows : Window_List with Import, Address => Listed;
         begin
            for K in 0 .. Integer'Min (Integer (Count), Windows'Length) - 1 loop
               Ignored := SDL_SetWindowIcon (Windows (K), Surface);   --  it keeps its own copy
            end loop;
         end;
         SDL_Free (Listed);
      end if;
      SDL_DestroySurface (Surface);
   end Show;

end Window_Icon;
