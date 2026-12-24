package body Voice.Phonemes is

   procedure Parse (Text : String; Ph : out Phoneme; Ok : out Boolean) is
      Last : Natural := Text'Last;
   begin
      Ph := Sil;
      Ok := False;
      while Last >= Text'First and then Text (Last) in '0' .. '9' loop
         Last := Last - 1;
      end loop;
      if Last < Text'First then
         return;
      end if;
      Ph := Phoneme'Value (Text (Text'First .. Last));
      Ok := Ph /= Sil;
   exception
      when Constraint_Error =>
         Ph := Sil;
         Ok := False;
   end Parse;

end Voice.Phonemes;
