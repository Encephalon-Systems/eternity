with Ada.Real_Time;
with Ada.Strings.Fixed;
with Ada.Strings.Maps;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Fenestra.UTF8;
with Fenestra.Width_Table;  use Fenestra.Width_Table;
with Interfaces.C;          use Interfaces.C;
with System;

package body Fenestra.Terminals.Keys is

   use Fenestra.Input;

   ESC_Char    : constant Character := Character'Val (27);
   Paste_Start : constant String := ESC_Char & "[200~";
   Paste_End   : constant String := ESC_Char & "[201~";

   Arrow_Pause : constant Duration := 0.025;   --  an arrow with nothing after it for so long was a key
   Esc_Pause   : constant Duration := 0.1;     --  as Next_Event
   Paste_Pause : constant Duration := 1.0;     --  the end of a paste was lost
   Wheel_Pause : constant Duration := 0.15;    --  a touchpad's last single steps

   ------------------------------------------------------------ decoding

   function Clean (S : String) return String is
      R    : Unbounded_String;
      I    : Positive := S'First;
      Next : Positive;
      C    : Code_Point;
   begin
      while I <= S'Last loop
         UTF8.Decode (S, I, C, Next);
         case C is
            when 13 =>
               Append (R, ASCII.LF);
               if Next <= S'Last and then S (Next) = ASCII.LF then
                  Next := Next + 1;
               end if;
            when 10                            => Append (R, ASCII.LF);
            when 9                             => Append (R, "    ");
            when 0 .. 8 | 11 | 12 | 14 .. 31 | 127 .. 159 => null;
            when 16#2028# | 16#2029#           => Append (R, ASCII.LF);
            when others                        => Append (R, UTF8.Encode (C));
         end case;
         I := Next;
      end loop;
      declare
         Breaks : constant Ada.Strings.Maps.Character_Set := Ada.Strings.Maps.To_Set (ASCII.LF);
      begin
         return Ada.Strings.Fixed.Trim (To_String (R), Breaks, Breaks);
      end;
   end Clean;

   --  +1 when an unmodified Up starts at S (At_Byte), -1 for Down, else 0.
   function Arrow (S : String; At_Byte : Positive) return Integer is
     (if At_Byte + 2 <= S'Last and then S (At_Byte) = ESC_Char and then S (At_Byte + 1) in '[' | 'O'
      then (case S (At_Byte + 2) is when 'A' => 1, when 'B' => -1, when others => 0)
      else 0);

   procedure Decode (D : in out Decoder; Quiet : Duration; I : out Input) is
      procedure Drop (N : Natural) is
      begin
         D.Pending := Unbounded_Slice (D.Pending, N + 1, Length (D.Pending));
      end Drop;
   begin
      I := (others => <>);
      if Quiet >= Wheel_Pause then
         D.Wheeling := False;
      end if;
      while Length (D.Pending) > 0 loop
         declare
            P      : constant String := To_String (D.Pending);
            Way    : constant Integer := Arrow (P, P'First);
            Used   : Natural;
            Result : Parse_Result;
         begin
            if P'Length >= Paste_Start'Length
              and then P (P'First .. P'First + Paste_Start'Length - 1) = Paste_Start
            then
               declare
                  From : constant Positive := P'First + Paste_Start'Length;
                  Stop : constant Natural := Ada.Strings.Fixed.Index (P, Paste_End, From);
               begin
                  if Stop > 0 then
                     I := (Kind => Paste, Text => To_Unbounded_String (Clean (P (From .. Stop - 1))), others => <>);
                     Drop (Stop + Paste_End'Length - P'First);
                  elsif Quiet >= Paste_Pause then
                     I := (Kind => Paste, Text => To_Unbounded_String (Clean (P (From .. P'Last))), others => <>);
                     D.Pending := Null_Unbounded_String;
                  end if;
                  return;
               end;
            elsif Way /= 0 then
               declare
                  Steps : Positive := 1;
               begin
                  while Arrow (P, P'First + 3 * Steps) = Way loop
                     Steps := Steps + 1;
                  end loop;
                  if Steps > 1 or else D.Wheeling then
                     I := (Kind => Wheel, Lines => Way * Steps, others => <>);
                     D.Wheeling := True;
                  elsif P'Length > 3 or else Quiet >= Arrow_Pause then
                     I := (Kind => Key_Press, K => (Code => (if Way = 1 then Up else Down), others => <>), others => <>);
                  else
                     return;   --  one arrow just now: is it the first of several?
                  end if;
                  Drop (3 * Steps);
                  return;
               end;
            end if;
            Parse (P, I.K, Used, Result);
            case Result is
               when Parsed =>
                  I.Kind := Key_Press;
                  Drop (Used);
                  return;
               when Unknown =>
                  Drop (Positive'Max (Used, 1));
               when Incomplete =>
                  if Quiet < Esc_Pause then
                     I := (others => <>);
                     return;
                  elsif P (P'First) = ESC_Char then
                     --  A lone Esc; what follows it is read as keys.
                     I := (Kind => Key_Press, K => (Code => Esc, others => <>), others => <>);
                     Drop (1);
                     return;
                  end if;
                  D.Pending := Null_Unbounded_String;
            end case;
         end;
      end loop;
      I := (others => <>);
   end Decode;

   -------------------------------------------------------- the terminal

   type Poll_Fd is record
      Fd              : int;
      Events, Revents : short;
   end record with Convention => C;
   POLLIN : constant short := 1;

   function C_Poll (Fds : System.Address; N : unsigned_long; Timeout : int) return int
     with Import, Convention => C, External_Name => "poll";
   function C_Read (Fd : int; Buf : System.Address; N : size_t) return long
     with Import, Convention => C, External_Name => "read";
   function C_Write (Fd : int; Buf : System.Address; N : size_t) return long
     with Import, Convention => C, External_Name => "write";
   function Ioctl (Fd : int; Request : unsigned_long; Arg : System.Address) return int
     with Import, Convention => C_Variadic_2, External_Name => "ioctl";
   TIOCGWINSZ : constant unsigned_long := 16#5413#;

   type Winsize is record
      Rows, Cols, X_Pixels, Y_Pixels : unsigned_short;
   end record with Convention => C;

   procedure Put (S : String) is
      Written : constant long := C_Write (1, S'Address, S'Length);
      pragma Unreferenced (Written);   --  a mode not set is a mode not had
   begin
      null;
   end Put;

   procedure Enter_With_Paste (T : in out Terminal) is
   begin
      Enter (T, Wheel_Keys => True);
      Put (ESC_Char & "[?2004h");
   end Enter_With_Paste;

   procedure Leave_With_Paste (T : in out Terminal) is
   begin
      if T.Active then
         Put (ESC_Char & "[?2004l");
      end if;
      Leave (T);
   end Leave_With_Paste;

   --  One terminal a program: when a byte last came, and whether the wheel
   --  was turning.
   Last_Byte : Ada.Real_Time.Time := Ada.Real_Time.Clock;
   Wheeling  : Boolean := False;

   procedure Next (T : in out Terminal; Timeout_Ms : Natural; I : out Input) is
      use Ada.Real_Time;
      Until_Time : constant Time := Clock + Milliseconds (Timeout_Ms);
      Buf        : String (1 .. 65_536);
   begin
      loop
         declare
            D : Decoder := (T.Pending, Wheeling);
         begin
            Decode (D, To_Duration (Clock - Last_Byte), I);
            T.Pending := D.Pending;
            Wheeling := D.Wheeling;
            if I.Kind /= None then
               return;
            end if;
         end;
         declare
            W : aliased Winsize := (others => 0);
         begin
            if Ioctl (1, TIOCGWINSZ, W'Address) = 0 and then W.Cols > 0 and then W.Rows > 0 then
               declare
                  New_W : constant Coord := Natural'Min (Natural (W.Cols), Max_Extent);
                  New_H : constant Coord := Natural'Min (Natural (W.Rows), Max_Extent);
               begin
                  if New_W /= T.W or else New_H /= T.H then
                     T.W := New_W;
                     T.H := New_H;
                     I.Kind := Resize;
                     return;
                  end if;
               end;
            end if;
         end;
         exit when Clock >= Until_Time;
         declare
            Left  : constant Natural := Natural (Float'Ceiling (Float (To_Duration (Until_Time - Clock)) * 1000.0));
            P     : aliased Poll_Fd := (0, POLLIN, 0);
            Ready : constant int :=
              C_Poll (P'Address, 1, int (Natural'Min (Left, (if Length (T.Pending) > 0 then 10 else 100))));
            N     : long;
         begin
            if Ready > 0 then
               N := C_Read (0, Buf'Address, Buf'Length);
               if N > 0 then
                  --  After a rest the wheel is no longer turning.
                  if To_Duration (Clock - Last_Byte) >= Wheel_Pause then
                     Wheeling := False;
                  end if;
                  Append (T.Pending, Buf (1 .. Natural (N)));
                  Last_Byte := Clock;
               else
                  delay 0.1;   --  the terminal is gone: no busy loop until the signal comes
               end if;
            end if;
         end;
      end loop;
   end Next;

end Fenestra.Terminals.Keys;
