--  Replacing a file so that a crash leaves the old one or the new one,
--  whole, under its name: never neither, and never half of one.
package Safe_Files is

   --  Tmp, written and closed, becomes Path in one step (rename(2)),
   --  replacing any file there. With Durable, Tmp reaches the disk before
   --  the step and the step itself before the return, so a power cut is
   --  covered as well as a crash of the program. Use_Error when it cannot be
   --  done; Path is then as it was.
   procedure Replace (Tmp, Path : String; Durable : Boolean := True);

end Safe_Files;
