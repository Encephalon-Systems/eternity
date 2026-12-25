--  Replacing a file so that a crash leaves the old one or the new one,
--  whole, under its name: never neither, and never half of one.
with Ada.Streams.Stream_IO;

package Safe_Files is

   --  Tmp, written and closed, becomes Path in one step (rename(2)),
   --  replacing any file there. With Durable, Tmp reaches the disk before
   --  the step and the step itself before the return, so a power cut is
   --  covered as well as a crash of the program. Use_Error when it cannot be
   --  done; Path is then as it was.
   procedure Replace (Tmp, Path : String; Durable : Boolean := True);

   --  Close and remove a file that was being written, whatever state it is in.
   procedure Drop (F : in out Ada.Streams.Stream_IO.File_Type; Tmp : String);

end Safe_Files;
