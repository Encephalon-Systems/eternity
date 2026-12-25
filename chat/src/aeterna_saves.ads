--  Aeterna's save files: a conversation and what she remembers, kept
--  across sessions, in eternity/saves/<name>.aeterna.
--
--  The format, version 1: UTF-8 text, one record per line, fields
--  separated by a TAB. In a field a backslash, TAB, newline and carriage
--  return are written \\ \t \n \r. The first line names the format; a file
--  whose first line is anything else is not read.
--
--     aeterna-save<TAB>1<TAB>sealed
--     created<TAB>2026-12-23 15:33
--     updated<TAB>2026-12-23 16:02:41.250   (to the minute in older saves)
--     memory<TAB>user-name<TAB>Joey          a name given as "My name is …"
--     conversation<TAB>user-name<TAB>Joey    a name given in an introduction
--     memory<TAB>fact<TAB>user<TAB>named:dog<TAB>Rex<TAB>Your dog is called Rex.
--                                    a fact the user told her (aeterna_memory.pl):
--                                    subject, relation, value, entry
--     entry<TAB>2026-12-23<TAB>15:33:20<TAB>USER<TAB>What is my name?
--     entry<TAB>2026-12-23<TAB>15:33:21<TAB>AETERNA<TAB>You're Joey.<TAB>Source: ...
--                                    a last field, when there is one: what
--                                    the reply rests on
--     entry<TAB>2026-12-23<TAB>15:34:02<TAB><TAB>a note of the session
--     sum<TAB>9f86d081...                    the SHA-256 of every byte above
--
--  A sealed file whose sum does not match is damaged, and is not read. Saves
--  made before 26 December 2026 have neither the word "sealed" nor a sum:
--  they are read as they are, and sealed when next written. (To change a save
--  by hand, take both out.)
--
--  Records of a kind this version does not know are skipped, so a later
--  version can add some. A file is written whole to <name>.aeterna.tmp,
--  which then takes the old one's place in one step (Safe_Files), so after
--  a crash the old file or the new one is there, whole. At most Max_Entries
--  entries are kept: the oldest go first.
with Ada.Containers.Vectors;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;

package Aeterna_Saves is

   Magic       : constant String := "aeterna-save";
   Version     : constant := 1;
   Extension   : constant String := ".aeterna";
   Max_Entries : constant := 5_000;

   type Saved_Entry is record
      Date  : Unbounded_String;   --  "2026-12-23"
      Stamp : Unbounded_String;   --  "15:33:20"; "15:33" in older saves
      Tag   : Unbounded_String;   --  "USER", "AETERNA", or "" for a note
      Text  : Unbounded_String;
      Source : Unbounded_String;  --  what a reply rests on (Aeterna.Last_Evidence), or ""
   end record;
   package Entry_Vectors is new Ada.Containers.Vectors (Positive, Saved_Entry);

   --  A fact the user told her: subject, relation, value, entry.
   type Saved_Fact is record
      Subject, Relation, Value, Said : Unbounded_String;
   end record;
   package Fact_Vectors is new Ada.Containers.Vectors (Positive, Saved_Fact);

   type Save_Data is record
      Created     : Unbounded_String;
      Updated     : Unbounded_String;
      Memory_Name : Unbounded_String;   --  "" when none
      Intro_Name  : Unbounded_String;
      Facts       : Fact_Vectors.Vector;
      Entries     : Entry_Vectors.Vector;
   end record;

   Bad_Save : exception;

   --  Write Data to Path atomically. Keeps the newest Max_Entries entries.
   --  When it cannot, it raises, and the file at Path is as it was.
   procedure Write (Path : String; Data : Save_Data);

   --  Read Path. Bad_Save, and nothing else, when it is not a save file of
   --  this format, is damaged, or cannot be read.
   function Read (Path : String) return Save_Data;

   --  A save file, for choosing one.
   type Save_Info is record
      Name    : Unbounded_String;   --  the file name without the extension
      Path    : Unbounded_String;
      Updated : Unbounded_String;
      Turns   : Natural := 0;       --  entries said by the user
      User    : Unbounded_String;   --  the name she remembers, or ""
   end record;
   package Info_Vectors is new Ada.Containers.Vectors (Positive, Save_Info);

   --  The save files in Dir, the most recently updated first. Files that are
   --  not save files are left out. A save an older version's crash left
   --  under its temporary name is given its own name back first.
   function List (Dir : String) return Info_Vectors.Vector;

   --  The same, and the names of the *.aeterna files that could not be read.
   package Name_Vectors is new Ada.Containers.Vectors (Positive, Unbounded_String);
   procedure List (Dir : String; Result : out Info_Vectors.Vector; Unreadable : out Name_Vectors.Vector);

   --  A file name from what the user typed: letters, digits, '-' and '_'
   --  kept, spaces made '-', anything else dropped; "" when nothing is left.
   function Clean_Name (S : String) return String;

end Aeterna_Saves;
