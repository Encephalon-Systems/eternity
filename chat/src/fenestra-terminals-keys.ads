--  The terminal's input for a program with a text box: keys as Fenestra
--  reads them, and two things Next_Event cannot tell from keys: pasted text,
--  which comes whole (its line breaks are not Enter), and the mouse wheel,
--  apart from the Up and Down keys.
--
--  Paste: xterm's bracketed paste mode (2004); in a terminal without it a
--  paste is typing, as before. Wheel: with Wheel_Keys the terminal sends
--  Up or Down several times at once for a notch. A hand cannot: arrows that
--  come together are the wheel, one alone is the key. A terminal that sends
--  one arrow a notch cannot be told from the key; Page Up and Page Down
--  scroll everywhere.
--
--  Kept here, not in Fenestra: a child package, so it reads into the
--  Terminal's own buffer. Do not mix Next with Next_Event.
with Ada.Strings.Unbounded;

package Fenestra.Terminals.Keys is

   type Input_Kind is (None, Key_Press, Paste, Wheel, Resize);

   type Input is record
      Kind  : Input_Kind := None;
      K     : Fenestra.Input.Key;                            --  Key_Press
      Text  : Ada.Strings.Unbounded.Unbounded_String;        --  Paste: see Clean
      Lines : Integer := 0;                                  --  Wheel: back (up) is positive
   end record;

   --  As Enter with Wheel_Keys and Leave, with paste mode on between them.
   procedure Enter_With_Paste (T : in out Terminal);
   procedure Leave_With_Paste (T : in out Terminal);

   --  The next input, waiting up to Timeout_Ms; None if nothing came.
   procedure Next (T : in out Terminal; Timeout_Ms : Natural; I : out Input);

   ------------------------------------------- pure, tested without a terminal

   type Decoder is record
      Pending  : Ada.Strings.Unbounded.Unbounded_String;     --  read, not yet used
      Wheeling : Boolean := False;                           --  the wheel moved just now
   end record;

   --  The first input in D.Pending, taken from it. None: more is needed.
   --  Quiet is how long nothing has come since its last byte.
   procedure Decode (D : in out Decoder; Quiet : Duration; I : out Input);

   --  Pasted text made fit to keep: line breaks as LF, tabs as spaces, no
   --  other control character (an escape sequence cannot reach the screen),
   --  valid UTF-8, no line break at either end.
   function Clean (S : String) return String;

end Fenestra.Terminals.Keys;
