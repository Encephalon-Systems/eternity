--  Talk to Aeterna in a window: a second front end over package Sessions,
--  beside aeterna_chat, which does the same on a terminal. Here is only how
--  it looks (Tabula draws it), the keys and the pointer.
--
--     aeterna_window <eternity/prolog> [intellectus.bin]   (tools/window.sh finds both)
--
--  Enter or Submit sends, and while it is answering puts the message in
--  line; Up brings back earlier messages; Page Up/Down and the wheel scroll;
--  a colon lists the commands; Ctrl+V pastes. Esc steps back, as in
--  aeterna_chat, and leaves when pressed twice; closing the window leaves.
--
--  AETERNA_WINDOW_TEST names a folder for a run without a user: each line
--  of its file "script" is entered in turn, a picture is saved there after
--  each has been answered (0.ppm before the first), and the program leaves.
with Ada.Calendar;               use Ada.Calendar;
with Ada.Command_Line;           use Ada.Command_Line;
with Ada.Containers.Vectors;
with Ada.Environment_Variables;
with Ada.Strings.Fixed;
with Ada.Strings.Unbounded;      use Ada.Strings.Unbounded;
with Ada.Text_IO;
with Aeterna;
with Aeterna_Saves;
with Command_List;               use Command_List;
with Fenestra.Geometry;          use Fenestra.Geometry;
with Fenestra.Layout;            use Fenestra.Layout;
with Fenestra.Widgets;           use Fenestra.Widgets;
with Hardware;
with Safeguards;
with Sessions;
with Small_Text;                 use Small_Text;
with Stamps;
with Tabula;
with Tabula.Canvases;            use Tabula.Canvases;
with Tabula.Fonts;               use Tabula.Fonts;
with Tabula.Widgets;             use Tabula.Widgets;
with Tabula.Windows;             use Tabula.Windows;
with Turn_Taking;

procedure Aeterna_Window is
   use all type Turn_Taking.Erasure;
   use type Sessions.Keeping;
   use type Sessions.Speaker;

   function "+" (S : String) return Unbounded_String renames To_Unbounded_String;

   W    : Window;
   C    : Canvas;
   Look : Tabula.Widgets.Style;
   Size : Natural := 0;              --  of the text, in pixels

   Field    : Fenestra.Widgets.Text_Input;
   Back     : Natural := 0;          --  pixels scrolled back from the newest
   Page     : Positive := 100;       --  the transcript's height at the last draw
   Quit     : Boolean := False;

   package Text_Vectors is new Ada.Containers.Vectors (Positive, Unbounded_String);
   History  : Text_Vectors.Vector;   --  what was entered, for Up
   Recalled : Natural := 0;          --  counted back from the newest; 0 is the draft
   Draft    : Unbounded_String;

   Notice       : Unbounded_String;  --  on the status line until Notice_Until
   Notice_Until : Time := Clock;
   Leaving      : Boolean := False;  --  the notice says that Esc again leaves

   Suggested  : Positive := 1;       --  the highlighted command
   Hidden_For : Unbounded_String;    --  Esc closed the list for this text
   Chosen     : Positive := 1;       --  the highlighted conversation

   --  Where the last draw put what can be clicked; empty when not shown.
   Nowhere    : constant Rect := (others => 0);
   Pointer    : Rect := Nowhere;     --  its place, one pixel large
   Held       : Boolean := False;    --  the button is down
   Submit_At, List_At, Yes_At, No_At : Rect := Nowhere;

   function Over (R : Rect) return Boolean is (Contains (R, Pointer.X, Pointer.Y));
   function State_Of (R : Rect) return Button_State is
     (if not Over (R) then Idle elsif Held then Pressed else Hovered);

   --  The caret blinks, as Scriptor's does: shown for 0.53 seconds, hidden
   --  for as long, and shown again at once by a key or a click. It is kept
   --  shown in a test, so the screenshots do not depend on the time.
   Blink_Time  : constant Duration := 0.53;
   Blink_On    : Boolean := True;
   Blink_Since : Time := Clock;   --  the last key or click

   procedure Tell (What : String; Seconds : Duration := 4.0) is
   begin
      Notice := +What;
      Notice_Until := Clock + Seconds;
   end Tell;

   ------------------------------------------------------------ commands

   type Index_Array is array (Positive range <>) of Positive;

   --  :fold and :time shape the terminal's transcript; not here.
   function Offered (C : Command_Info) return Boolean is (To_String (C.Name) not in ":fold" | ":time");

   --  The commands the typed text could be the start of.
   function Matches return Index_Array is
      Typed  : constant String := To_String (Field.Value);
      Result : Index_Array (Commands'Range);
      N      : Natural := 0;
   begin
      if Typed'Length > 0 and then Typed (Typed'First) = ':' and then Field.Value /= Hidden_For
        and then Ada.Strings.Fixed.Index (Typed, " ") = 0
      then
         for I in Commands'Range loop
            if Offered (Commands (I)) and then Length (Commands (I).Name) >= Typed'Length
              and then Slice (Commands (I).Name, 1, Typed'Length) = Typed
            then
               N := N + 1;
               Result (N) := I;
            end if;
         end loop;
      end if;
      return Result (1 .. N);
   end Matches;

   Hardware_On   : Boolean := True;    --  :hardware, where there is room for it
   Hardware_Fits : Boolean := True;    --  at the last draw

   function Own (Word, Rest : String) return String is
   begin
      if Word = ":hardware" then
         Hardware_On := (if Rest = "on" then True elsif Rest = "off" then False else not Hardware_On);
         return (if not Hardware_On then "The hardware panel is hidden. :hardware on shows it."
                 elsif not Hardware_Fits then "The hardware panel is on, and shows when the window is wider."
                 else "The hardware panel is shown.");
      end if;
      return
     (if Word in ":fold" | ":time" then Word & " is for the terminal; the window shows every entry whole"
         & (if Rest = "" then "." else ", so there is nothing to set.") else "");
   end Own;

   ------------------------------------------------------------- drawing

   function Percent (F : Float) return String is (Trimmed (Natural (Float'Max (0.0, F) * 100.0)) & "%");
   function Degrees (T : Integer) return String is (if T < 0 then "" else "  " & Trimmed (T) & "°C");

   --  Tenths of a gigabyte, as the terminal shows them.
   function GB (B : Long_Float) return String is
      Tenths : constant Natural := Natural (Long_Float'Max (0.0, B) / 1024.0 ** 3 * 10.0);
   begin
      return Trimmed (Tenths / 10) & "." & Trimmed (Tenths mod 10);
   end GB;
   function Of_Total (Used, Total : Long_Float) return String is (GB (Used) & " / " & GB (Total) & " GB");

   procedure Draw_Hardware (Area : Rect) is
      H    : constant Hardware.Snapshot := Hardware.Current;
      Line : constant Positive := Look.Regular.Line_Height * 5 / 4;
      Y    : Natural := Area.Y;

      function Next_Line (High : Positive := Line) return Rect is
         R : constant Rect := Intersection (Area, (Area.X, Y, Area.Width, High));
      begin
         Y := Y + High;
         return R;
      end Next_Line;

      procedure Row (Name : String; Part : Float; Value : String) is
      begin
         Meter (Look, C, Next_Line, Name, Part, Value);
      end Row;

      procedure Say (S : String; Paint : Tabula.Color) is
         R       : constant Rect := Next_Line;
         Ignored : Natural;
      begin
         if not Is_Empty (R) then
            Ignored := Tabula.Widgets.Paragraph (Look, C, R, S, Paint);
         end if;
      end Say;

      --  A cell to each core, as full as the core is busy.
      procedure Cores is
         Per_Row : constant := 12;
         Room    : constant Natural := Area.Width / Per_Row;
         High    : constant Positive := Look.Regular.Line_Height;
         R       : Rect;
      begin
         for I in 1 .. H.Cores loop
            if (I - 1) mod Per_Row = 0 then
               R := Next_Line (High + Look.Unit * 4);
            end if;
            exit when R.Height < High;
            declare
               Load : constant Float := Float'Max (0.0, Float'Min (1.0, H.Core_Load (I)));
               Full : constant Natural := Natural (Load * Float (High));
               Cell : constant Rect := (R.X + (I - 1) mod Per_Row * Room, R.Y, Integer'Max (0, Room - 3 * Look.Unit), High);
            begin
               C.Fill (Cell, Look.Look.Bar);
               C.Fill ((Cell.X, Cell.Y + High - Full, Cell.Width, Full),
                       (if Load >= 0.9 then Look.Look.Hot elsif Load >= 0.7 then Look.Look.Warm else Look.Look.Good));
            end;
         end loop;
         Y := Y + Gap (Look) / 2;
      end Cores;
   begin
      Say (Trimmed (H.Cores) & " threads, load " & Ada.Strings.Fixed.Trim (H.Load_Avg, Ada.Strings.Both), Look.Look.Label);
      Cores;
      Row ("CPU", H.CPU_Load, Percent (H.CPU_Load) & Degrees (H.CPU_Temp));
      if H.Mem_Total > 0.0 then
         Row ("MEM", Float (H.Mem_Used / H.Mem_Total), Of_Total (H.Mem_Used, H.Mem_Total));
      end if;
      if H.GPU_Busy >= 0 then
         Row ("GPU", Float (H.GPU_Busy) / 100.0, Percent (Float (H.GPU_Busy) / 100.0) & Degrees (H.GPU_Temp));
      end if;
      if H.VRAM_Total > 0.0 then
         Row ("VRAM", Float (H.VRAM_Used / H.VRAM_Total), Of_Total (H.VRAM_Used, H.VRAM_Total));
      end if;
      if H.Disk_Total > 0.0 then
         Row ("DISK", Float (H.Disk_Used / H.Disk_Total), Of_Total (H.Disk_Used, H.Disk_Total));
      end if;
      if H.Disk_Busy >= 0.0 then
         Row ("I/O", H.Disk_Busy, Percent (H.Disk_Busy) & Degrees (H.Disk_Temp));
      end if;
      Y := Y + Gap (Look);
      Say ("Aeterna's own share", Look.Look.Label);
      Row ("CPU", H.Self_CPU, Percent (H.Self_CPU));
      if H.Mem_Total > 0.0 then
         Row ("RAM", Float (H.Self_RSS / H.Mem_Total), GB (H.Self_RSS) & " GB");
      end if;
      Say ((if not Aeterna.Has_Intellectus then "Intellectus is off."
            elsif Aeterna.Last_Inference > 0.0
            then "Intellectus read in " & Fixed (Float (Aeterna.Last_Inference)) & " s."
            else "Intellectus is loaded, not used yet."), Look.Look.Label);
   end Draw_Hardware;

   procedure Draw_Transcript (Area : Rect) is
      Said  : constant Natural := Sessions.Count;
      Items : Exchanges (1 .. Said + Sessions.Waiting);
   begin
      for I in Items'Range loop
         if I <= Said then
            declare
               E : constant Sessions.Said := Sessions.Item (I);
            begin
               Items (I) := (Kind => (if Sessions.By (E) = Sessions.User then User
                                      elsif Sessions.By (E) = Sessions.Assistant then Reply else Note),
                             Time => E.Stamp (1 .. 5), Name => E.Tag, Text => E.Body_Text);
            end;
         else
            Items (I) := (Note, "     ", +"waiting", +Sessions.Waiting_Message (I - Said));
         end if;
      end loop;
      Transcript (Look, C, Area, Items, Back);
   end Draw_Transcript;

   --  A panel in the middle of the window, over the rest.
   procedure Popup (Title : String; Width, Height : Natural; Inside : out Rect) is
      Full : constant Rect := C.Bounds;
      WW   : constant Natural := Natural'Min (Width, Full.Width);
      HH   : constant Natural := Natural'Min (Height, Full.Height);
   begin
      Panel (Look, C, ((Full.Width - WW) / 2, (Full.Height - HH) / 2, WW, HH), Title, Inside, Focused => True);
   end Popup;

   procedure Draw_Question (Title, Text, Yes, No : String) is
      G       : constant Positive := Gap (Look);
      Inside  : Rect;
      High    : constant Positive := Field_Height (Look);
      Yes_W   : constant Positive := Button_Width (Look, Yes);
      No_W    : constant Positive := Button_Width (Look, No);
      Ignored : Natural;
   begin
      Popup (Title, 50 * G, 8 * G + 3 * Look.Regular.Line_Height + High, Inside);
      Ignored := Tabula.Widgets.Paragraph (Look, C, Inside, Text, Look.Look.Ink);
      No_At := Intersection (Inside, (Inside.X, Inside.Y + Integer'Max (0, Inside.Height - High), No_W, High));
      Yes_At := Intersection (Inside, (Inside.X + No_W + G, No_At.Y, Yes_W, High));
      Button (Look, C, No_At, No, State_Of (No_At));
      Button (Look, C, Yes_At, Yes, State_Of (Yes_At));
   end Draw_Question;

   function Progress return String is
      Secs : constant Float := Float (Clock - Sessions.Asked_At);
   begin
      return Aeterna.Stage_Label (Aeterna.Current_Stage) & "  " & Fixed (Float'Max (0.0, Secs)) & " s";
   end Progress;

   procedure Draw is
      G     : constant Positive := Gap (Look);
      Parts : constant Rect_Array := Split
        (C.Bounds, Vertical,
         [Length (Bar_Height (Look)), Length (G), Fill, Length (G), Length (Field_Height (Look)), Length (G),
          Length (Bar_Height (Look))]);
      Fits  : constant Boolean := C.Bounds.Width >= 70 * G;
      Wide  : constant Boolean := Hardware_On and then Fits;
      Cols  : constant Rect_Array := Split
        (Parts (3), Horizontal,
         [Length (G), Fill, Length (if Wide then G else 0), Length (if Wide then 28 * G else 0), Length (G)]);
      Word  : constant String := (if Sessions.Busy then "Queue" else "Submit");
      Foot  : constant Rect_Array := Split
        (Parts (5), Horizontal, [Length (G), Fill, Length (G), Length (Button_Width (Look, "Submit")), Length (G)]);
      Asked : constant Turn_Taking.Erasure := Sessions.Asking;
      Open  : constant Boolean := Asked = Nothing and then not Sessions.Choosing;
      Esc   : constant String :=
        (if Length (Field.Value) > 0 then "Clear" elsif Sessions.Waiting > 0 then "Take back" else "Exit");
      Inside : Rect;
   begin
      Hardware_Fits := Fits;
      List_At := Nowhere;
      Yes_At := Nowhere;
      No_At := Nowhere;
      C.Clear (Look.Look.Ground);
      Bar (Look, C, Parts (1), "ETERNITY EDITION  |  AETERNA",
           "Intellectus: " & (if Aeterna.Has_Intellectus then "on" else "off") & "   |   " & Stamps.Long_Date (Clock),
           Strong => True);
      Panel (Look, C, Cols (2), "TRANSCRIPT", Inside);
      Page := Positive'Max (1, Inside.Height * 9 / 10);
      Draw_Transcript (Inside);
      if Wide then
         Panel (Look, C, Cols (4), "HARDWARE", Inside);
         Draw_Hardware (Inside);
      end if;
      Tabula.Widgets.Field (Look, C, Foot (2), Field, Focused => Open, Hint => "Enter a message, or a colon for the commands",
                            Caret_Shown => Blink_On);
      Submit_At := Foot (4);
      Button (Look, C, Submit_At, Word, (if Open then State_Of (Submit_At) else Disabled));
      Bar (Look, C, Parts (7),
           (if Clock < Notice_Until and then Length (Notice) > 0 then To_String (Notice)
            elsif Sessions.Busy then Progress
            elsif Sessions.Learning
            then "Intellectus learning  " & Percent (Sessions.Learning_State.Fraction)
            elsif Sessions.Conversation = Sessions.No_Folder then "No saves folder; the conversation is not being kept"
            elsif Sessions.Conversation = Sessions.Not_Written
            then "Could not write the save file; the conversation is not being kept"
            else Sessions.Status),
           "Enter " & Word & "    Page Up/Down Scroll    : Commands    Esc " & Esc);

      if Open then
         declare
            M : constant Index_Array := Matches;
            R : Rows (M'Range);
            High : constant Natural := Natural'Min (M'Length * Row_Height (Look) + 6 * G, Parts (3).Height);
         begin
            if M'Length > 0 then
               for I in M'Range loop
                  R (I) := (Commands (M (I)).Name & Commands (M (I)).Args, Commands (M (I)).What);
               end loop;
               Suggested := Positive'Min (Suggested, M'Length);
               --  It opens upward from the field.
               Panel (Look, C, (Foot (2).X, Parts (3).Y + Parts (3).Height - High, Foot (2).Width, High), "COMMANDS",
                      List_At, Focused => True);
               Tabula.Widgets.List (Look, C, List_At, R, Suggested);
            end if;
         end;
      elsif Sessions.Choosing then
         declare
            Choices : constant Aeterna_Saves.Info_Vectors.Vector := Sessions.Choices;
            R       : Rows (1 .. Natural (Choices.Length));
         begin
            for I in R'Range loop
               R (I) := (Choices (I).Name,
                         +("last used " & Head (Choices (I).Updated, 16) & ", " & Trimmed (Choices (I).Turns)
                           & (if Choices (I).Turns = 1 then " turn" else " turns")
                           & (if Length (Choices (I).User) > 0 then ", " & To_String (Choices (I).User) else "")));
            end loop;
            Popup ("SAVED CONVERSATIONS     Enter Load    Esc Cancel", 80 * G,
                   Natural'Min (C.Bounds.Height * 3 / 4, R'Length * Row_Height (Look) + 6 * G), List_At);
            Tabula.Widgets.List (Look, C, List_At, R, Chosen);
         end;
      elsif Asked = This_Conversation then
         Draw_Question ("CLEAR THIS CONVERSATION",
                        "Everything in it goes, from the screen and from its save file. This cannot be undone." & ASCII.LF
                        & "Aeterna still remembers what you told it about yourself.",
                        "Clear it (Y)", "Keep it (Esc)");
      else
         Draw_Question ("FORGET WHAT YOU TOLD AETERNA",
                        "Your name goes, and what Aeterna kept from you: " & Trimmed (Sessions.Remembered)
                        & (if Sessions.Remembered = 1 then " fact or note." else " facts and notes.")
                        & " This cannot be undone." & ASCII.LF
                        & "The conversation itself stays; :clear empties that.",
                        "Forget it (Y)", "Keep it (Esc)");
      end if;
   end Draw;

   -------------------------------------------------------------- the user

   procedure Fill_Field (S : Unbounded_String) is
   begin
      Field := (others => <>);
      Insert (Field, To_String (S));
   end Fill_Field;

   procedure Edited is
   begin
      Recalled := 0;
      Suggested := 1;
      Hidden_For := Null_Unbounded_String;
   end Edited;

   --  Typed or pasted. The field is one line; what would make the message
   --  too long is not taken, and that is said.
   procedure Type_In (S : String) is
      One_Line : constant String := [for Ch of S => (if Ch in ASCII.LF | ASCII.CR | ASCII.HT then ' ' else Ch)];
   begin
      if Length (Field.Value) + S'Length > Sessions.Max_Message then
         Tell ("That is too long for one message; put it in a file and use :read.", 8.0);
      else
         Insert (Field, One_Line);
         Edited;
      end if;
   end Type_In;

   procedure Submit (Typed : String) is
      Msg : constant Unbounded_String := +Ada.Strings.Fixed.Trim (Typed, Ada.Strings.Both);
   begin
      if Length (Msg) = 0 then
         return;
      elsif To_String (Msg) = ":help" then
         Fill_Field (+":");
         Edited;
      elsif Sessions.Submit (Typed, Own'Access) then
         History.Append (Msg);
         Recalled := 0;
         Back := 0;
      else
         Fill_Field (+Typed);
         Tell ("Too many messages are waiting already. Send it once Aeterna has answered some.", 8.0);
      end if;
   end Submit;

   procedure Recall (Older : Boolean) is
   begin
      if Recalled = 0 then
         Draft := Field.Value;
      end if;
      if Older and then Recalled < Natural (History.Length) then
         Recalled := Recalled + 1;
      elsif not Older and then Recalled > 0 then
         Recalled := Recalled - 1;
      else
         return;
      end if;
      Fill_Field (if Recalled = 0 then Draft else History (History.Last_Index - Recalled + 1));
      Hidden_For := Field.Value;   --  a recalled command does not open the list
   end Recall;

   procedure Follow is
      E   : Sessions.Event;
      Got : Boolean;
   begin
      loop
         Sessions.Next_Event (E, Got);
         exit when not Got;
         Back := 0;
         if E in Sessions.Opened | Sessions.Emptied then
            History.Clear;
            Recalled := 0;
            for I in 1 .. Sessions.Count loop
               if Sessions.By (Sessions.Item (I)) = Sessions.User then
                  History.Append (Sessions.Item (I).Body_Text);
               end if;
            end loop;
         end if;
      end loop;
   end Follow;

   procedure Step_Back is
   begin
      if Length (Field.Value) > 0 then
         Field := (others => <>);
         Edited;
      elsif Sessions.Waiting > 0 then
         Fill_Field (+Sessions.Take_Back);
      elsif Leaving and then Clock < Notice_Until then
         Quit := True;
      else
         Tell ("Press Esc again to leave. The conversation is "
               & (if Sessions.Conversation = Sessions.Kept then "saved." else "NOT saved."), 3.0);
         Leaving := True;
      end if;
   end Step_Back;

   --  Enter or a click on a command: run it, or complete it when it needs more.
   procedure Take_Command (Which : Positive; Run : Boolean) is
      Name : constant Unbounded_String := Commands (Which).Name;
      Args : constant String := To_String (Commands (Which).Args);
   begin
      if Run and then (Field.Value = Name or else Ada.Strings.Fixed.Index (Args, "<") = 0) then
         Field := (others => <>);
         Edited;
         Submit (To_String (Name));
      else
         Fill_Field (Name & (if Args /= "" then " " else ""));
         Edited;
      end if;
   end Take_Command;

   --  The letter that answered a question comes again as typed text, once
   --  the question is gone: it is not for the entry box.
   Answered_By : Character := ' ';

   procedure Answer (Yes : Boolean) is
   begin
      Sessions.Reply_To_Question (Yes, Own'Access);
      if not Yes then
         Tell ("Kept. Nothing was erased.");
      end if;
   end Answer;

   procedure Load (Which : Natural) is
   begin
      Sessions.Choose (Which);
      Chosen := 1;
   end Load;

   procedure Pressed_Key (E : Event) is
      M : constant Index_Array := Matches;
   begin
      Answered_By := ' ';
      if E.Pressed /= Escape then
         Leaving := False;
      end if;
      if E.Ctrl and then E.Letter = 'c' then
         Quit := True;
      elsif Sessions.Asking /= Nothing then
         if E.Letter in 'y' | 'n' then
            Answered_By := E.Letter;
            Answer (E.Letter = 'y');
         elsif E.Pressed = Escape then
            Answer (False);
         end if;
      elsif Sessions.Choosing then
         case E.Pressed is
            when Escape => Load (0);
            when Enter  => Load (Chosen);
            when Up     => Chosen := Integer'Max (1, Chosen - 1);
            when Down   => Chosen := Integer'Max (1, Integer'Min (Chosen + 1, Natural (Sessions.Choices.Length)));
            when others => null;
         end case;
      elsif M'Length > 0 and then E.Pressed in Escape | Up | Down | Tab | Enter then
         Suggested := Positive'Min (Suggested, M'Length);
         case E.Pressed is
            when Escape => Hidden_For := Field.Value;
            when Up     => Suggested := Integer'Max (1, Suggested - 1);
            when Down   => Suggested := Integer'Min (Suggested + 1, M'Length);
            when others => Take_Command (M (Suggested), Run => E.Pressed = Enter);
         end case;
      else
         case E.Pressed is
            when Escape    => Step_Back;
            when Enter     => Submit (Take (Field));
            when Backspace => Backspace (Field); Edited;
            when Delete    => Delete (Field); Edited;
            when Left      => Move_Left (Field);
            when Right     => Move_Right (Field);
            when Home      => Home (Field);
            when End_Key   => End_Of_Line (Field);
            when Up        => Recall (Older => True);
            when Down      => Recall (Older => False);
            when Page_Up   => Back := Back + Page;
            when Page_Down => Back := Integer'Max (0, Back - Page);
            when others    =>
               if E.Ctrl and then E.Letter = 'v' then
                  Type_In (Clipboard);
               end if;
         end case;
      end if;
   end Pressed_Key;

   --  The button was let go: what it was let go over is what was meant.
   procedure Clicked is
      M : constant Index_Array := Matches;
      N : Natural;
   begin
      if Sessions.Asking /= Nothing then
         if Over (Yes_At) then
            Answer (True);
         elsif Over (No_At) then
            Answer (False);
         end if;
      elsif Sessions.Choosing then
         N := Item_At (Look, List_At, Natural (Sessions.Choices.Length), Chosen, Pointer.X, Pointer.Y);
         if N > 0 then
            Load (N);
         end if;
      elsif M'Length > 0 and then Over (List_At) then
         N := Item_At (Look, List_At, M'Length, Suggested, Pointer.X, Pointer.Y);
         if N > 0 then
            Take_Command (M (N), Run => True);
         end if;
      elsif Over (Submit_At) then
         Submit (Take (Field));
      end if;
   end Clicked;

   procedure Take_In (E : Event) is
   begin
      case E.Kind is
         when Nothing | Redraw => null;
         when Close            => Quit := True;
         when Key_Press        => Pressed_Key (E);
         when Typed            =>
            if Answered_By /= ' ' then
               Answered_By := ' ';
            elsif Sessions.Asking = Nothing and then not Sessions.Choosing then
               Type_In (To_String (E.Text));
            end if;
         when Pointer_Moved    => Pointer := (E.X, E.Y, 1, 1);
         when Button_Down      =>
            Pointer := (E.X, E.Y, 1, 1);
            Held := True;
         when Button_Up        =>
            Pointer := (E.X, E.Y, 1, 1);
            if Held then
               Held := False;
               Clicked;
            end if;
         when Wheel            =>
            if Sessions.Choosing or else Matches'Length > 0 then
               Pressed_Key ((Key_Press, (if E.Up_By > 0.0 then Up else Down), ' ', False, False, False));
            else
               Back := Integer'Max (0, Back + Integer (E.Up_By * 3.0 * Float (Size)));
            end if;
      end case;
   end Take_In;

   ---------------------------------------------------- a run without a user

   Test_Folder : constant String := Ada.Environment_Variables.Value ("AETERNA_WINDOW_TEST", "");
   Script      : Ada.Text_IO.File_Type;
   Shot        : Natural := 0;

   --  After a draw. Saves the picture once it has answered, then enters
   --  the next line. "> " before a line only types it; "esc" is the key.
   procedure Test_Step is
   begin
      if Sessions.Busy or else Sessions.Waiting > 0 then
         return;
      end if;
      C.Save (Test_Folder & "/" & Trimmed (Shot) & ".ppm");
      Shot := Shot + 1;
      if Ada.Text_IO.End_Of_File (Script) then
         Quit := True;
         return;
      end if;
      declare
         Line : constant String := Ada.Text_IO.Get_Line (Script);
      begin
         if Line = "esc" then
            Pressed_Key ((Key_Press, Escape, ' ', False, False, False));
         elsif Line'Length > 2 and then Line (Line'First .. Line'First + 1) = "> " then
            Type_In (Line (Line'First + 2 .. Line'Last));
         else
            Submit (Line);
         end if;
      end;
   end Test_Step;

begin
   if Safeguards.As_Root then
      Ada.Text_IO.Put_Line ("Aeterna does not run as root.");
      Set_Exit_Status (Failure);
      return;
   end if;
   if Argument_Count not in 1 .. 2 then
      Ada.Text_IO.Put_Line ("usage: aeterna_window <eternity/prolog> [intellectus.bin]");
      Set_Exit_Status (Failure);
      return;
   end if;
   --  The window first: without a display nothing has been begun.
   Open (W, "Eternity Edition: Aeterna", 1200, 780);
   if Test_Folder /= "" then
      Ada.Text_IO.Open (Script, Ada.Text_IO.In_File, Test_Folder & "/script");
   end if;
   Sessions.Start (Argument (1), (if Argument_Count = 2 then Argument (2) else ""));
   Hardware.Watch_Disk (Sessions.Home);
   begin
      while not (Quit or else Sessions.Quitting) loop
         Sessions.Step (Own'Access);
         Follow;
         declare
            Wanted : constant Positive := Integer'Max (8, Integer (16.0 * Scale (W)));
         begin
            if Wanted /= Size then
               Size := Wanted;
               Prepare (Look, Size);
            end if;
         end;
         Fit (W, C);
         Draw;
         Show (W, C);
         if Test_Folder /= "" then
            Test_Step;
         end if;
         declare
            --  By the clock, not by events: the window is sent events of its
            --  own that are not the user's.
            Half  : constant Long_Long_Integer := Long_Long_Integer (Blink_Time * 1000);   --  in ms
            function Since return Long_Long_Integer is (Long_Long_Integer ((Clock - Blink_Since) * 1000));
            Flip  : constant Duration := Duration (Half - Since mod Half) / 1000 + 0.005;   --  to the next blink
            E     : Event := Next (W, (if Sessions.Busy or else Test_Folder /= "" then 0.08
                                       elsif Sessions.Quitting then 0.0 else Duration'Min (1.0, Flip)));
         begin
            while E.Kind /= Nothing and then not Quit loop
               if E.Kind in Key_Press | Typed | Button_Down then
                  Blink_Since := Clock;
               end if;
               Take_In (E);
               E := Next (W, 0.0);
            end loop;
            Blink_On := Test_Folder /= "" or else (Since / Half) mod 2 = 0;
         end;
      end loop;
      Sessions.Finish;
   exception
      when others =>
         Sessions.Shut_Up;
         raise;
   end;
end Aeterna_Window;
