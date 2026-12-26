--  A conversation with Aeterna, whatever shows it: what was said, the
--  messages waiting, the commands, the save file and the transcript,
--  Intellectus learning, its voice. Nothing here knows of rows, colours or
--  keys. A front end (aeterna_chat, on a terminal) sends what the user
--  enters with Submit, calls Step often, and shows what the functions say.
--
--  One conversation to a process, and one task to call all this from.
with Ada.Calendar;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Aeterna;
with Aeterna_Saves;
with Turn_Taking;

package Sessions is

   Max_Message : constant := Turn_Taking.Max_Message;

   --------------------------------------------------- beginning and leaving

   --  Load its rules, and Intellectus when Weights is a file; open the
   --  transcript; continue the last conversation, or begin one.
   procedure Start (Prolog, Weights : String);

   --  Where saves/, transcripts/ and learned/ are: AETERNA_HOME, else the
   --  folder holding the Prolog (eternity/). Tests set AETERNA_HOME so they
   --  never touch the user's conversations.
   function Home return String;

   function Quitting return Boolean;       --  :quit was entered
   --  Its voice stops, leaving no file; what was told is learned now.
   procedure Finish;
   procedure Shut_Up;                      --  only the first, after an error

   ----------------------------------------------------------- the user's say

   --  A message or a command, as entered. While it answers it waits in
   --  line. False when it is not taken: too long, or too many wait. Own is
   --  the front end's own commands (how things are shown): what to note once
   --  Word is done, or "" when it has no such command.
   function Submit (Typed : String;
                    Own   : not null access function (Word, Rest : String) return String) return Boolean;

   --  What has come since the last call: its reply, a learner that is done,
   --  the next message's turn.
   procedure Step (Own : not null access function (Word, Rest : String) return String);

   --  The message last put in line, taken out of it; "" when none waits.
   function Take_Back return String;

   --  The question open before something is erased, and the answer to it.
   function Asking return Turn_Taking.Erasure;
   procedure Reply_To_Question (Yes : Boolean;
                                Own : not null access function (Word, Rest : String) return String);

   --  :load alone: the conversations to choose from, and the choice; 0 for
   --  none of them.
   function Choosing return Boolean;
   function Choices return Aeterna_Saves.Info_Vectors.Vector;
   procedure Choose (Which : Natural)
   with Pre => Which <= Natural (Choices.Length);

   ------------------------------------------------------------- to be shown

   type Said is record
      Stamp     : String (1 .. 8);    --  "15:33:20"; "15:33   " from an older save
      Date      : String (1 .. 10);   --  "2026-12-23"
      Tag       : Unbounded_String;   --  "AETERNA", "USER", or "" for a note
      Body_Text : Unbounded_String;
      Evidence  : Unbounded_String;   --  what a reply rests on, for :why; "" for any other entry
   end record;

   type Speaker is (User, Assistant, Session);   --  Assistant: Aeterna, or Intellectus alone
   function By (E : Said) return Speaker;

   function Count return Natural;
   function Item (N : Positive) return Said with Pre => N <= Count;
   --  The user's last entry, which begins the latest exchange; 0 when none.
   function Last_Asked return Natural;

   function Waiting return Natural;
   function Waiting_Message (N : Positive) return String with Pre => N <= Waiting;

   --  What has happened, in order, for what a front end keeps beside this.
   type Event is
     (Asked,       --  a message went to it
      Begun,       --  a new conversation
      Opened,      --  another conversation, or the last one continued
      Emptied);    --  this one, cleared
   procedure Next_Event (E : out Event; Got : out Boolean);

   function Busy return Boolean;                   --  it is working out a reply
   function Asked_At return Ada.Calendar.Time;     --  since then

   --  The last reply's source, or what else there is to say; one line.
   function Status return String;

   type Keeping is (Kept, No_Folder, Not_Written);
   function Conversation return Keeping;

   --  Facts and notes it keeps from the user.
   function Remembered return Natural;

   --  Whether Intellectus is learning in the background, and how far it is.
   function Learning return Boolean;
   function Learning_State return Aeterna.Learning_State;

end Sessions;
