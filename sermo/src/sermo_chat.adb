--  Talk to Aeterna, the Eternity Edition's assistant: her rules in Prolog
--  (eternity/prolog/aeterna.pl), Sermo as her voice (see package Aeterna).
--  The status line says where each reply came from: a rule, a plan Sermo
--  chose, or Sermo's own words past every guard. Tab shows what else Sermo
--  proposed.
--
--     sermo_chat <sermo.bin> <eternity/prolog>      (tools/chat.sh finds both)
--
--  Enter sends; Tab shows what Sermo proposed for the last turn, and why each was or was not said; Page
--  Up/Down scroll; Esc or Ctrl+C quits.
with Ada.Calendar;          use Ada.Calendar;
with Ada.Containers.Vectors;
with Ada.Command_Line;      use Ada.Command_Line;
with Ada.Environment_Variables;
with Ada.Strings.Unbounded; use Ada.Strings.Unbounded;
with Ada.Text_IO;
with Fenestra;              use Fenestra;
with Fenestra.Buffers;      use Fenestra.Buffers;
with Fenestra.Geometry;     use Fenestra.Geometry;
with Fenestra.Input;        use Fenestra.Input;
with Fenestra.Layout;       use Fenestra.Layout;
with Fenestra.Terminals;    use Fenestra.Terminals;
with Fenestra.Texts;        use Fenestra.Texts;
with Fenestra.UTF8;
with Fenestra.Widgets;      use Fenestra.Widgets;
with Fenestra.Width_Table;  use Fenestra.Width_Table;
with Aeterna;
with Sermo.Models;          use Sermo.Models;

procedure Sermo_Chat is
   --  An institutional palette: navy bands, slate rules, labels in small
   --  capitals. Body text keeps the terminal's own colour, so it reads on a
   --  light background as on a dark one.
   Navy   : constant Color := Rgb (24, 40, 68);
   Slate  : constant Color := Rgb (96, 112, 136);
   Paper  : constant Color := Rgb (236, 238, 242);
   Band   : constant Style := (Fg => Paper, Bg => Navy, others => <>);
   Band_B : constant Style := (Fg => Paper, Bg => Navy, Bold => True, others => <>);
   Rule   : constant Style := (Fg => Slate, others => <>);
   Muted  : constant Style := (Fg => Slate, others => <>);
   You    : constant Style := (Fg => Slate, Bold => True, others => <>);
   Them   : constant Style := (Fg => Rgb (70, 110, 160), Bold => True, others => <>);
   Label_Width : constant := 9;   --  "AETERNA" and "USER", padded to one column

   M        : Model;
   T        : Terminal;
   --  The record, kept as entries and wrapped to the window on every draw,
   --  so a long entry continues under its text, not under the time.
   type Entry_Line is record
      Stamp      : String (1 .. 5);
      Tag        : Unbounded_String;   --  "AETERNA", "USER", or "" for a note
      Tag_Style  : Style;
      Body_Text  : Unbounded_String;
      Body_Style : Style;
   end record;
   package Entry_Vectors is new Ada.Containers.Vectors (Positive, Entry_Line);
   Record_Log : Entry_Vectors.Vector;
   Field    : Text_Input;
   Back     : Natural := 0;
   Quit     : Boolean := False;
   E        : Event;
   Previous : Unbounded_String;
   Misses   : Natural := 0;   --  questions she has admitted not knowing
   Status   : Unbounded_String := To_Unbounded_String ("Loading…");
   Last     : Candidate_Vectors.Vector;
   Last_In  : Unbounded_String;   --  the turn Last answers

   --  Why Aeterna would or would not say a reply Sermo proposed.
   function Verdict (Input, Reply : String; Score : Float) return String is
   begin
      if Score < Aeterna.FLOOR then
         return "below the floor";
      elsif Aeterna.Plan_Of (Reply)'Length > 0 then
         return (if Aeterna.Plan_Said (Input, Reply)'Length > 0 then "a plan that fits"
                 else "a plan that does not fit this turn");
      elsif Aeterna.Names_Itself (Reply) then
         return "names itself";
      elsif (for some C of Input => C = '?') then
         return "free text never answers a question";
      else
         declare
            Why : constant String := Aeterna.Free_Refusal (Input, Reply);
         begin
            return (if Why'Length = 0 then "passes the guards" else "refused: " & Why);
         end;
      end if;
   end Verdict;

   function Guard_Name return String is
     (case Aeterna.Guards is
        when Aeterna.Full => "full", when Aeterna.Targeted => "targeted", when Aeterna.Off => "off");

   function Fixed (X : Float) return String is
      N : constant Integer := Integer (X * 100.0);
      A : constant Natural := abs N;
      F : constant String := Natural'Image (A mod 100);
   begin
      return (if N < 0 then "-" else "") & Natural'Image (A / 100) (2 .. Natural'Image (A / 100)'Last)
        & "." & (if A mod 100 < 10 then "0" & F (2 .. F'Last) else F (2 .. F'Last));
   end Fixed;

   function Two (N : Natural) return String is
      S : constant String := Natural'Image (N);
   begin
      return (if N < 10 then "0" & S (2 .. S'Last) else S (2 .. S'Last));
   end Two;

   --  "23:05", local time.
   function Clock_Time return String is
      Y : Year_Number; Mo : Month_Number; D : Day_Number; Secs : Day_Duration;
   begin
      Split (Clock, Y, Mo, D, Secs);
      return Two (Natural (Secs) / 3600) & ":" & Two (Natural (Secs) / 60 mod 60);
   end Clock_Time;

   function Month_Name (M : Month_Number) return String is
     (case M is
        when 1 => "January", when 2 => "February", when 3 => "March", when 4 => "April",
        when 5 => "May", when 6 => "June", when 7 => "July", when 8 => "August",
        when 9 => "September", when 10 => "October", when 11 => "November", when 12 => "December");

   --  "22 December 2026", local time.
   function Long_Date return String is
      Y : Year_Number; Mo : Month_Number; D : Day_Number; Secs : Day_Duration;
      Ys : constant String := Year_Number'Image (Year (Clock));
   begin
      Split (Clock, Y, Mo, D, Secs);
      return Natural'Image (D) (2 .. Natural'Image (D)'Last) & " " & Month_Name (Mo) & " " & Ys (2 .. Ys'Last);
   end Long_Date;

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

   --  One entry of the record: "23:05  AETERNA  text".
   procedure Say (Who : String; Who_Style : Style; What : String; What_Style : Style := Plain) is
   begin
      Record_Log.Append (Entry_Line'(Clock_Time, To_Unbounded_String (Upper (Who)), Who_Style,
                          To_Unbounded_String (What), What_Style));
   end Say;

   --  A line of the record that no one said: the session's own notes.
   procedure Note (What : String) is
   begin
      Record_Log.Append (Entry_Line'(Clock_Time, Null_Unbounded_String, Muted, To_Unbounded_String (What), Muted));
   end Note;

   --  The record as lines Width columns wide: " 23:05  AETERNA  " and then
   --  the text, word-wrapped with a hanging indent.
   function Rendered (Width : Natural) return Text is
      Indent : constant Natural := 1 + 5 + 2 + Label_Width;
      Room   : constant Natural := (if Width > Indent + 10 then Width - Indent else 10);
      Result : Text;
   begin
      for E of Record_Log loop
         declare
            Tag   : constant String := To_String (E.Tag);
            Pad   : constant String (1 .. Natural'Max (1, Label_Width - Tag'Length)) := [others => ' '];
            Words : constant String := To_String (E.Body_Text);
            L     : Line := To_Line (" " & E.Stamp & "  ", Muted);
            Used  : Natural := 0;
            First : Positive := Words'First;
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
               if Words (I) = ' ' then
                  if I > First then
                     Put_Word (Words (First .. I - 1));
                  end if;
                  First := I + 1;
               end if;
            end loop;
            if First <= Words'Last then
               Put_Word (Words (First .. Words'Last));
            end if;
            Result.Append (L);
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

   procedure Draw_Frame is
      Frame  : Buffer (Width (T), Height (T));
      Rows   : constant Rect_Array :=
        Split (Area (Frame), Vertical, [Length (1), Length (1), Fill, Length (3), Length (1)]);
      Talk   : Paragraph :=
        (Content => Rendered (Natural'Max (0, Width (T) - 2)), Has_Block => True,
         Frame   => (Titled (" TRANSCRIPT ", Plain_Border) with delta Border_Style => Rule),
         others  => <>);
      Box    : constant Block := (Titled (" ENTRY ", Plain_Border) with delta Border_Style => Rule);
      Inside : constant Rect := Inner (Talk.Frame, Rows (3));
      Cx     : Coord;
   begin
      Set_Style (Frame, Rows (1), Band);
      Set_String (Frame, Rows (1).X + 1, Rows (1).Y, "ETERNITY EDITION  |  " & Upper (Aeterna.Name),
                  Band_B, Rows (1).Width - 2);
      Right (Frame, Rows (1), "Guards: " & Guard_Name & "  |  " & Long_Date, Band);
      Set_String (Frame, Rows (2).X + 1, Rows (2).Y,
                  "Conversational assistant. Rules in Prolog; replies worded by Sermo, a language model, in Ada.",
                  Muted, Rows (2).Width - 2);
      if Inside.Width > 0 then
         declare
            Total : constant Natural := Line_Count (Talk, Inside.Width);
            Lines : constant Natural := (if Total > Inside.Height then Total - Inside.Height else 0);
         begin
            Back := Natural'Min (Back, Lines);
            Talk.Scroll := Lines - Back;
         end;
      end if;
      Render (Talk, Rows (3), Frame);
      Render (Box, Rows (4), Frame);
      Render (Field, Inner (Box, Rows (4)), Frame, Plain, Cx);
      Set_Style (Frame, Rows (5), Band);
      declare
         Keys : constant String := "Enter Submit  Tab Proposals  PgUp/PgDn Scroll  Esc Exit";
         Room : constant Integer := Rows (5).Width - Keys'Length - 5;
      begin
         if Room >= 20 then
            Set_String (Frame, Rows (5).X + 1, Rows (5).Y, To_String (Status), Band, Room);
            Right (Frame, Rows (5), Keys, Band);
         else
            Set_String (Frame, Rows (5).X + 1, Rows (5).Y, To_String (Status), Band, Rows (5).Width - 2);
         end if;
      end;
      Draw (T, Frame, Cursor => (True, Cx, Inner (Box, Rows (4)).Y));
   end Draw_Frame;

   procedure Answer (Msg : String) is
      Start_T : constant Time := Clock;
   begin
      Say ("User", You, Msg);
      Status := To_Unbounded_String ("Processing...");
      Back := 0;
      Draw_Frame;
      declare
         R    : constant Aeterna.Response := Aeterna.Converse (M, Msg, To_String (Previous), Misses);
         Secs : constant Float := Float (Clock - Start_T);
      begin
         Last := Replies (M, Prompt (M, To_String (Previous), Msg), Width => 4, Max_Tokens => 32);
         Last_In := To_Unbounded_String (Msg);
         case R.Kind is
            when Aeterna.Silent =>
               Note ("No response. No rule or plan applies to this entry, and no proposal passed review.");
               Status := To_Unbounded_String ("Source: none  |  Tab lists the proposals declined, with reasons");
            when others =>
               Say (Aeterna.Name, Them, To_String (R.Text));
               Previous := R.Text;
               Status := To_Unbounded_String
                 ("Source: "
                  & (case R.Kind is
                       when Aeterna.By_Rule  => "rule",
                       when Aeterna.By_Reasoning => "reasoning over the taxonomy (Prolog)",
                       when Aeterna.By_Knowledge => "knowledge base, worded by Sermo (" & Fixed (R.Score) & ")",
                       when Aeterna.By_Plan  => "plan, chosen by Sermo (" & Fixed (R.Score) & ")",
                       when Aeterna.By_Sermo => "Sermo (" & Fixed (R.Score) & ")",
                       when Aeterna.Silent   => "none")
                  & "  |  " & Fixed (Secs) & " s");
         end case;
      end;
   end Answer;

begin
   if Argument_Count /= 2 then
      Ada.Text_IO.Put_Line ("usage: sermo_chat <sermo.bin> <eternity/prolog>");
      Set_Exit_Status (Failure);
      return;
   end if;
   Load (M, Argument (1));
   Aeterna.Start (Argument (2));
   declare
      V : constant String := Ada.Environment_Variables.Value ("AETERNA_GUARDS", "targeted");
   begin
      Aeterna.Guards := (if V = "on" then Aeterna.Full elsif V = "off" then Aeterna.Off else Aeterna.Targeted);
   end;
   Note ("Session opened " & Long_Date & ". Guards: " & Guard_Name & ".");
   Say (Aeterna.Name, Them, "Hello! I'm " & Aeterna.Name & ".");
   Status := To_Unbounded_String ("Ready");
   Enter (T);
   begin
      while not Quit loop
         Draw_Frame;
         Next_Event (T, 1000, E);
         if E.Kind = Key_Press then
            case E.K.Code is
               when Esc => Quit := True;
               when Char =>
                  if E.K.Ctrl and then E.K.Ch = Character'Pos ('c') then
                     Quit := True;
                  elsif not E.K.Ctrl then
                     Insert (Field, Fenestra.UTF8.Encode (E.K.Ch));
                  end if;
               when Enter =>
                  declare
                     Msg : constant String := Take (Field);
                  begin
                     if Msg'Length > 0 then
                        Answer (Msg);
                     end if;
                  end;
               when Tab =>
                  for C of Last loop
                     Say ("Sermo", Muted, To_String (C.Text) & "  [score " & Fixed (C.Score) & "; "
                          & Verdict (To_String (Last_In), To_String (C.Text), C.Score) & "]", Muted);
                  end loop;
                  Last.Clear;
               when Backspace => Backspace (Field);
               when Delete    => Delete (Field);
               when Left      => Move_Left (Field);
               when Right     => Move_Right (Field);
               when Home      => Home (Field);
               when End_Key   => End_Of_Line (Field);
               when Page_Up   => Back := Back + 5;
               when Page_Down => Back := (if Back > 5 then Back - 5 else 0);
               when others    => null;
            end case;
         end if;
      end loop;
      Leave (T);
   exception
      when others =>
         Leave (T);
         raise;
   end;
end Sermo_Chat;
