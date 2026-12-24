--  Aeterna's voice from the command line, for tests and for listening:
--     aeterna_say DICTIONARY OUT.wav TEXT...
--  writes TEXT as speech to OUT.wav;
--     aeterna_say DICTIONARY --phonemes WORD...
--  prints each word's phonemes (the dictionary's, or the spelling rules').
with Ada.Command_Line; use Ada.Command_Line;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO; use Ada.Text_IO;
with Voice;
with Voice.Words;

procedure Aeterna_Say is
   Ok : Boolean;
begin
   if Argument_Count < 3 then
      Put_Line ("usage: aeterna_say DICTIONARY OUT.wav TEXT...  |  aeterna_say DICTIONARY --phonemes WORD...");
      Set_Exit_Status (2);
      return;
   end if;
   Voice.Start (Argument (1), Ok);
   if not Ok then
      Put_Line ("cannot read the dictionary " & Argument (1));
      Set_Exit_Status (1);
      return;
   end if;
   if Argument (2) = "--phonemes" then
      for I in 3 .. Argument_Count loop
         Put_Line (Argument (I) & ": " & Voice.Words.Pronounce (Argument (I)));
      end loop;
      return;
   end if;
   declare
      Text : Unbounded_String;
   begin
      for I in 3 .. Argument_Count loop
         Append (Text, (if I > 3 then " " else "") & Argument (I));
      end loop;
      Voice.Write_Wav (To_String (Text), Argument (2));
   end;
end Aeterna_Say;
