--  The commands a front end offers when a line starts with a colon; what
--  they do is Sessions' or the front end's own (its Own function). Args: ""
--  (none), " [x]" (optional), " <x>" (needed).
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Command_List is

   type Command_Info is record
      Name, Args, What : Unbounded_String;
   end record;

   type Command_Array is array (Positive range <>) of Command_Info;

   Commands : constant Command_Array;

private
   function "+" (S : String) return Unbounded_String renames To_Unbounded_String;

   Commands : constant Command_Array :=
     [(+":load",   +" [name]", +"choose a saved conversation to continue; with a name, load that one"),
      (+":save",   +" <name>", +"keep this conversation under a name of your own"),
      (+":new",    +"",        +"start a new conversation (Aeterna still remembers what you told it)"),
      (+":clear",  +"",        +"empty this conversation, on screen and in its save file"),
      (+":forget", +"",        +"forget what Aeterna remembers about you"),
      (+":voice",  +" [on|off]", +"turn Aeterna's voice on or off"),
      (+":rules",  +" [on|off]", +"off: Intellectus answers alone, unchecked (passage || question to give it a passage)"),
      (+":read",   +" <file>", +"read a text file for Aeterna to keep and answer from"),
      (+":learn",  +" [fact|file]", +"let Intellectus learn what you told Aeterna now, with a bar until it is done (it also learns when you leave); with a fact, teach it first"),
      (+":why",    +" [n]",    +"show what Aeterna's last reply rests on; :why 2 for the reply before it"),
      (+":fold",   +" [on|off]", +"shorten long entries but the latest exchange to two lines each"),
      (+":time",   +" [form]", +"times in the transcript: minutes, seconds, date or off"),
      (+":hardware", +" [on|off]", +"show or hide the hardware panel"),
      (+":quit",   +"",        +"leave; every conversation is saved as you go")];

end Command_List;
