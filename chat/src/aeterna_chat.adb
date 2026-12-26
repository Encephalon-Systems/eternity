--  Talk to Aeterna, the Eternity Edition's assistant: her rules in Prolog
--  (eternity/prolog), which decide and word every reply, and Intellectus,
--  which reads her questions (see package Aeterna). The status line says
--  where each reply came from. The conversation itself is in package
--  Sessions; here is only how it looks on a terminal, and the keys.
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
with Ada.Command_Line;      use Ada.Command_Line;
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
with Aeterna_Saves;
with Sessions;
with Small_Text;            use Small_Text;
with Stamps;
with Entry_Layout;
with Turn_Taking;

with Safeguards;
procedure Aeterna_Chat is
   package Keys renames Fenestra.Terminals.Keys;
   use all type Keys.Input_Kind;
   use all type Turn_Taking.Erasure;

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
   Field    : Text_Input;
   Field_Top : Positive := 1;       --  the first of its rows shown
   Max_Rows    : constant := 5;     --  the most rows the entry box takes
   Max_Message : constant := Sessions.Max_Message;
   --  What was entered, the newest last, for Up. Recalled counts back from
   --  the newest; 0 is what was being typed, kept in Draft meanwhile.
   package Text_Vectors is new Ada.Containers.Vectors (Positive, Unbounded_String);
   History  : Text_Vectors.Vector;
   Recalled : Natural := 0;
   Draft    : Unbounded_String;
   --  Said on the status line until Notice_Until. Leaving: the notice is
   --  that Esc, pressed again, quits.
   Notice       : Unbounded_String;
   Notice_Until : Time := Clock;
   Leaving      : Boolean := False;
   Back     : Natural := 0;   --  lines scrolled back from the newest
   Page     : Positive := 5;  --  the transcript's height at the last draw
   Quit     : Boolean := False;
   I        : Keys.Input;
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
   --  How the transcript is shown (:fold, :time); for this session only.
   Folded : Boolean := False;
   type Time_Form is (Off, Minutes, Seconds, Date);
   Times  : Time_Form := Minutes;
   Suggested   : Positive := 1;                 --  the highlighted command
   Hidden_For  : Unbounded_String;              --  Esc closed the list for this text
   --  In the list :load opens, the one highlighted.
   Chosen  : Positive := 1;
   --  The record as lines Width columns wide: " 23:05  AETERNA  " and then
   --  the text, word-wrapped with a hanging indent.
   --  The messages in line come last, in the colour of a note.
   function Rendered (Width : Natural; From : Positive := 1) return Text is
      function Shown (E : Sessions.Said) return String is
        (case Times is
            when Off     => " ",
            when Minutes => " " & E.Stamp (1 .. 5) & "  ",
            when Seconds => " " & E.Stamp & "  ",
            when Date    => " " & E.Date & " " & E.Stamp (1 .. 5) & "  ");
      Indent : constant Natural :=
        (case Times is when Off => 1, when Minutes => 8, when Seconds => 11, when Date => 19) + Label_Width;
      --  Folded, an entry before the latest exchange is cut to its first
      --  two lines, the second saying how many more there are.
      Latest : constant Natural := (if Folded then Sessions.Last_Asked else 0);
      Room   : constant Natural := (if Width > Indent + 10 then Width - Indent else 10);
      Result : Text;
      Said   : constant Natural := Sessions.Count;
      In_Line : constant String := "waiting";
   begin
      for Index in From .. Said + Sessions.Waiting loop
         declare
            E     : constant Sessions.Said :=
              (if Index <= Said then Sessions.Item (Index)
               else (Stamp => [others => ' '], Date => [others => ' '], Tag => +In_Line,
                     Body_Text => +Sessions.Waiting_Message (Index - Said), Evidence => <>));
            Who   : constant Sessions.Speaker := Sessions.By (E);
            Tag_Style  : constant Style :=
              (case Who is when Sessions.User => You, when Sessions.She => Them, when Sessions.Session => Muted);
            Body_Style : constant Style :=
              (case Who is when Sessions.User => Plain, when Sessions.She => Speech, when Sessions.Session => Muted);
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
               Append (L, Raw ((if Used > 0 then " " else "") & W, Body_Style));
               Used := Used + (if Used > 0 then 1 else 0) + N;
            end Put_Word;
         begin
            Append (L, Raw (Tag & Pad, Tag_Style));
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
      Secs  : constant Float := Float (Clock - Sessions.Asked_At);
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

   function Learning_Line (Room : Natural) return String is
      S     : constant Aeterna.Learning_State := Sessions.Learning_State;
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
      State ("STATE", (if Sessions.Busy then "answering" else "ready")
             & (if H.Self_Threads > 0 then ", " & Trimmed (H.Self_Threads) & " threads" else ""));
      State ("READ", (if not Aeterna.Has_Intellectus then "Intellectus is off"
                       elsif Aeterna.Last_Inference > 0.0
                       then "last one took " & Fixed (Float (Aeterna.Last_Inference)) & " s"
                       else "loaded, not used yet"));
      if Sessions.Learning then
         State ("LEARN", Trimmed (Natural (Sessions.Learning_State.Fraction * 100.0)) & "% done");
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
     (if Length (Field.Value) > 0 then "Clear" elsif Sessions.Waiting > 0 then "Take back" else "Exit");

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
         Latest_From := Sessions.Last_Asked;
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
           & "Enter " & (if Sessions.Busy then "Queue" else "Submit") & "  PgUp/PgDn Scroll  : Commands  Esc " & Esc_Does;
         Room : constant Integer := Rows (5).Width - Keys'Length - 5;
         Shown : constant String :=
           (if Sessions.Busy then Progress_Line (Natural'Max (0, Room))
            elsif Sessions.Learning then Learning_Line (Natural'Max (0, Room))
            elsif Sessions."=" (Sessions.Conversation, Sessions.No_Folder) then "No saves folder; the conversation is not being kept"
            elsif Sessions."=" (Sessions.Conversation, Sessions.Not_Written) then "Could not write the save file; the conversation is not being kept"
            else Sessions.Status);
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
      if not Sessions.Choosing and then Matches'Length > 0 then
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
      if Sessions.Choosing then
         --  The saved conversations, over the transcript.
         declare
            Choices : constant Aeterna_Saves.Info_Vectors.Vector := Sessions.Choices;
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
      if Sessions.Asking = This_Conversation then
         Draw_Question (Frame, "CLEAR THIS CONVERSATION",
                        "Everything in it goes, from the screen and from its save file.",
                        "This cannot be undone.",
                        "She still remembers what you told her about yourself.");
      elsif Sessions.Asking = What_She_Remembers then
         Draw_Question (Frame, "FORGET WHAT YOU TOLD HER",
                        "Your name goes, and what she kept from you: " & Trimmed (Sessions.Remembered)
                        & (if Sessions.Remembered = 1 then " fact or note." else " facts and notes."),
                        "This cannot be undone.",
                        "The conversation itself stays; :clear empties that.");
      end if;
      declare
         Inside : constant Rect := Inner (Box, Rows (4));
      begin
         Draw (T, Frame, Cursor => (Sessions.Asking = Nothing and then not Sessions.Choosing,
                                    Inside.X + Written.Cursor_Col, Inside.Y + Written.Cursor_Row - Field_Top));
      end;
   end Draw_Frame;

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

   --  The commands that change only how things are shown here.
   function Own (Word, Rest : String) return String is
   begin
      if Word = ":fold" then
         Folded := (if Rest = "on" then True elsif Rest = "off" then False else not Folded);
         return (if Folded
                 then "Long entries are shortened to two lines; the latest exchange stays whole. :fold off undoes it."
                 else "Every entry is shown whole.");
      elsif Word = ":time" then
         if Rest in "minutes" | "seconds" | "date" | "off" then
            Times := Time_Form'Value (Rest);
            return "Times in the transcript: " & Rest & ".";
         end if;
         return "Say how: :time minutes, :time seconds, :time date or :time off.";
      end if;
      return "";
   end Own;

   --  Enter: Typed goes out, or in line while she is answering.
   procedure Submit (Typed : String) is
      Msg : constant Unbounded_String := To_Unbounded_String (Ada.Strings.Fixed.Trim (Typed, Ada.Strings.Both));
   begin
      if To_String (Msg) = ":help" or else String'(Head (Msg, 6)) = ":help " then
         --  There is no :help any more; the habit opens the list instead.
         Field := (Value => To_Unbounded_String (":"), Cursor => 1);
         Hidden_For := Null_Unbounded_String;
         Suggested := 1;
      elsif Sessions.Submit (Typed, Own'Access) then
         Keep_In_History (Msg);
         if Sessions.Waiting > 0 then
            Back := 0;
         end if;
      else
         Fill_Field (+Typed);
         Tell ("Too many messages are waiting already. Send it once she has answered some.", 8.0);
      end if;
   end Submit;

   --  What happened in the conversation, for the view and for Up.
   procedure Follow is
      E   : Sessions.Event;
      Got : Boolean;
   begin
      loop
         Sessions.Next_Event (E, Got);
         exit when not Got;
         Back := 0;
         case E is
            when Sessions.Asked | Sessions.Begun => null;
            when Sessions.Opened | Sessions.Emptied =>
               --  Up goes back through what was said in this conversation.
               History.Clear;
               Recalled := 0;
               for I in 1 .. Sessions.Count loop
                  if Sessions."=" (Sessions.By (Sessions.Item (I)), Sessions.User) then
                     History.Append (Sessions.Item (I).Body_Text);
                  end if;
               end loop;
         end case;
      end loop;
   end Follow;

   --  Esc: one step back, and out only when pressed twice with nothing
   --  left to step back from.
   procedure Step_Back is
   begin
      if Length (Field.Value) > 0 then
         --  Up brings it back.
         Keep_In_History (Field.Value);
         Field := (others => <>);
      elsif Sessions.Waiting > 0 then
         Fill_Field (+Sessions.Take_Back);
      elsif Leaving and then Clock < Notice_Until then
         Quit := True;
      else
         Tell ("Press Esc again to leave. The conversation is "
               & (if Sessions."=" (Sessions.Conversation, Sessions.Kept) then "saved." else "NOT saved."), 3.0);
         Leaving := True;
      end if;
   end Step_Back;

begin
   --  The safeguards: she acts in the user's space only, never as root.
   if Safeguards.As_Root then
      Ada.Text_IO.Put_Line ("Aeterna does not run as root.");
      Set_Exit_Status (Failure);
      return;
   end if;
   if Argument_Count not in 1 .. 2 then
      Ada.Text_IO.Put_Line ("usage: aeterna_chat <eternity/prolog> [intellectus.bin]");
      Set_Exit_Status (Failure);
      return;
   end if;
   Sessions.Start (Argument (1), (if Argument_Count = 2 then Argument (2) else ""));
   Hardware.Watch_Disk (Sessions.Home);
   Keys.Enter_With_Paste (T);
   begin
      while not (Quit or else Sessions.Quitting) loop
         Sessions.Step (Own'Access);
         Follow;
         Draw_Frame;
         Keys.Next (T, (if Sessions.Busy then 80 elsif Sessions.Quitting then 0 else 1000), I);
         --  The wheel moves in a list as the arrows do.
         if I.Kind = Wheel and then (Sessions.Choosing or else Matches'Length > 0) then
            I := (Kind => Key_Press, K => (Code => (if I.Lines > 0 then Up else Down), others => <>), others => <>);
         end if;
         if I.Kind in Key_Press | Paste and then not (I.Kind = Key_Press and then I.K.Code = Esc) then
            Leaving := False;
            Notice := Null_Unbounded_String;
         end if;
         if Sessions.Asking /= Nothing then
            if I.Kind = Key_Press then
               if I.K.Code = Char and then I.K.Ctrl and then I.K.Ch = Character'Pos ('c') then
                  Quit := True;
               elsif I.K.Code = Char and then not I.K.Ctrl and then I.K.Ch in Character'Pos ('y') | Character'Pos ('Y') then
                  Sessions.Reply_To_Question (Yes => True, Own => Own'Access);
               elsif I.K.Code = Esc
                 or else (I.K.Code = Char and then I.K.Ch in Character'Pos ('n') | Character'Pos ('N'))
               then
                  Sessions.Reply_To_Question (Yes => False, Own => Own'Access);
                  Tell ("Kept. Nothing was erased.");
               end if;
            end if;
         elsif I.Kind = Key_Press and then Sessions.Choosing then
            case I.K.Code is
               when Esc   => Sessions.Choose (0);
                             Chosen := 1;
               when Up    => Chosen := (if Chosen > 1 then Chosen - 1 else Chosen);
               when Down  => Chosen := (if Chosen < Natural (Sessions.Choices.Length) then Chosen + 1 else Chosen);
               when Enter => Sessions.Choose (Chosen);
                             Chosen := 1;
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
         elsif I.Kind = Paste and then not Sessions.Choosing then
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
      Sessions.Finish;
      Keys.Leave_With_Paste (T);
   exception
      when others =>
         Sessions.Shut_Up;
         Keys.Leave_With_Paste (T);
         raise;
   end;
end Aeterna_Chat;
