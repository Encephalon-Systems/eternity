--  Whose turn it is in a conversation: messages sent while she answers wait
--  in line, and a command that erases waits for a yes. In SPARK: proved
--  (tools/prove.sh) that no message is lost, changed or put out of order,
--  that none goes to her while she answers another, and that nothing may be
--  erased but what was asked about and answered with yes.
package Turn_Taking with SPARK_Mode, Pure is

   pragma Assertion_Policy (Pre => Check, Post => Ignore, Ghost => Ignore);

   Max_Message  : constant := 8_000;   --  bytes; a longer text is a file for :read
   Most_Waiting : constant := 100;

   subtype Message_Length is Natural range 0 .. Max_Message;
   type Message is record
      Length : Message_Length := 0;
      Text   : String (1 .. Max_Message) := [others => ' '];
   end record;

   function Text_Of (M : Message) return String is (M.Text (1 .. M.Length));

   subtype Place is Positive range 1 .. Most_Waiting;
   type Message_Array is array (Place) of Message;

   --  What a command would erase.
   type Erasure is (Nothing, This_Conversation, What_She_Remembers);

   type State is record
      Busy     : Boolean := False;       --  she is working out a reply
      Choosing : Boolean := False;       --  the user is choosing a conversation
      Asking   : Erasure := Nothing;     --  the question now open
      Count    : Natural range 0 .. Most_Waiting := 0;
      Waiting  : Message_Array;          --  1 .. Count, the first to go first
   end record;

   --  Whether a message may go to her now.
   function Free (S : State) return Boolean is (not S.Busy and then not S.Choosing and then S.Asking = Nothing);

   --  Waiting places From .. To of S are those of Before, Shift further on.
   function Same (S, Before : State; From : Positive; To : Natural; Shift : Natural := 0) return Boolean is
     (for all I in From .. To => Text_Of (S.Waiting (I)) = Text_Of (Before.Waiting (I + Shift)))
   with Ghost, Pre => To <= Most_Waiting and then Shift <= Most_Waiting - To;

   --  All but the line.
   function Same_Turn (S, Before : State) return Boolean is
     (S.Busy = Before.Busy and then S.Choosing = Before.Choosing and then S.Asking = Before.Asking)
   with Ghost;

   --  Go: it is Msg's turn now. In_Line: it waits, after all the others.
   --  Refused: the line is full, and nothing has changed.
   type Reception is (Go, In_Line, Refused);

   procedure Receive (S : in out State; Msg : String; Result : out Reception)
   with Pre  => Msg'Length in 1 .. Max_Message,
        Post => Same_Turn (S, S'Old)
     and then (Result = Go) = (Free (S'Old) and then S'Old.Count = 0)
     and then (Result = Refused) = (not (Free (S'Old) and then S'Old.Count = 0) and then S'Old.Count = Most_Waiting)
     and then Same (S, S'Old, 1, S'Old.Count)
     and then (if Result = In_Line
               then S.Count = S'Old.Count + 1 and then Text_Of (S.Waiting (S.Count)) = Msg
               else S.Count = S'Old.Count);

   --  The first in line, when it is its turn; the others move up.
   procedure Next (S : in out State; Msg : out Message; Got : out Boolean)
   with Post => Same_Turn (S, S'Old)
     and then Got = (Free (S'Old) and then S'Old.Count > 0)
     and then (if Got
               then S.Count = S'Old.Count - 1 and then Text_Of (Msg) = Text_Of (S'Old.Waiting (1))
                 and then Same (S, S'Old, 1, S.Count, Shift => 1)
               else S.Count = S'Old.Count and then Same (S, S'Old, 1, S.Count));

   --  The last in line, back to the user.
   procedure Take_Back (S : in out State; Msg : out Message; Got : out Boolean)
   with Post => Same_Turn (S, S'Old)
     and then Got = (S'Old.Count > 0)
     and then (if Got
               then S.Count = S'Old.Count - 1 and then Text_Of (Msg) = Text_Of (S'Old.Waiting (S'Old.Count))
               else S.Count = S'Old.Count)
     and then Same (S, S'Old, 1, S.Count);

   --  Ask before erasing What.
   procedure Ask (S : in out State; What : Erasure)
   with Post => S.Asking = What and then S.Busy = S'Old.Busy and then S.Choosing = S'Old.Choosing
     and then S.Count = S'Old.Count and then Same (S, S'Old, 1, S.Count);

   --  The user's answer. Allowed is what may now be erased.
   procedure Answer (S : in out State; Yes : Boolean; Allowed : out Erasure)
   with Post => Allowed = (if Yes then S'Old.Asking else Nothing)
     and then S.Asking = Nothing and then S.Busy = S'Old.Busy and then S.Choosing = S'Old.Choosing
     and then S.Count = S'Old.Count and then Same (S, S'Old, 1, S.Count);

end Turn_Taking;
