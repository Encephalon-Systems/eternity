--  A text file as prose for Aeterna's notes (:read, :learn).
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Prose_Files is

   --  At most this many bytes of a file are read.
   Max_Read : constant := 262_144;

   function Path_Of (Name : String) return String;   --  "~/" is the home folder
   function Is_Text_File (Name : String) return Boolean;   --  an ordinary file, by that name

   --  Each line's Markdown marks (headings, quotes, list bullets, emphasis)
   --  go; a paragraph, heading or list item that does not end a sentence
   --  gets a full stop, so it is a sentence of its own. Problem is "" when
   --  the text was read; a NUL byte means it is not text. Left_Out is "",
   --  or for a file longer than Max_Read a sentence saying how much of it
   --  was read (it is cut after a whole sentence or line where there is one).
   procedure Read (Name : String; Prose, Problem, Left_Out : out Unbounded_String);

end Prose_Files;
