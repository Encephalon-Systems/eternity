--  Talk to Aeterna, the Eternity Edition's assistant: her rules in Prolog
--  (eternity/prolog), which decide and word every reply, and Intellectus,
--  which reads her questions (see package Aeterna). The status line says
--  where each reply came from.
--
--     aeterna_chat <eternity/prolog> [intellectus.bin]   (tools/chat.sh finds both)
--
--  Enter sends, and while she is answering, puts the message in line; Up
--  brings back earlier messages; Page Up/Down and the mouse wheel scroll; a
--  line starting with ":" is a command (typing the colon lists them). Esc
--  steps back: it closes the list, clears the text, takes back a waiting
--  message, and quits when pressed twice with nothing left. Ctrl+C quits.
with Ada.Calendar;          use Ada.Calendar;
with Ada.Containers.Vectors;
with Ada.Directories;
with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fenestra;              use Fenestra;
with Fenestra.Buffers;      use Fenestra.Buffers;
with Fenestra.Geometry;     use Fenestra.Geometry;
with Fenestra.Input;        use Fenestra.Input;
with Fenestra.Layout;       use Fenestra.Layout;
with Fenestra.Terminals;    use Fenestra.Terminals;
with Fenestra.Terminals.Keys;
with Fenestra.Texts;        use Fenestra.Texts;
with Fenestra.UTF8;
with Fenestra.Widgets;      use Fenestra.Widgets;
with Fenestra.Width_Table;  use Fenestra.Width_Table;
with Aeterna;
with Hardware;
with Transcript_Markdown;
with Aeterna_Saves;
with Intellectus.Network;
with Ada.Exceptions;
with Voice;
with Prose_Files;
with Save_Locks;
with Stamps;
with Entry_Layout;

procedure Aeterna_Chat is
   package Keys renames Fenestra.Terminals.Keys;
   use all type Keys.Input_Kind;

   --  An institutional palette: navy bands, slate rules, labels in small
   --  capitals. The user's text keeps the terminal's own colour; her replies
   --  are a faint yellow, to tell the two apart (made for a dark background).
   Navy   : constant Color := Rgb (24, 40, 68);
   Slate  : constant Color := Rgb (96, 112, 136);
   Paper  : constant Color := Rgb (236, 238, 242);
   Band   : constant Style := (Fg => Paper, Bg => Navy, others => <>);
   Band_B : constant Style := (Fg => Paper, Bg => Navy, Bold => True, others => <>);
   Rule   : constant Style := (Fg => Slate, others => <>);
   Muted  : constant Style := (Fg => Slate, others => <>);
   You    : constant Style := (Fg => Slate, Bold => True, others => <>);
   Them   : constant Style := (Fg => Rgb (70, 110, 160), Bold => True, others => <>);
   Speech : constant Style := (Fg => Rgb (232, 222, 170), others => <>);   --  her replies: a faint yellow
   Label_Width : constant := 9;   --  "AETERNA" and "USER", padded to one column

   T        : Terminal;
   --  The record, kept as entries and wrapped to the window on every draw,
   --  so a long entry continues under its text, not under the time.
   type Entry_Line is record
      Stamp      : String (1 .. 8);    --  "15:33:20"; "15:33   " from an older save
      Date       : String (1 .. 10);   --  "2026-12-23", for the save file
      Tag        : Unbounded_String;   --  "AETERNA", "USER", or "" for a note
      Tag_Style  : Style;
      Body_Text  : Unbounded_String;
      Body_Style : Style;
      Evidence   : Unbounded_String;   --  what a reply rests on, for :why; "" for any other entry
   end record;
   package Entry_Vectors is new Ada.Containers.Vectors (Positive, Entry_Line);
   Record_Log : Entry_Vectors.Vector;
   Field    : Text_Input;
   Field_Top : Positive := 1;       --  the first of its rows shown
   Max_Rows    : constant := 5;     --  the most rows the entry box takes
   Max_Message : constant := 8_000; --  bytes; a longer text is a file for :read
   --  What was entered, the newest last, for Up. Recalled counts back from
   --  the newest; 0 is what was being typed, kept in Draft meanwhile.
   package Text_Vectors is new Ada.Containers.Vectors (Positive, Unbounded_String);
   History  : Text_Vectors.Vector;
   Recalled : Natural := 0;
   Draft    : Unbounded_String;
   --  Entered while she was answering; each is sent when its turn comes.
   Waiting  : Text_Vectors.Vector;
   --  A command that erases, until the user says yes.
   Asking_For : Unbounded_String;   --  ":clear", ":forget" or ""
   --  Said on the status line until Notice_Until. Leaving: the notice is
   --  that Esc, pressed again, quits.
   Notice       : Unbounded_String;
   Notice_Until : Time := Clock;
   Leaving      : Boolean := False;
   Back     : Natural := 0;   --  lines scrolled back from the newest
   Page     : Positive := 5;  --  the transcript's height at the last draw
   Quit     : Boolean := False;
   I        : Keys.Input;
   Previous : Unbounded_String;
   Misses   : Natural := 0;   --  questions she has admitted not knowing
   Status   : Unbounded_String := To_Unbounded_String ("Loading…");
   Busy     : Boolean := False;   --  a reply is being worked out
   --  While a command runs, its notes are gathered here and written to the
   --  Markdown transcript as one code block (Flush_Command) rather than as
   --  blockquotes.
   Capturing     : Boolean := False;
   Captured      : Unbounded_String;
   Capture_Stamp : String (1 .. 5) := [others => ' '];
   --  The commands, for the list that opens when a line
   --  starts with a colon. Args: "" (none), " [x]" (optional), " <x>" (needed).
   type Command_Info is record
      Name, Args, What : Unbounded_String;
   end record;
   function "+" (S : String) return Unbounded_String renames To_Unbounded_String;
   Commands : constant array (Positive range <>) of Command_Info :=
     [(+":load",   +" [name]", +"choose a saved conversation to continue; with a name, load that one"),
      (+":save",   +" <name>", +"keep this conversation under a name of your own"),
      (+":new",    +"",        +"start a new conversation (she still remembers what you told her)"),
      (+":clear",  +"",        +"empty this conversation, on screen and in its save file"),
      (+":forget", +"",        +"forget what she remembers about you"),
      (+":voice",  +" [on|off]", +"turn her voice on or off"),
      (+":rules",  +" [on|off]", +"off: Intellectus answers alone, unchecked (passage || question to give it a passage)"),
      (+":read",   +" <file>", +"read a text file for her to keep and answer from"),
      (+":learn",  +" [fact|file]", +"let Intellectus learn what you told her now, with a bar until it is done (it also learns when you leave); with a fact, teach it first"),
      (+":why",    +" [n]",    +"show what her last reply rests on; :why 2 for the reply before it"),
      (+":fold",   +" [on|off]", +"shorten long entries but the latest exchange to two lines each"),
      (+":time",   +" [form]", +"times in the transcript: minutes, seconds, date or off"),
      (+":quit",   +"",        +"leave; every conversation is saved as you go")];
   type Index_Array is array (Positive range <>) of Positive;
   --  Her voice speaks each reply while this is set (:voice).
   Voice_On : Boolean := False;
   --  How the transcript is shown (:fold, :time); for this session only.
   Folded : Boolean := False;
   type Time_Form is (Off, Minutes, Seconds, Date);
   Times  : Time_Form := Minutes;
   Suggested   : Positive := 1;                 --  the highlighted command
   Hidden_For  : Unbounded_String;              --  Esc closed the list for this text
   --  The picker :load opens: the save files, newest first.
   Picking : Boolean := False;
   Choices : Aeterna_Saves.Info_Vectors.Vector;
   Weights_Problem : Unbounded_String;   --  why Intellectus was not loaded, or ""
   Bad_Files : Aeterna_Saves.Name_Vectors.Vector;   --  saves that could not be read, not yet told
   No_Saves, No_Transcript : Unbounded_String;      --  why there are none, or ""
   Saved   : Aeterna_Saves.Info_Vectors.Vector;     --  at the start, the newest first
   Chosen  : Positive := 1;
   Asked_At : Time;               --  when it was asked

   --  The reply is worked out by Replier while the main loop keeps drawing
   --  (the progress bar, scrolling, typing ahead). Only Replier touches the
   --  model and the Prolog engine while Busy; Enter waits for it.
   type Outcome_Data is record
      R     : Aeterna.Response;
      Error : Unbounded_String;   --  what went wrong inside, or ""
   end record;

   protected Outcome is
      procedure Put (D : Outcome_Data);
      procedure Take (D : out Outcome_Data; Got : out Boolean);
   private
      Data  : Outcome_Data;
      Ready : Boolean := False;
   end Outcome;

   protected body Outcome is
      procedure Put (D : Outcome_Data) is
      begin
         Data := D;
         Ready := True;
      end Put;
      procedure Take (D : out Outcome_Data; Got : out Boolean) is
      begin
         Got := Ready;
         if Ready then
            D := Data;
            Ready := False;
         end if;
      end Take;
   end Outcome;

   task Replier with Storage_Size => 512 * 1024 * 1024 is
      entry Ask (Msg, Prev : String);
   end Replier;

   task body Replier is
      Msg, Prev : Unbounded_String;
   begin
      loop
         select
            accept Ask (Msg : String; Prev : String) do
               Replier.Msg := To_Unbounded_String (Msg);
               Replier.Prev := To_Unbounded_String (Prev);
            end Ask;
         or
            terminate;
         end select;
         declare
            D : Outcome_Data;
         begin
            D.R := Aeterna.Converse (To_String (Msg), To_String (Prev), Misses);
            Outcome.Put (D);
         exception
            when E : others =>
               D.R := (Aeterna.Silent, Null_Unbounded_String);
               D.Error := To_Unbounded_String
                 (if Ada.Exceptions.Exception_Message (E)'Length > 0 then Ada.Exceptions.Exception_Message (E)
                  else Ada.Exceptions.Exception_Name (E));
               Outcome.Put (D);
         end;
      end loop;
   end Replier;

   --  At most the first N characters: a save's time to the minute.
   function Head (S : Unbounded_String; N : Positive) return String is
     (Slice (S, 1, Natural'Min (N, Length (S))));

   function Trimmed (N : Natural) return String is
      S : constant String := Natural'Image (N);
   begin
      return S (S'First + 1 .. S'Last);
   end Trimmed;

   function Fixed (X : Float) return String is
      N : constant Integer := Integer (X * 100.0);
      A : constant Natural := abs N;
      F : constant String := Natural'Image (A mod 100);
   begin
      return (if N < 0 then "-" else "") & Natural'Image (A / 100) (2 .. Natural'Image (A / 100)'Last)
        & "." & (if A mod 100 < 10 then "0" & F (2 .. F'Last) else F (2 .. F'Last));
   end Fixed;

   function Clock_Time return String is (Stamps.Exact_Time (Clock) (1 .. 5));   --  "23:05"

   function Upper (S : String) return String is
      R : String := S;
   begin
      for C of R loop
         if C in 'a' .. 'z' then
            C := Character'Val (Character'Pos (C) - 32);
         end if;
      end loop;
      return R;
   end Upper;

   --  The save file this conversation goes to (eternity/saves/<name>.aeterna),
   --  written after every entry. "" when saving is off.
   Saves_Dir    : Unbounded_String;
   Save_Path    : Unbounded_String;
   Save_Created : Unbounded_String;
   Save_Failed  : Boolean := False;
   --  What she remembers of the user, read from Prolog only when it is free
   --  (not while Replier works) and kept here for the file.
   Known_Memory, Known_Intro : Unbounded_String;
   Known_Facts : Aeterna.Fact_Lists.Vector;   --  as Known_Memory: read while she is not busy

   --  The command being captured, written as a code block.
   procedure Flush_Command is
   begin
      if Capturing then
         Capturing := False;
         Transcript_Markdown.Add_Code (Capture_Stamp, To_String (Captured));
         Captured := Null_Unbounded_String;
      end if;
   end Flush_Command;

   --  Where saves/ and transcripts/ go: AETERNA_HOME, else the folder
   --  holding the Prolog (eternity/). Tests set AETERNA_HOME so they never
   --  touch the user's conversations.
   function Home return String is
     (Ada.Environment_Variables.Value
        ("AETERNA_HOME", Ada.Directories.Containing_Directory (Ada.Directories.Full_Name (Argument (1)))));

   procedure Save_Now is
      Data : Aeterna_Saves.Save_Data;
   begin
      if Length (Save_Path) = 0 then
         return;
      end if;
      if not Busy then
         Known_Memory := To_Unbounded_String (Aeterna.User_Name (Aeterna.Memory));
         Known_Intro := To_Unbounded_String (Aeterna.User_Name (Aeterna.Intro));
         Known_Facts := Aeterna.Facts;
      end if;
      Data.Created := Save_Created;
      Data.Updated := To_Unbounded_String (Stamps.Precise (Clock));
      Data.Memory_Name := Known_Memory;
      Data.Intro_Name := Known_Intro;
      for F of Known_Facts loop
         Data.Facts.Append (Aeterna_Saves.Saved_Fact'(F.Subject, F.Relation, F.Value, F.Said));
      end loop;
      for E of Record_Log loop
         Data.Entries.Append (Aeterna_Saves.Saved_Entry'(To_Unbounded_String (E.Date),
                              To_Unbounded_String (Ada.Strings.Fixed.Trim (E.Stamp, Ada.Strings.Right)),
                              E.Tag, E.Body_Text, E.Evidence));
      end loop;
      Aeterna_Saves.Write (To_String (Save_Path), Data);
      Save_Failed := False;
   exception
      when others =>
         Save_Failed := True;   --  shown in the status band; the chat goes on
   end Save_Now;

   procedure Note (What : String);

   --  Said once when the transcript cannot be written, and again if that
   --  comes back after it could.
   Transcript_Told : Boolean := False;
   procedure Tell_Transcript is
   begin
      if not Transcript_Markdown.Failing then
         Transcript_Told := False;
      elsif not Transcript_Told then
         Transcript_Told := True;
         Note ("The Markdown transcript could not be written. What it held before is unharmed, "
               & "and the whole of it is tried again at every entry.");
      end if;
   end Tell_Transcript;

   --  One entry of the record: "23:05  AETERNA  text".
   procedure Say (Who : String; Who_Style : Style; What : String; What_Style : Style := Plain;
                  Evidence : String := "") is
      Now : constant Time := Clock;
   begin
      Record_Log.Append (Entry_Line'(Stamps.Exact_Time (Now), Stamps.Iso_Date (Now), To_Unbounded_String (Upper (Who)), Who_Style,
                          To_Unbounded_String (What), What_Style, To_Unbounded_String (Evidence)));
      Flush_Command;
      Transcript_Markdown.Add (Who, Stamps.Exact_Time (Now) (1 .. 5), What);
      Save_Now;
      Tell_Transcript;
   end Say;

   --  A line of the record that no one said: the session's own notes.
   procedure Note (What : String) is
      Now : constant Time := Clock;
   begin
      Record_Log.Append (Entry_Line'(Stamps.Exact_Time (Now), Stamps.Iso_Date (Now), Null_Unbounded_String, Muted,
                          To_Unbounded_String (What), Muted, Null_Unbounded_String));
      if Capturing then
         if Length (Captured) > 0 then
            Append (Captured, ASCII.LF);
         end if;
         Append (Captured, What);
      else
         Transcript_Markdown.Add ("", Stamps.Exact_Time (Now) (1 .. 5), What);
      end if;
      Save_Now;
      Tell_Transcript;
   end Note;

   --  The user's last entry, which begins the latest exchange; 0 when none.
   function Last_Asked return Natural is
   begin
      for I in reverse Record_Log.First_Index .. Record_Log.Last_Index loop
         if To_String (Record_Log (I).Tag) = "USER" then
            return I;
         end if;
      end loop;
      return 0;
   end Last_Asked;

   --  The record as lines Width columns wide: " 23:05  AETERNA  " and then
   --  the text, word-wrapped with a hanging indent.
   --  The messages in line come last, in the colour of a note.
   function Rendered (Width : Natural; From : Positive := 1) return Text is
      function Shown (E : Entry_Line) return String is
        (case Times is
            when Off     => " ",
            when Minutes => " " & E.Stamp (1 .. 5) & "  ",
            when Seconds => " " & E.Stamp & "  ",
            when Date    => " " & E.Date & " " & E.Stamp (1 .. 5) & "  ");
      Indent : constant Natural :=
        (case Times is when Off => 1, when Minutes => 8, when Seconds => 11, when Date => 19) + Label_Width;
      --  Folded, an entry before the latest exchange is cut to its first
      --  two lines, the second saying how many more there are.
      Latest : constant Natural := (if Folded then Last_Asked else 0);
      Room   : constant Natural := (if Width > Indent + 10 then Width - Indent else 10);
      Result : Text;
      Said   : constant Natural := Record_Log.Last_Index;
      In_Line : constant String := "waiting";
   begin
      for Index in From .. Said + Waiting.Last_Index loop
         declare
            E     : constant Entry_Line :=
              (if Index <= Said then Record_Log (Index)
               else (Stamp => [others => ' '], Date => [others => ' '], Tag => +In_Line, Tag_Style => Muted,
                     Body_Text => Waiting (Index - Said), Body_Style => Muted, Evidence => <>));
            Tag   : constant String := To_String (E.Tag);
            Pad   : constant String (1 .. Natural'Max (1, Label_Width - Tag'Length)) := [others => ' '];
            Words : constant String := To_String (E.Body_Text);
            L     : Line := To_Line (Shown (E), Muted);
            Used  : Natural := 0;
            First : Positive := Words'First;
            Start : constant Natural := Natural (Result.Length);
            procedure Put_Word (W : String) is
               N : constant Natural := Fenestra.Texts.Width (To_Line (W));
            begin
               if Used > 0 and then Used + 1 + N > Room then
                  Result.Append (L);
                  L := To_Line (String'(1 .. Indent => ' '));
                  Used := 0;
               end if;
               Append (L, Raw ((if Used > 0 then " " else "") & W, E.Body_Style));
               Used := Used + (if Used > 0 then 1 else 0) + N;
            end Put_Word;
         begin
            Append (L, Raw (Tag & Pad, E.Tag_Style));
            for I in Words'Range loop
               if Words (I) in ' ' | ASCII.LF then
                  if I > First then
                     Put_Word (Words (First .. I - 1));
                  end if;
                  First := I + 1;
                  --  A line break in the text starts a new (indented) line.
                  if Words (I) = ASCII.LF and then Used > 0 then
                     Result.Append (L);
                     L := To_Line (String'(1 .. Indent => ' '));
                     Used := 0;
                  end if;
               end if;
            end loop;
            if First <= Words'Last then
               Put_Word (Words (First .. Words'Last));
            end if;
            Result.Append (L);
            if Index < Latest and then Natural (Result.Length) - Start > 3 then
               declare
                  More : constant Natural := Natural (Result.Length) - Start - 1;
               begin
                  Result.Set_Length (Ada.Containers.Count_Type (Start + 1));
                  Result.Append (To_Line (String'(1 .. Indent => ' ') & "… " & Trimmed (More)
                                          & " more lines (:fold off)", Muted));
               end;
            end if;
         end;
      end loop;
      return Result;
   end Rendered;

   --  Text at the right end of a row, one column in.
   procedure Right (Frame : in out Buffer; Row : Rect; S : String; St : Style) is
      W : constant Natural := Fenestra.Texts.Width (To_Line (S));
   begin
      if W + 2 < Row.Width then
         Set_String (Frame, Row.X + Row.Width - W - 1, Row.Y, S, St, W);
      end if;
   end Right;

   --  While a reply is worked out: the stage, a bar, and the seconds so far.
   --  The bar fills by stage (rules, reading, reasoning, fetching);
   --  a pulse runs through the current stage's part, so it moves while one
   --  stage takes long (a knowledge-base fetch, Intellectus reading).
   function Progress_Line (Room : Natural) return String is
      use Aeterna;
      S     : constant Stage := Current_Stage;
      Index : constant Natural :=
        (case S is when Idle | Rules => 0, when Reading => 1, when Reasoning => 2,
                   when Fetching => 3, when Done => 4);
      Secs  : constant Float := Float (Clock - Asked_At);
      Bar_W : constant Natural := 30;
      Part  : constant Natural := Bar_W / 4;
      Full  : constant Natural := Index * Part;
      Pulse : constant Natural := Full + (Natural (Secs * 8.0) mod Natural'Max (1, Part));
      Bar   : Unbounded_String;
      Label : constant String := Stage_Label (S) & "  ";
   begin
      for I in 0 .. Bar_W - 1 loop
         Append (Bar, (if I < Full or else I = Pulse then "█" else "░"));
      end loop;
      declare
         Line : constant String := Label & To_String (Bar) & "  " & Fixed (Secs) & " s";
      begin
         return (if Room >= Label'Length + Bar_W + 10 then Line else Stage_Label (S) & "…");
      end;
   end Progress_Line;

   --  Intellectus learning in the background (aeterna_learn): watched from
   --  :learn, or from start-up when a learner from the last session still
   --  runs. Its bar takes the status line while no reply is worked out.
   Watching    : Boolean := False;
   --  Something was told while Intellectus was still learning: learn again
   --  as soon as it is done.
   Learn_Again : Boolean := False;
   Learn_State : Aeterna.Learning_State;

   function Learning_Line (Room : Natural) return String is
      S     : constant Aeterna.Learning_State := Learn_State;
      Bar_W : constant Natural := 24;
      Full  : constant Natural := Natural'Min (Bar_W, Natural (Float'Floor (S.Fraction * Float (Bar_W))));
      Bar   : Unbounded_String;
      Label : constant String :=
        (if Aeterna."=" (S.Phase, Aeterna.Preparing) then "Intellectus preparing lessons  " else "Intellectus learning  ");
      Left  : constant String :=
        (if S.Fraction < 0.03 then ""
         else (declare
                  Secs : constant Float := S.Seconds * (1.0 - S.Fraction) / S.Fraction;
                  Mins : constant Natural := Natural (Float'Ceiling (Secs / 60.0));
               begin
                  (if Secs < 60.0 then "  under a minute left"
                   else "  about " & Trimmed (Mins) & " min left")));
   begin
      for I in 0 .. Bar_W - 1 loop
         Append (Bar, (if I < Full then "█" else "░"));
      end loop;
      declare
         Line : constant String :=
           Label & To_String (Bar) & " " & Trimmed (Natural (S.Fraction * 100.0)) & "%" & Left;
      begin
         --  Each block is three bytes and one column.
         return (if Room >= Line'Length - 2 * Bar_W then Line
                 else "Intellectus learning " & Trimmed (Natural (S.Fraction * 100.0)) & "%");
      end;
   end Learning_Line;

   --  The hardware panel: a coloured cell per CPU core (its height and colour
   --  are its load), then bars for the whole CPU, memory, the GPU and its
   --  memory, the disk's space and how busy the disks are, and the load
   --  average; then Aeterna's own share, apart: her part of the CPU and of
   --  memory, how much of the time Intellectus was reading, and what she and
   --  the learner are doing. A row is there only when the machine reports it. Sampled at most once
   --  a second (Hardware.Current).
   Panel_Width : constant := 36;
   Good  : constant Color := Rgb (90, 170, 110);
   Warm  : constant Color := Rgb (215, 165, 60);
   Hot   : constant Color := Rgb (205, 85, 70);

   function Level (F : Float) return Style is
     ((Fg => (if F < 0.5 then Good elsif F < 0.8 then Warm else Hot), others => <>));

   function Bar (F : Float; W : Positive) return Line is
      N : constant Natural := Natural'Min (W, Natural (Float'Floor (Float'Max (0.0, F) * Float (W) + 0.5)));
      L : Line;
      Full, Empty : Unbounded_String;
   begin
      for I in 1 .. W loop
         if I <= N then
            Append (Full, "█");
         else
            Append (Empty, "░");
         end if;
      end loop;
      Append (L, Raw (To_String (Full), Level (F)));
      Append (L, Raw (To_String (Empty), Muted));
      return L;
   end Bar;

   function Percent (F : Float) return String is
      S : constant String := Natural'Image (Natural (Float'Max (0.0, F) * 100.0));
      P : constant String := S (S'First + 1 .. S'Last) & "%";
   begin
      return [1 .. Natural'Max (0, 4 - P'Length) => ' '] & P;
   end Percent;

   --  Bytes as "10.3G", or "468G" from 100 up, so two fit in the panel.
   function GB (B : Long_Float) return String is
      Tenths : constant Natural := Natural (Long_Float'Max (0.0, B) / 1.0E8 / 1.073741824);
      W      : constant String := Natural'Image (Tenths / 10);
   begin
      return W (W'First + 1 .. W'Last)
        & (if Tenths >= 1000 then "" else "." & Character'Val (48 + Tenths mod 10)) & "G";
   end GB;

   function Degrees (C : Integer) return String is
     (if C < 0 then "" else "  " & Trimmed (C) & "°C");

   --  The share of the time Intellectus was reading, over the last second or
   --  so, as Hardware.Current samples.
   Read_At    : Time := Clock;
   Read_Total : Duration := 0.0;
   Read_Share : Float := 0.0;

   function Inference_Share return Float is
      Now : constant Time := Clock;
   begin
      if Now - Read_At not in 0.0 .. 1.0 then   --  below 0: the clock was set back
         declare
            Total : constant Duration := Aeterna.Inference_Seconds;
         begin
            Read_Share := Float'Min (1.0, Float (Total - Read_Total) / Float (Now - Read_At));
            Read_Total := Total;
            Read_At := Now;
         end;
      end if;
      return Read_Share;
   end Inference_Share;

   --  Room: the panel's height. The blank lines go first when it is short.
   function Hardware_Panel (Room : Natural) return Text is
      H     : constant Hardware.Snapshot := Hardware.Current;
      Bar_W : constant := 14;
      Glyph : constant array (0 .. 8) of String (1 .. 3) :=
        ["▁", "▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"];
      Result : Text;
      procedure Row (Label : String; F : Float; Value : String) is
         L : Line := To_Line (" " & Label & [1 .. 6 - Label'Length => ' '], Muted);
      begin
         for Sp of Bar (F, Bar_W).Spans loop
            Append (L, Sp);
         end loop;
         Append (L, Raw (" " & Value));
         Result.Append (L);
      end Row;
      procedure State (Label, Value : String) is
         L : Line := To_Line (" " & Label & [1 .. 6 - Label'Length => ' '], Muted);
      begin
         Append (L, Raw (Value));
         Result.Append (L);
      end State;
   begin
      Result.Append (To_Line (" THIS COMPUTER  " & Trimmed (H.Cores) & " threads", Muted));
      declare
         Per_Row : constant := 8;
         L       : Line := To_Line (" ");
      begin
         for I in 1 .. H.Cores loop
            Append (L, Raw (Glyph (Natural (H.Core_Load (I) * 8.0)) & Glyph (Natural (H.Core_Load (I) * 8.0)) & " ",
                            Level (H.Core_Load (I))));
            if I mod Per_Row = 0 or else I = H.Cores then
               Result.Append (L);
               L := To_Line (" ");
            end if;
         end loop;
      end;
      Result.Append (To_Line (""));
      Row ("CPU", H.CPU_Load, Percent (H.CPU_Load) & Degrees (H.CPU_Temp));
      if H.Mem_Total > 0.0 then
         Row ("MEM", Float (H.Mem_Used / H.Mem_Total), GB (H.Mem_Used) & "/" & GB (H.Mem_Total));
      end if;
      if H.GPU_Busy >= 0 then
         Row ("GPU", Float (H.GPU_Busy) / 100.0, Percent (Float (H.GPU_Busy) / 100.0) & Degrees (H.GPU_Temp));
      end if;
      if H.VRAM_Total > 0.0 then
         Row ("VRAM", Float (H.VRAM_Used / H.VRAM_Total), GB (H.VRAM_Used) & "/" & GB (H.VRAM_Total));
      end if;
      if H.Disk_Total > 0.0 then
         Row ("DISK", Float (H.Disk_Used / H.Disk_Total), GB (H.Disk_Used) & "/" & GB (H.Disk_Total));
      end if;
      if H.Disk_Busy >= 0.0 then
         Row ("I/O", H.Disk_Busy, Percent (H.Disk_Busy) & Degrees (H.Disk_Temp));
      end if;
      Result.Append (To_Line (" LOAD  " & H.Load_Avg, Muted));
      Result.Append (To_Line (""));
      Result.Append (To_Line (" AETERNA'S OWN SHARE", Muted));
      Row ("CPU", H.Self_CPU, Percent (H.Self_CPU));
      if H.Mem_Total > 0.0 then
         Row ("RAM", Float (H.Self_RSS / H.Mem_Total), GB (H.Self_RSS));
      end if;
      if Aeterna.Has_Intellectus then
         Row ("MODEL", Inference_Share, Percent (Inference_Share));
      end if;
      Result.Append (To_Line (""));
      State ("STATE", (if Busy then "answering" else "ready")
             & (if H.Self_Threads > 0 then ", " & Trimmed (H.Self_Threads) & " threads" else ""));
      State ("READ", (if not Aeterna.Has_Intellectus then "Intellectus is off"
                       elsif Aeterna.Last_Inference > 0.0
                       then "last one took " & Fixed (Float (Aeterna.Last_Inference)) & " s"
                       else "loaded, not used yet"));
      if Watching and then Learn_State.Phase in Aeterna.Preparing | Aeterna.Training then
         State ("LEARN", Trimmed (Natural (Learn_State.Fraction * 100.0)) & "% done");
      end if;
      if Natural (Result.Length) > Room then
         for I in reverse Result.First_Index .. Result.Last_Index loop
            if Fenestra.Texts.Width (Result (I)) = 0 then
               Result.Delete (I);
            end if;
         end loop;
      end if;
      return Result;
   end Hardware_Panel;

   --  The commands the typed text could be the start of: while it is a
   --  colon and a word, with no space yet.
   function Matches return Index_Array is
      V     : constant String := To_String (Field.Value);
      Found : Index_Array (1 .. Commands'Length);
      N     : Natural := 0;
   begin
      if V'Length = 0 or else V (V'First) /= ':' or else Ada.Strings.Fixed.Index (V, " ") > 0
        or else Field.Value = Hidden_For
      then
         return Found (1 .. 0);
      end if;
      for I in Commands'Range loop
         declare
            Name : constant String := To_String (Commands (I).Name);
         begin
            if Name'Length >= V'Length and then Name (Name'First .. Name'First + V'Length - 1) = V then
               N := N + 1;
               Found (N) := I;
            end if;
         end;
      end loop;
      return Found (1 .. N);
   end Matches;

   --  What pressing Esc does now, for the status line.
   function Esc_Does return String is
     (if Length (Field.Value) > 0 then "Clear" elsif not Waiting.Is_Empty then "Take back" else "Exit");

   --  A box in the middle of the window for a question to answer Y or N.
   procedure Draw_Question (Frame : in out Buffer; Title, First, Second, Third : String) is
      Full  : constant Rect := Area (Frame);
      W     : constant Natural := Natural'Min (70, Full.Width);
      H     : constant Natural := Natural'Min (7, Full.Height);
      Box_R : constant Rect := (X => Full.X + (Full.Width - W) / 2, Y => Full.Y + (Full.Height - H) / 2,
                                Width => W, Height => H);
      Pad   : constant String (1 .. W) := [others => ' '];
      Lines : Text;
   begin
      for R in 0 .. H - 1 loop
         Set_String (Frame, Box_R.X, Box_R.Y + R, Pad, Plain, W);
      end loop;
      Lines.Append (To_Line (" " & First));
      Lines.Append (To_Line (" " & Second));
      Lines.Append (To_Line (" " & Third, Muted));
      Lines.Append (To_Line (""));
      Lines.Append (To_Line (" Y Yes, erase it   N or Esc No, keep it", Band_B));
      Render (Paragraph'(Content => Lines, Has_Block => True,
                         Frame => (Titled (" " & Title & " ", Plain_Border) with delta Border_Style => Rule),
                         others => <>),
              Box_R, Frame);
   end Draw_Question;

   procedure Draw_Frame is
      Frame  : Buffer (Width (T), Height (T));
      --  The entry box grows with its text, and leaves the record most of
      --  the window.
      Typed   : constant String := To_String (Field.Value);
      Written : constant Entry_Layout.Layout :=
        Entry_Layout.Lay_Out (Typed, Field.Cursor, Positive'Max (1, Width (T) - 2));
      Lines_In : constant Positive := Written.Count;
      Room_In  : constant Positive := Positive'Max (1, Integer'Min (Max_Rows, Height (T) - 14));
      Shown_In : constant Positive := Positive'Min (Lines_In, Room_In);
      Rows   : constant Rect_Array :=
        Split (Area (Frame), Vertical, [Length (1), Length (1), Fill, Length (Shown_In + 2), Length (1)]);
      --  The hardware panel takes the right of the transcript when there is room.
      Show_HW : constant Boolean := Width (T) >= 110;
      Main    : constant Rect :=
        (if Show_HW then Split (Rows (3), Horizontal, [Fill, Length (Panel_Width)]) (1) else Rows (3));
      Side    : constant Rect :=
        (if Show_HW then Split (Rows (3), Horizontal, [Fill, Length (Panel_Width)]) (2) else Rows (3));
      Talk   : Paragraph :=
        (Content => Rendered (Natural'Max (0, Main.Width - 2)), Has_Block => True,
         Frame   => (Titled (" TRANSCRIPT ", Plain_Border) with delta Border_Style => Rule),
         others  => <>);
      Box    : constant Block :=
        (Titled (" ENTRY " & (if Lines_In > Shown_In
                              then " |  line " & Trimmed (Written.Cursor_Row) & " of " & Trimmed (Lines_In) & " "
                              else ""),
                 Plain_Border) with delta Border_Style => Rule);
      --  Scrolled back, the latest exchange stays in view: the last entry
      --  from the user and everything after it, in its own box on top.
      Latest_From : Natural := 0;
      Latest      : Paragraph;
      Latest_H    : Natural := 0;
      Talk_Area   : Rect := Main;
   begin
      --  Scrolling back means nothing when the whole record fits: clamp
      --  first, so the box appears only when something is out of view.
      declare
         Full : constant Rect := Inner (Talk.Frame, Main);
      begin
         if Full.Width > 0 then
            declare
               Total : constant Natural := Line_Count (Talk, Full.Width);
            begin
               Back := Natural'Min (Back, (if Total > Full.Height then Total - Full.Height else 0));
            end;
         end if;
      end;
      if Back > 0 then
         Latest_From := Last_Asked;
      end if;
      if Latest_From > 0 then
         Latest := (Content => Rendered (Natural'Max (0, Main.Width - 2), Latest_From), Has_Block => True,
                    Frame   => (Titled (" LATEST ", Plain_Border) with delta Border_Style => Rule),
                    others  => <>);
         Latest_H := Natural'Min (Line_Count (Latest, Natural'Max (1, Main.Width - 2)), 8) + 2;
         if Main.Height >= Latest_H + 6 then
            declare
               Parts : constant Rect_Array := Split (Main, Vertical, [Length (Latest_H), Fill]);
            begin
               Render (Latest, Parts (1), Frame);
               Talk_Area := Parts (2);
            end;
         end if;
      end if;
      declare
         Inside : constant Rect := Inner (Talk.Frame, Talk_Area);
      begin
      Set_Style (Frame, Rows (1), Band);
      Set_String (Frame, Rows (1).X + 1, Rows (1).Y, "ETERNITY EDITION  |  " & Upper (Aeterna.Name),
                  Band_B, Rows (1).Width - 2);
      Right (Frame, Rows (1), "Intellectus: " & (if Aeterna.Has_Intellectus then "on" else "off")
             & "  |  " & Stamps.Long_Date (Clock), Band);
      Set_String (Frame, Rows (2).X + 1, Rows (2).Y,
                  "Conversational assistant. Rules in Prolog; Intellectus reads questions, the rules answer.",
                  Muted, Rows (2).Width - 2);
      if Inside.Width > 0 then
         declare
            Total : constant Natural := Line_Count (Talk, Inside.Width);
            Lines : constant Natural := (if Total > Inside.Height then Total - Inside.Height else 0);
         begin
            Back := Natural'Min (Back, Lines);
            Talk.Scroll := Lines - Back;
            Page := Positive'Max (1, Inside.Height - 1);
            Talk.Frame := (Titled ((if Back = 0 then " TRANSCRIPT "
                                    else " TRANSCRIPT  |  " & Trimmed (Back) & " of "
                                         & Trimmed (Lines) & " lines back; PgDn to return "),
                                   Plain_Border) with delta Border_Style => Rule);
         end;
      end if;
      end;
      Render (Talk, Talk_Area, Frame);
      if Show_HW then
         declare
            Panel : constant Paragraph :=
              (Content => Hardware_Panel (Natural'Max (2, Side.Height) - 2), Has_Block => True,
               Frame   => (Titled (" HARDWARE ", Plain_Border) with delta Border_Style => Rule),
               others  => <>);
         begin
            Render (Panel, Side, Frame);
         end;
      end if;
      Render (Box, Rows (4), Frame);
      --  As few rows as possible move: the window on the text follows the cursor.
      Field_Top := Positive'Min (Field_Top, Lines_In - Shown_In + 1);
      Field_Top := Positive'Min (Field_Top, Written.Cursor_Row);
      Field_Top := Positive'Max (Field_Top, Integer'Max (1, Written.Cursor_Row - Shown_In + 1));
      declare
         Inside : constant Rect := Inner (Box, Rows (4));
      begin
         for R in 0 .. Integer'Min (Shown_In, Inside.Height) - 1 loop
            declare
               Part : constant Entry_Layout.Row := Written.Rows (Field_Top + R);
            begin
               Set_String (Frame, Inside.X, Inside.Y + R, Typed (Part.First .. Part.Last), Plain, Inside.Width);
            end;
         end loop;
      end;
      Set_Style (Frame, Rows (5), Band);
      declare
         Keys : constant String :=
           (if Rows (5).Width >= 110 then "Up Last message  " else "")
           & "Enter " & (if Busy then "Queue" else "Submit") & "  PgUp/PgDn Scroll  : Commands  Esc " & Esc_Does;
         Room : constant Integer := Rows (5).Width - Keys'Length - 5;
         Shown : constant String :=
           (if Busy then Progress_Line (Natural'Max (0, Room))
            elsif Watching and then Learn_State.Phase in Aeterna.Preparing | Aeterna.Training
            then Learning_Line (Natural'Max (0, Room))
            elsif Length (Saves_Dir) = 0 then "No saves folder; the conversation is not being kept"
            elsif Save_Failed then "Could not write the save file; the conversation is not being kept"
            else To_String (Status));
      begin
         if Length (Notice) > 0 and then Clock < Notice_Until then
            Set_String (Frame, Rows (5).X + 1, Rows (5).Y, To_String (Notice), Band_B, Rows (5).Width - 2);
         elsif Room >= 20 then
            Set_String (Frame, Rows (5).X + 1, Rows (5).Y, Shown, Band, Room);
            Right (Frame, Rows (5), Keys, Band);
         else
            Set_String (Frame, Rows (5).X + 1, Rows (5).Y, Shown, Band, Rows (5).Width - 2);
         end if;
      end;
      if not Picking and then Matches'Length > 0 then
         --  The commands the line could be, just above the entry box.
         declare
            M     : constant Index_Array := Matches;
            Room  : constant Integer := Rows (4).Y - Rows (3).Y - 2;
            Shown : constant Natural := Natural'Min (M'Length, Natural'Max (0, Room));
            W     : constant Natural := Main.Width;   --  over the transcript, not the panel
            Box_R : constant Rect := (X => Main.X, Y => Rows (4).Y - (Shown + 2),
                                      Width => W, Height => Shown + 2);
            Pick  : constant Positive := Positive'Min (Suggested, M'Length);
            First : constant Positive := (if Pick > Shown then Pick - Shown + 1 else 1);
            Lines : Text;
            Pad   : constant String (1 .. W) := [others => ' '];
         begin
            if Shown > 0 then
               for R in 0 .. Box_R.Height - 1 loop
                  Set_String (Frame, Box_R.X, Box_R.Y + R, Pad, Plain, W);
               end loop;
               for I in First .. First + Shown - 1 loop
                  declare
                     C    : constant Command_Info := Commands (M (I));
                     Head : constant String := To_String (C.Name) & To_String (C.Args);
                     Col  : constant String := " " & Head & [1 .. Natural'Max (1, 17 - Head'Length) => ' '];
                     What : constant String := To_String (C.What);
                     --  One row per command: cut what does not fit (ASCII, so
                     --  a character is a cell), or the row wraps and the box,
                     --  sized one row a command, hides the last ones.
                     Fits : constant Integer := W - 2 - Col'Length;
                     Said : constant String :=
                       (if What'Length <= Fits then What
                        elsif Fits <= 1 then ""
                        else What (What'First .. What'First + Fits - 2) & "…");
                     L    : Line;
                  begin
                     Append (L, Raw (Col, (if I = Pick then Band_B else You)));
                     Append (L, Raw (Said, (if I = Pick then Band_B else Muted)));
                     Lines.Append (L);
                  end;
               end loop;
               Render (Paragraph'(Content => Lines, Has_Block => True,
                                  Frame => (Titled (" COMMANDS  |  Up/Down choose  Tab complete  Enter run  Esc close ",
                                                    Plain_Border) with delta Border_Style => Rule),
                                  others => <>),
                       Box_R, Frame);
            end if;
         end;
      end if;
      if Picking then
         --  The saved conversations, over the transcript.
         declare
            Full  : constant Rect := Area (Frame);
            W     : constant Natural := Natural'Min (90, Natural'Max (20, Full.Width - 8));
            Shown : constant Natural := Natural'Min (Natural (Choices.Length), Natural'Max (1, Full.Height - 10));
            H     : constant Natural := Shown + 4;
            Box_R : constant Rect := (X => Full.X + (Full.Width - W) / 2, Y => Full.Y + 3,
                                      Width => W, Height => H);
            First : constant Positive := (if Chosen > Shown then Chosen - Shown + 1 else 1);
            Lines : Text;
            Pad   : constant String (1 .. W) := [others => ' '];
         begin
            for R in 0 .. H - 1 loop
               Set_String (Frame, Box_R.X, Box_R.Y + R, Pad, Plain, W);
            end loop;
            Lines.Append (To_Line (" Name                              Last used          Turns  You", Muted));
            for I in First .. Natural'Min (Natural (Choices.Length), First + Shown - 1) loop
               declare
                  C    : constant Aeterna_Saves.Save_Info := Choices (I);
                  function Col (S : String; N : Natural) return String is
                    (if S'Length >= N then S (S'First .. S'First + N - 2) & " "
                     else S & [1 .. N - S'Length => ' ']);
                  Row  : constant String :=
                    " " & Col (To_String (C.Name), 34) & Col (Head (C.Updated, 16), 19)
                    & Col (Trimmed (C.Turns), 7) & To_String (C.User);
               begin
                  Lines.Append (To_Line (Row, (if I = Chosen then Band_B else Plain)));
               end;
            end loop;
            Lines.Append (To_Line (" Up/Down choose   Enter load   Esc cancel", Muted));
            Render (Paragraph'(Content => Lines, Has_Block => True,
                               Frame => (Titled (" SAVED CONVERSATIONS ", Plain_Border) with delta Border_Style => Rule),
                               others => <>),
                    Box_R, Frame);
         end;
      end if;
      if Asking_For = ":clear" then
         Draw_Question (Frame, "CLEAR THIS CONVERSATION",
                        "Everything in it goes, from the screen and from its save file.",
                        "This cannot be undone.",
                        "She still remembers what you told her about yourself.");
      elsif Asking_For = ":forget" then
         Draw_Question (Frame, "FORGET WHAT YOU TOLD HER",
                        "Your name goes, and what she kept from you: " & Trimmed (Natural (Known_Facts.Length))
                        & (if Natural (Known_Facts.Length) = 1 then " fact or note." else " facts and notes."),
                        "This cannot be undone.",
                        "The conversation itself stays; :clear empties that.");
      end if;
      declare
         Inside : constant Rect := Inner (Box, Rows (4));
      begin
         Draw (T, Frame, Cursor => (Length (Asking_For) = 0 and then not Picking,
                                    Inside.X + Written.Cursor_Col, Inside.Y + Written.Cursor_Row - Field_Top));
      end;
   end Draw_Frame;

   --  ---------------------------------------------------------- save files


   function Saved_Style (Tag : String) return Style is
     (if Tag = "USER" then You elsif Tag = Upper (Aeterna.Name) or else Tag = "INTELLECTUS" then Them
      else Muted);

   --  Path is this window's to use. True as well where the file system
   --  cannot tell.
   function Claimed (Path : String) return Boolean is
      use type Save_Locks.Claim_Result;
   begin
      return Save_Locks.Claim (Path) /= Save_Locks.In_Use_Elsewhere;
   end Claimed;

   --  What she knew of the user in D, in place of what she knows now.
   procedure Remember (D : Aeterna_Saves.Save_Data; Introduction : Boolean) is
   begin
      Aeterna.Forget_User (Everything => True);
      if Length (D.Memory_Name) > 0 then
         Aeterna.Set_User_Name (Aeterna.Memory, To_String (D.Memory_Name));
      end if;
      if Introduction and then Length (D.Intro_Name) > 0 then
         Aeterna.Set_User_Name (Aeterna.Intro, To_String (D.Intro_Name));
      end if;
      for F of D.Facts loop
         begin
            Aeterna.Restore_Fact (Aeterna.Fact'(F.Subject, F.Relation, F.Value, F.Said));
         exception
            --  Only an old save, without a sum, can hold a damaged one.
            when others => Note ("One thing she remembered could not be read, and is lost: " & To_String (F.Said));
         end;
      end loop;
      Known_Facts := Aeterna.Facts;
   end Remember;

   --  Continue the conversation in Path: its record on screen, and what she
   --  remembered of the user then.
   procedure Load_Save (Path : String) is
      D   : Aeterna_Saves.Save_Data;
      Old : constant String := To_String (Save_Path);
   begin
      if not Claimed (Path) then
         Note ("The conversation " & Ada.Directories.Base_Name (Path)
               & " is open in another window, so it was not opened here.");
         return;
      end if;
      begin
         D := Aeterna_Saves.Read (Path);
      exception
         when Aeterna_Saves.Bad_Save =>
            if Path /= Old then
               Save_Locks.Release (Path);
            end if;
            raise;
      end;
      if Old'Length > 0 and then Old /= Path then
         Save_Locks.Release (Old);
      end if;
      --  From here until all of it is loaded nothing is saved: a note would
      --  be written with the new record to the old conversation's file.
      Save_Path := Null_Unbounded_String;
      Record_Log.Clear;
      Previous := Null_Unbounded_String;
      for E of D.Entries loop
         declare
            Tag   : constant String := To_String (E.Tag);
            Stamp : String (1 .. 8) := [others => ' '];
            Date  : String (1 .. 10) := [others => ' '];
            S     : constant String := To_String (E.Stamp);
            Dt    : constant String := To_String (E.Date);
         begin
            Stamp (1 .. Natural'Min (8, S'Length)) := S (S'First .. S'First + Natural'Min (8, S'Length) - 1);
            Date (1 .. Natural'Min (10, Dt'Length)) := Dt (Dt'First .. Dt'First + Natural'Min (10, Dt'Length) - 1);
            Record_Log.Append (Entry_Line'(Stamp, Date, E.Tag, Saved_Style (Tag), E.Text,
                                           (if Tag = "USER" then Plain
                                            elsif Tag = Upper (Aeterna.Name) or else Tag = "INTELLECTUS" then Speech
                                            else Muted),
                                           E.Source));
            if Tag = Upper (Aeterna.Name) then
               Previous := E.Text;
            end if;
         end;
      end loop;
      Remember (D, Introduction => True);
      --  Up goes back through what was said in this conversation.
      History.Clear;
      Recalled := 0;
      for E of Record_Log loop
         if To_String (E.Tag) = "USER" then
            History.Append (E.Body_Text);
         end if;
      end loop;
      Save_Path := To_Unbounded_String (Path);
      Save_Created := D.Created;
      --  What Intellectus learned must fit the model now loaded: if it was
      --  learned on another (or is missing), learn it again for this one.
      if Aeterna.Has_Intellectus and then not Aeterna.Learned_Fits (Home) and then not Watching then
         if Aeterna."=" (Aeterna.Learn_In_Background (Home, Force => False), Aeterna.Learning_Started) then
            Watching := True;
            Note ("What Intellectus learned from you was for another model, or is missing; "
                  & "it is learning it again for this one, in the background.");
         end if;
      end if;
      Misses := 0;
      Back := 0;
      declare
         Name : constant String := Ada.Directories.Base_Name (Path);
      begin
         Note ("Conversation " & Name & " loaded (last used " & Head (D.Updated, 16) & ")."
               & (if Length (D.Intro_Name) > 0 then " She knows you as " & To_String (D.Intro_Name) & "."
                  elsif Length (D.Memory_Name) > 0 then " She knows you as " & To_String (D.Memory_Name) & "."
                  else ""));
      end;
   end Load_Save;

   --  The saved conversations; the files that could not be read are named in
   --  the record, never passed over in silence. They are left as they are.
   function Listed return Aeterna_Saves.Info_Vectors.Vector is
      Found      : Aeterna_Saves.Info_Vectors.Vector;
      Unreadable : Aeterna_Saves.Name_Vectors.Vector;
   begin
      if Length (Saves_Dir) > 0 then
         Aeterna_Saves.List (To_String (Saves_Dir), Found, Unreadable);
      end if;
      for N of Unreadable loop
         Bad_Files.Append (N);
      end loop;
      return Found;
   end Listed;

   procedure Tell_Bad_Files is
   begin
      for N of Bad_Files loop
         Note ("The saved conversation " & To_String (N) & " is damaged or not a save file, "
               & "so it was not opened. The file has not been changed.");
      end loop;
      Bad_Files.Clear;
   end Tell_Bad_Files;

   --  A new conversation in its own save file. She keeps what she remembers
   --  ("My name is …"), and forgets this conversation's introduction.
   procedure New_Save (Greet : Boolean) is
      Now : constant Time := Clock;

      --  A file of its own, also when two begin in the same second.
      function Fresh_Path return String is
         Base : constant String := To_String (Saves_Dir) & "/conversation-" & Stamps.File_Stamp (Now);
      begin
         for N in 1 .. 99 loop
            declare
               Path : constant String :=
                 Base & (if N = 1 then "" else "-" & Trimmed (N)) & Aeterna_Saves.Extension;
            begin
               if Path /= To_String (Save_Path) and then not Ada.Directories.Exists (Path) and then Claimed (Path) then
                  return Path;
               end if;
            end;
         end loop;
         return "";
      end Fresh_Path;

      Path : constant String := (if Length (Saves_Dir) = 0 then "" else Fresh_Path);
   begin
      if Length (Save_Path) > 0 then
         Save_Locks.Release (To_String (Save_Path));
      end if;
      Record_Log.Clear;
      Previous := Null_Unbounded_String;
      Misses := 0;
      Back := 0;
      Aeterna.Forget_User (Everything => False);
      Save_Created := To_Unbounded_String (Stamps.Precise (Now));
      Save_Path := To_Unbounded_String (Path);
      if Greet then
         Note ("New conversation" & (if Length (Save_Path) > 0
               then ", saved as " & Ada.Directories.Base_Name (To_String (Save_Path)) else "") & ".");
         Say (Aeterna.Name, Them, "Hello! I'm " & Aeterna.Name & ".", Speech);
      end if;
   end New_Save;

   --  Empty this conversation: the screen and its save file. The file keeps
   --  its name, and she keeps what she remembers of the user.
   procedure Clear_Conversation is
   begin
      Record_Log.Clear;
      History.Clear;
      Recalled := 0;
      Previous := Null_Unbounded_String;
      Misses := 0;
      Back := 0;
      Note ("Conversation cleared.");
   end Clear_Conversation;

   --  What her Nth last reply rests on, as kept with it.
   procedure Why (Which : String) is
      N    : Natural := (if Which'Length in 1 .. 4 and then (for all C of Which => C in '0' .. '9')
                         then Natural'Value (Which) elsif Which'Length = 0 then 1 else 0);
      Said : constant Natural := N;
   begin
      if N = 0 then
         Note ("Say which reply by number: :why 1 is the last, :why 2 the one before it.");
         return;
      end if;
      for I in reverse Record_Log.First_Index .. Record_Log.Last_Index loop
         if Length (Record_Log (I).Evidence) > 0 then
            N := N - 1;
            if N = 0 then
               declare
                  --  A copy: Note adds to the record, which must not be
                  --  held open by a reference into it.
                  E : constant Entry_Line := Record_Log.Element (I);
               begin
                  Note ("Reply: " & To_String (E.Body_Text) & ASCII.LF & To_String (E.Evidence));
               end;
               return;
            end if;
         end if;
      end loop;
      Note (if Said = 1 then "No reply here has its source recorded yet."
            else "There are not that many replies with their source recorded.");
   end Why;

   procedure Command (Line : String) is
      Space : constant Natural := Ada.Strings.Fixed.Index (Line, " ");
      Word  : constant String := (if Space = 0 then Line else Line (Line'First .. Space - 1));
      Rest  : constant String :=
        (if Space = 0 then "" else Ada.Strings.Fixed.Trim (Line (Space + 1 .. Line'Last), Ada.Strings.Both));
   begin
      if Word = ":help" then
         --  There is no :help any more; the habit opens the list instead.
         Field := (Value => To_Unbounded_String (":"), Cursor => 1);
         Hidden_For := Null_Unbounded_String;
         Suggested := 1;
         return;
      end if;
      Capture_Stamp := Clock_Time;
      Captured := Null_Unbounded_String;
      Capturing := True;
      Note ("> " & Line);
      if Word in ":load" | ":save" and then Length (Saves_Dir) = 0 then
         Note ("There is no saves folder to use, so conversations cannot be saved or loaded.");
      elsif Word = ":load" and then Rest'Length = 0 then
         Choices := Listed;
         Tell_Bad_Files;
         if Choices.Is_Empty then
            Note ("There are no saved conversations yet.");
         else
            Picking := True;
            Chosen := 1;
         end if;
      elsif Word = ":load" then
         declare
            Path : constant String :=
              To_String (Saves_Dir) & "/" & Aeterna_Saves.Clean_Name (Rest) & Aeterna_Saves.Extension;
         begin
            if Ada.Directories.Exists (Path) then
               Load_Save (Path);
            else
               Note ("No saved conversation is called " & Rest & ". :load alone lists them.");
            end if;
         end;
      elsif Word = ":save" then
         declare
            Name : constant String := Aeterna_Saves.Clean_Name (Rest);
            Path : constant String := To_String (Saves_Dir) & "/" & Name & Aeterna_Saves.Extension;
         begin
            if Name'Length = 0 then
               Note ("Give it a name: :save <name> (letters, digits, - and _).");
            elsif Ada.Directories.Exists (Path) and then Path /= To_String (Save_Path) then
               Note ("A conversation is already called " & Name & ". Choose another name.");
            elsif not Claimed (Path) then
               Note ("Another window is using the name " & Name & ". Choose another name.");
            else
               declare
                  Old : constant String := To_String (Save_Path);
               begin
                  Save_Path := To_Unbounded_String (Path);
                  Save_Now;
                  if Save_Failed then
                     --  The old file is the only copy: it stays.
                     if Old /= Path then
                        Save_Locks.Release (Path);
                     end if;
                     Save_Path := To_Unbounded_String (Old);
                     Note ("It could not be saved as " & Name & ", so it keeps its old name.");
                  else
                     Note ("This conversation is now saved as " & Name & ".");
                     if Old'Length > 0 and then Old /= Path and then Ada.Directories.Exists (Old) then
                        Ada.Directories.Delete_File (Old);   --  moved, not copied
                     end if;
                     if Old'Length > 0 and then Old /= Path then
                        Save_Locks.Release (Old);
                     end if;
                  end if;
               end;
            end if;
         end;
      elsif Word = ":new" then
         New_Save (Greet => True);
      elsif Word = ":forget" then
         Aeterna.Forget_User (Everything => True);
         Aeterna.Forget_Learned (Home);
         Watching := False;
         Learn_Again := False;
         Note ("She has forgotten what you told her about yourself.");
      elsif Word = ":voice" then
         if Rest = "off" or else (Rest'Length = 0 and then Voice_On) then
            Voice_On := False;
            Voice.Stop;
            Note ("Her voice is off.");
         elsif Rest'Length > 0 and then Rest /= "on" then
            Note (":voice takes on or off.");
         else
            --  Sam's voice and Piper are in eternity/voice, beside the
            --  Prolog folder the launcher names (tools/get_voice.sh).
            declare
               Folder : constant String :=
                 Ada.Directories.Containing_Directory (Ada.Directories.Full_Name (Argument (1))) & "/voice";
               Ok     : Boolean := Voice.Ready;
            begin
               if not Ok then
                  Voice.Start (Folder, Ok);
               end if;
               if not Ok then
                  Note ("Her voice needs Piper and the Sam voice in " & Folder
                        & "; chat/tools/get_voice.sh fetches them.");
               elsif not Voice.Can_Play then
                  Note ("Her voice needs a sound player (aplay or paplay), and neither was found.");
               else
                  Voice_On := True;
                  Note ("Her voice is on. :voice turns it off.");
               end if;
            end;
         end if;
      elsif Word = ":read" or else (Word = ":learn" and then Rest'Length > 0 and then Prose_Files.Is_Text_File (Rest)) then
         if Rest'Length = 0 then
            Note (":read takes a text file: :read ~/notes.txt");
         elsif not Prose_Files.Is_Text_File (Rest) then
            Note ("There is no file " & Rest & ".");
         else
            declare
               Prose, Problem, Left_Out : Unbounded_String;
            begin
               Prose_Files.Read (Rest, Prose, Problem, Left_Out);
               if Length (Problem) > 0 then
                  Note (Ada.Directories.Simple_Name (Prose_Files.Path_Of (Rest)) & " " & To_String (Problem) & ".");
               else
                  declare
                     Ack : constant String := Aeterna.Keep_Text (To_String (Prose));
                  begin
                     Note ("She has read " & Ada.Directories.Simple_Name (Prose_Files.Path_Of (Rest)) & ". "
                           & (if Ack'Length > 0 then Ack else "There was no sentence in it to keep."));
                     if Length (Left_Out) > 0 then
                        Note (To_String (Left_Out));
                     end if;
                     if Word = ":learn" and then Ack'Length > 0 then
                        case Aeterna.Learn_In_Background (Home, Force => True) is
                           when Aeterna.Learning_Started =>
                              Watching := True;
                              Note ("Intellectus is learning it in the background; the bar below shows how far it is.");
                           when Aeterna.Still_Learning =>
                              Watching := True;
                              Learn_Again := True;
                              Note ("Intellectus is still learning from the last time; it learns this as soon as it is done.");
                           when others =>
                              null;
                        end case;
                     end if;
                  end;
               end if;
            end;
         end if;
      elsif Word = ":learn" then
         declare
            Ack : constant String := (if Rest'Length > 0 then Aeterna.Teach (Rest) else "");
         begin
            if Rest'Length > 0 and then Ack'Length = 0 then
               Note ("She can't keep that as a fact. She takes sentences such as "
                     & """My dog is called Rex."", ""I live in Lisbon."", ""A quokka is a small wallaby."" "
                     & "or ""Intellectus is a language model."", with more about it after (""It ..."").");
            else
               if Ack'Length > 0 then
                  Note (Ack);
               end if;
               case Aeterna.Learn_In_Background (Home, Force => True) is
                  when Aeterna.Learning_Started =>
                     Watching := True;
                     Note ("Intellectus is learning what you told her, in the background on half the cores; "
                           & "the bar below shows how far it is, and she uses it as soon as it is done. "
                           & "It is kept in " & Home & "/learned, apart from the model.");
                  when Aeterna.Still_Learning =>
                     Watching := True;
                     Learn_Again := True;
                     Note ("Intellectus is still learning from the last time; it learns this as soon as it is done.");
                  when Aeterna.Nothing_To_Learn =>
                     Note ("You haven't told her anything for Intellectus to learn yet.");
                  when Aeterna.Already_Learned =>
                     Note ("Intellectus has already learned what you told her.");
                  when Aeterna.No_Model =>
                     Note ("Intellectus is off, so there is nothing to teach.");
                  when Aeterna.Cannot_Start =>
                     Note ("The learner (bin/aeterna_learn) could not be started.");
               end case;
            end if;
         end;
      elsif Word = ":rules" then
         if Rest'Length > 0 and then Rest /= "on" and then Rest /= "off" then
            Note (":rules takes on or off.");
         elsif Rest = "off" or else (Rest'Length = 0 and then Aeterna.Rules_On) then
            if not Aeterna.Has_Intellectus then
               Note ("Intellectus is not loaded, so the rules stay on.");
            else
               Aeterna.Set_Rules (False);
               Note ("Rules off: Intellectus answers alone, and nothing checks it. "
                     & "To give it a passage, write passage || question. :rules on brings her back.");
               Status := To_Unbounded_String ("Rules off: Intellectus alone, unchecked");
            end if;
         else
            Aeterna.Set_Rules (True);
            Note ("Rules on: Aeterna answers again.");
            Status := To_Unbounded_String ("Ready");
         end if;
      elsif Word = ":why" then
         Why (Rest);
      elsif Word = ":fold" then
         Folded := (if Rest = "on" then True elsif Rest = "off" then False else not Folded);
         Note (if Folded then "Long entries are shortened to two lines; the latest exchange stays whole. :fold off undoes it."
               else "Every entry is shown whole.");
      elsif Word = ":time" then
         if Rest in "minutes" | "seconds" | "date" | "off" then
            Times := Time_Form'Value (Rest);
            Note ("Times in the transcript: " & Rest & ".");
         else
            Note ("Say how: :time minutes, :time seconds, :time date or :time off.");
         end if;
      elsif Word = ":quit" or else Word = ":exit" then
         Quit := True;
      elsif Word = ":clear" then
         Clear_Conversation;
      else
         Note ("There is no command " & Word & ". Type a colon to list them.");
      end if;
      Flush_Command;
   exception
      when Aeterna_Saves.Bad_Save =>
         Note ("That file is damaged, or not a conversation this version can read. It has not been changed.");
         Flush_Command;
      when E : others =>
         Note ("That did not work: "
               & (if Ada.Exceptions.Exception_Message (E)'Length > 0 then Ada.Exceptions.Exception_Message (E)
                  else Ada.Exceptions.Exception_Name (E)) & ".");
         Flush_Command;
   end Command;

   procedure Tell (What : String; Seconds : Duration := 4.0) is
   begin
      Notice := To_Unbounded_String (What);
      Notice_Until := Clock + Seconds;
      Leaving := False;
   end Tell;

   --  Put S in the entry box, the cursor after it. The list of commands
   --  does not open for it: Up and Down go on through the history.
   procedure Fill_Field (S : Unbounded_String) is
   begin
      Field := (Value => S, Cursor => 0);
      End_Of_Line (Field);
      Hidden_For := S;
      Suggested := 1;
   end Fill_Field;

   --  Up and Down: within a text of several rows from row to row, and from
   --  its first or last row on through what was entered before.
   procedure Up_Or_Down (Up : Boolean) is
      S      : constant String := To_String (Field.Value);
      L      : constant Entry_Layout.Layout :=
        Entry_Layout.Lay_Out (S, Field.Cursor, Positive'Max (1, Width (T) - 2));
      Target : constant Integer := L.Cursor_Row + (if Up then -1 else 1);
   begin
      if Target in 1 .. L.Count then
         Field.Cursor := Entry_Layout.Cursor_At (S, L, Target, L.Cursor_Col);
      elsif Up and then Recalled < Natural (History.Length) then
         if Recalled = 0 then
            Draft := Field.Value;
         end if;
         Recalled := Recalled + 1;
         Fill_Field (History (History.Last_Index - Recalled + 1));
      elsif not Up and then Recalled > 0 then
         Recalled := Recalled - 1;
         Fill_Field (if Recalled = 0 then Draft else History (History.Last_Index - Recalled + 1));
      end if;
   end Up_Or_Down;

   --  The text changed: it is what is being typed now, whatever it began as.
   procedure Edited is
   begin
      Recalled := 0;
      Suggested := 1;
   end Edited;

   procedure Keep_In_History (S : Unbounded_String) is
   begin
      Recalled := 0;
      if Length (S) > 1 and then (History.Is_Empty or else History.Last_Element /= S) then
         History.Append (S);
      end if;
   end Keep_In_History;

   procedure Type_In (S : String) is
   begin
      if Length (Field.Value) + S'Length > Max_Message then
         Tell ("Too long for one message (" & Trimmed (Max_Message)
               & " characters at most). Put it in a text file, then :read it.", 8.0);
      else
         Insert (Field, S);
         Edited;
      end if;
   end Type_In;

   --  Start working out a reply; Finish_Answer says it when Replier is done.
   procedure Answer (Msg : String) is
   begin
      Say ("User", You, Msg);
      Back := 0;
      Busy := True;
      Asked_At := Clock;
      Aeterna.Set_Stage (Aeterna.Rules);
      Replier.Ask (Msg, To_String (Previous));
   end Answer;

   --  One message or command, when she is free. A command that erases asks
   --  first.
   procedure Run (Line : String) is
      Space      : constant Natural := Ada.Strings.Fixed.Index (Line, " ");
      First_Word : constant String := (if Space = 0 then Line else Line (Line'First .. Space - 1));
   begin
      if Line'Length > 1 and then Line (Line'First) = ':' then
         if First_Word in ":clear" | ":forget" then
            Asking_For := To_Unbounded_String (First_Word);
         else
            Command (Line);
         end if;
      else
         Answer (Line);
      end if;
   end Run;

   --  Enter: Typed goes out, or in line while she is answering.
   procedure Submit (Typed : String) is
      Flat : String := Typed;
   begin
      --  Pasted lines are one message.
      for C of Flat loop
         if C = ASCII.LF then
            C := ' ';
         end if;
      end loop;
      declare
         --  Trimmed: a trailing space was kept in the save file.
         Msg : constant String := Ada.Strings.Fixed.Trim (Flat, Ada.Strings.Both);
      begin
         if Msg'Length = 0 then
            return;
         end if;
         Keep_In_History (To_Unbounded_String (Ada.Strings.Fixed.Trim (Typed, Ada.Strings.Both)));
         if Msg in ":quit" | ":exit" or else (not Busy and then Waiting.Is_Empty) then
            Run (Msg);
         else
            Waiting.Append (To_Unbounded_String (Msg));
            Back := 0;
         end if;
      end;
   end Submit;

   --  Esc: one step back, and out only when pressed twice with nothing
   --  left to step back from.
   procedure Step_Back is
   begin
      if Length (Field.Value) > 0 then
         --  Up brings it back.
         Keep_In_History (Field.Value);
         Field := (others => <>);
      elsif not Waiting.Is_Empty then
         Fill_Field (Waiting.Last_Element);
         Waiting.Delete_Last;
      elsif Leaving and then Clock < Notice_Until then
         Quit := True;
      else
         Tell ("Press Esc again to leave. The conversation is "
               & (if Length (Saves_Dir) = 0 or else Save_Failed then "NOT saved." else "saved."), 3.0);
         Leaving := True;
      end if;
   end Step_Back;

   --  Where a reply's content came from. Who worded it is said apart: only
   --  By_Model is Intellectus's own say.
   function Source_Name (K : Aeterna.Reply_Kind) return String is
     (case K is
         when Aeterna.By_Rule        => "rule",
         when Aeterna.By_Calculation => "calculation, exact",
         when Aeterna.By_Memory      => "what you told her",
         when Aeterna.By_Document    => "document you gave her",
         when Aeterna.By_Intellectus => "knowledge base, question read by Intellectus",
         when Aeterna.By_Reasoning   => "reasoning over the taxonomy",
         when Aeterna.By_Knowledge   => "knowledge base",
         when Aeterna.By_Plan        => "plan, from your words",
         when Aeterna.By_Model       => "language model alone, unchecked (rules off)",
         when Aeterna.Silent         => "none");

   procedure Finish_Answer (D : Outcome_Data) is
      R    : Aeterna.Response renames D.R;
      Secs : constant Float := Float (Clock - Asked_At);
   begin
      Busy := False;
      Aeterna.Set_Stage (Aeterna.Idle);
      if Length (D.Error) > 0 then
         Note ("Something went wrong inside her on that one, so there is no reply. The fault is hers, not yours. "
               & "What broke: " & To_String (D.Error));
         Status := To_Unbounded_String ("Source: none, an internal error");
         return;
      end if;
      case R.Kind is
         when Aeterna.Silent =>
            Note ("No response. No rule or plan applies to this entry.");
            Status := To_Unbounded_String ("Source: none");
         when others =>
            declare
               By_Model : constant Boolean := Aeterna."=" (R.Kind, Aeterna.By_Model);
               Source   : constant String :=
                 "Source: " & Source_Name (R.Kind)
                 & (if Aeterna.Last_Retold then "  |  worded by Intellectus, checked" else "");
            begin
               if Aeterna.Last_Read_As'Length > 0 then
                  declare
                     Read_As : constant String := Aeterna.Last_Read_As;
                     --  A whole sentence has its own mark inside the quotes.
                     Marked  : constant Boolean :=
                       Read_As'Length > 1 and then Read_As (Read_As'Last - 1) in '.' | '?' | '!';
                  begin
                     Note ("Read " & Read_As & (if Marked then "" else "."));
                  end;
               end if;
               Say ((if By_Model then "Intellectus" else Aeterna.Name), Them, To_String (R.Text),
                    What_Style => Speech, Evidence => Source & ASCII.LF & Aeterna.Last_Evidence);
               if Voice_On then
                  Voice.Speak (To_String (R.Text));
               end if;
               Previous := R.Text;
               Status := To_Unbounded_String (Source & "  |  " & Fixed (Secs) & " s  |  :why");
            end;
      end case;
   end Finish_Answer;

begin
   if Argument_Count not in 1 .. 2 then
      Ada.Text_IO.Put_Line ("usage: aeterna_chat <eternity/prolog> [intellectus.bin]");
      Set_Exit_Status (Failure);
      return;
   end if;
   Hardware.Watch_Disk (Home);
   Aeterna.Start (Argument (1));
   if Argument_Count = 2 and then Ada.Directories.Exists (Argument (2)) then
      begin
         Aeterna.Load_Intellectus (Argument (2));
      exception
         --  Damaged weights: she runs on her rules alone, and says why.
         when E : Intellectus.Network.Format_Error =>
            Weights_Problem := To_Unbounded_String (Ada.Exceptions.Exception_Message (E));
      end;
      declare
         Applied : Boolean;
      begin
         Aeterna.Apply_Learned (Home, Applied);
      end;
      --  A learner from the last session may still be at work.
      Learn_State := Aeterna.Learning_Status (Home);
      Watching := Learn_State.Phase in Aeterna.Preparing | Aeterna.Training;
   end if;
   --  The conversation is written as CommonMark beside the Prolog, in
   --  eternity/transcripts/, one file per session, after every entry.
   declare
      use Ada.Directories;
      Dir : constant String := Home & "/transcripts";

      --  Two windows can open in the same second.
      function Unused (Base, Extension : String) return String is
      begin
         for N in 2 .. 99 loop
            exit when not Exists (Base & Extension);
            if not Exists (Base & "-" & Trimmed (N) & Extension) then
               return Base & "-" & Trimmed (N) & Extension;
            end if;
         end loop;
         return Base & Extension;
      end Unused;
   begin
      if not Exists (Dir) then
         Create_Directory (Dir);
      end if;
      Transcript_Markdown.Open (Unused (Dir & "/eternity-" & Stamps.File_Stamp (Clock), ".md"), Stamps.Long_Date (Clock), Clock_Time);
   exception
      when E : others =>   --  no transcript; the conversation still works
         No_Transcript := To_Unbounded_String (Ada.Exceptions.Exception_Message (E));
   end;
   Note ("Session opened " & Stamps.Long_Date (Clock) & ". Intellectus: "
         & (if not Aeterna.Has_Intellectus then "off (no weights found)"
            elsif Aeterna.Learned_Applied then "on (it reads your questions, with what it learned from you)"
            else "on (it reads your questions)") & ".");
   if Transcript_Markdown.Path'Length > 0 then
      Note ("This conversation is being written as Markdown to "
            & Ada.Directories.Simple_Name (Transcript_Markdown.Path) & " in the transcripts folder.");
   end if;
   --  Conversations are kept in eternity/saves. The most recent one is
   --  continued; with none, a new one begins.
   declare
      use Ada.Directories;
      Dir : constant String := Home & "/saves";
   begin
      if not Exists (Dir) then
         Create_Directory (Dir);
      end if;
      Saves_Dir := To_Unbounded_String (Dir);
      Saved := Listed;
   exception
      when E : others =>   --  no saves; the conversation still works
         Saves_Dir := Null_Unbounded_String;
         No_Saves := To_Unbounded_String (Ada.Exceptions.Exception_Message (E));
   end;
   begin
      if Saved.Is_Empty then
         New_Save (Greet => False);
         Say (Aeterna.Name, Them, "Hello! I'm " & Aeterna.Name & ".", Speech);
      elsif not Claimed (To_String (Saved.First_Element.Path)) then
         --  She keeps what she was told, as with :new; the other window has
         --  the conversation.
         begin
            Remember (Aeterna_Saves.Read (To_String (Saved.First_Element.Path)), Introduction => False);
         exception
            when Aeterna_Saves.Bad_Save => null;
         end;
         New_Save (Greet => False);
         Note ("The last conversation, " & To_String (Saved.First_Element.Name) & ", is open in another window. "
               & "Two windows writing one conversation would undo each other, so this is a new one. "
               & "She knows what you had told her until now.");
         Say (Aeterna.Name, Them, "Hello! I'm " & Aeterna.Name & ".", Speech);
      else
         Load_Save (To_String (Saved.First_Element.Path));
         --  The session was announced above; this is only the hint.
         Note (":load picks another conversation, :new starts one; type a colon for the rest.");
      end if;
      --  Told here: opening a conversation clears the record above.
      Tell_Bad_Files;
      if Length (No_Saves) > 0 then
         Note ("The saves folder cannot be used (" & To_String (No_Saves)
               & "), so nothing said here will be kept.");
      end if;
      if Length (No_Transcript) > 0 then
         Note ("The transcripts folder cannot be used (" & To_String (No_Transcript)
               & "), so there is no Markdown transcript.");
      end if;
      if Length (Weights_Problem) > 0 then
         Note ("Intellectus is off, because its weights cannot be used: " & To_String (Weights_Problem)
               & ". She answers by her rules alone.");
      end if;
   end;
   Status := To_Unbounded_String ("Ready");
   Keys.Enter_With_Paste (T);
   begin
      while not Quit loop
         if Busy then
            declare
               D   : Outcome_Data;
               Got : Boolean;
            begin
               Outcome.Take (D, Got);
               if Got then
                  Finish_Answer (D);
               end if;
            end;
         end if;
         if Watching then
            Learn_State := Aeterna.Learning_Status (Home);
            case Learn_State.Phase is
               when Aeterna.Finished =>
                  --  Not while a reply uses the model.
                  if not Busy then
                     Watching := False;
                     declare
                        Applied : Boolean;
                        Mins    : constant Natural := Natural (Float'Ceiling (Learn_State.Seconds / 60.0));
                     begin
                        Aeterna.Apply_Learned (Home, Applied);
                        if Applied then
                           Note ("✓ Intellectus has finished learning what you told her ("
                                 & Trimmed (Mins) & " min); she uses it from now on.");
                           Status := To_Unbounded_String ("✓ Intellectus learned what you told her");
                        else
                           Note ("Intellectus finished learning, but what it learned could not be read; "
                                 & "see " & Home & "/learned/learning.log.");
                        end if;
                     end;
                     if Learn_Again then
                        Learn_Again := False;
                        if Aeterna."=" (Aeterna.Learn_In_Background (Home, Force => False), Aeterna.Learning_Started) then
                           Watching := True;
                           Note ("Intellectus is now learning what you told her while it was busy.");
                        end if;
                     end if;
                  end if;
               when Aeterna.Stopped =>
                  Watching := False;
                  Learn_Again := False;   --  :learn takes all she was told
                  Note ("Intellectus stopped learning before it finished; see " & Home
                        & "/learned/learning.log. :learn tries again.");
               when Aeterna.Not_Learning =>
                  Watching := False;
               when Aeterna.Preparing | Aeterna.Training =>
                  null;
            end case;
         end if;
         --  The next message in line, unless a question or the list of
         --  conversations is open.
         if not Busy and then not Waiting.Is_Empty and then not Picking and then Length (Asking_For) = 0
           and then not Quit
         then
            declare
               Line : constant String := To_String (Waiting.First_Element);
            begin
               Waiting.Delete_First;
               Run (Line);
            end;
         end if;
         Draw_Frame;
         Keys.Next (T, (if Busy then 80 elsif Quit then 0 else 1000), I);
         --  The wheel moves in a list as the arrows do.
         if I.Kind = Wheel and then (Picking or else Matches'Length > 0) then
            I := (Kind => Key_Press, K => (Code => (if I.Lines > 0 then Up else Down), others => <>), others => <>);
         end if;
         if I.Kind in Key_Press | Paste and then not (I.Kind = Key_Press and then I.K.Code = Esc) then
            Leaving := False;
            Notice := Null_Unbounded_String;
         end if;
         if Length (Asking_For) > 0 then
            if I.Kind = Key_Press then
               if I.K.Code = Char and then I.K.Ctrl and then I.K.Ch = Character'Pos ('c') then
                  Quit := True;
               elsif I.K.Code = Char and then not I.K.Ctrl and then I.K.Ch in Character'Pos ('y') | Character'Pos ('Y') then
                  declare
                     Line : constant String := To_String (Asking_For);
                  begin
                     Asking_For := Null_Unbounded_String;
                     Command (Line);
                  end;
               elsif I.K.Code = Esc
                 or else (I.K.Code = Char and then I.K.Ch in Character'Pos ('n') | Character'Pos ('N'))
               then
                  Asking_For := Null_Unbounded_String;
                  Tell ("Kept. Nothing was erased.");
               end if;
            end if;
         elsif I.Kind = Key_Press and then Picking then
            case I.K.Code is
               when Esc  => Picking := False;
               when Up   => Chosen := (if Chosen > 1 then Chosen - 1 else Chosen);
               when Down => Chosen := (if Chosen < Natural (Choices.Length) then Chosen + 1 else Chosen);
               when Enter =>
                  Picking := False;
                  begin
                     Load_Save (To_String (Choices (Chosen).Path));
                  exception
                     when Aeterna_Saves.Bad_Save =>
                        Note ("That file is damaged, or not a conversation this version can read. It has not been changed.");
                  end;
               when others => null;
            end case;
         elsif I.Kind = Key_Press and then Matches'Length > 0
           and then I.K.Code in Esc | Up | Down | Tab | Enter
         then
            declare
               M    : constant Index_Array := Matches;
               Pick : constant Positive := Positive'Min (Suggested, M'Length);
               C    : constant Command_Info := Commands (M (Pick));
               Typed : constant String := To_String (Field.Value);
               procedure Complete is
               begin
                  Field := (Value  => C.Name & (if Length (C.Args) > 0 then " " else ""),
                            Cursor => Length (C.Name) + (if Length (C.Args) > 0 then 1 else 0));
               end Complete;
            begin
               case I.K.Code is
                  when Esc  => Hidden_For := Field.Value;
                  when Up   => Suggested := (if Pick > 1 then Pick - 1 else Pick);
                  when Down => Suggested := (if Pick < M'Length then Pick + 1 else Pick);
                  when Tab  => Complete;
                  when Enter =>
                     if Typed = To_String (C.Name) or else Ada.Strings.Fixed.Index (To_String (C.Args), "<") = 0 then
                        --  A whole command, or one that needs nothing more: run it.
                        Field := (others => <>);
                        Suggested := 1;
                        Submit (To_String (C.Name));
                     else
                        Complete;   --  :save needs a name first
                     end if;
                  when others => null;
               end case;
            end;
         elsif I.Kind = Paste and then not Picking then
            Type_In (To_String (I.Text));
         elsif I.Kind = Wheel then
            Back := Integer'Max (0, Back + I.Lines);
         elsif I.Kind = Key_Press then
            case I.K.Code is
               when Esc => Step_Back;
               when Char =>
                  if I.K.Ctrl and then I.K.Ch = Character'Pos ('c') then
                     Quit := True;
                  elsif not I.K.Ctrl then
                     Type_In (Fenestra.UTF8.Encode (I.K.Ch));
                  end if;
               when Enter     => Submit (Take (Field));
               when Backspace => Backspace (Field); Edited;
               when Delete    => Delete (Field); Edited;
               when Left      => Move_Left (Field);
               when Right     => Move_Right (Field);
               when Home      => Home (Field);
               when End_Key   => End_Of_Line (Field);
               when Up        => Up_Or_Down (Up => True);
               when Down      => Up_Or_Down (Up => False);
               when Page_Up   => Back := Back + Page;
               when Page_Down => Back := (if Back > Page then Back - Page else 0);
               when others    => null;
            end case;
         end if;
      end loop;
      Voice.Shut_Down;
      --  Intellectus learns what was told, between sessions.
      if not Busy then
         declare
            Started : constant Aeterna.Learning_Start := Aeterna.Learn_In_Background (Home, Force => False);
            pragma Unreferenced (Started);
         begin
            null;
         end;
      end if;
      Keys.Leave_With_Paste (T);
   exception
      when others =>
         Voice.Shut_Down;
         Keys.Leave_With_Paste (T);
         raise;
   end;
end Aeterna_Chat;
