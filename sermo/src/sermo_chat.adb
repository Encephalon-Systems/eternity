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
with Ada.Command_Line;      use Ada.Command_Line;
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
   Accent : constant Color := Rgb (120, 170, 255);
   Muted  : constant Style := (Fg => Rgb (140, 140, 150), Italic => True, others => <>);
   You    : constant Style := (Fg => Rgb (255, 200, 120), Bold => True, others => <>);
   Them   : constant Style := (Fg => Accent, Bold => True, others => <>);

   M        : Model;
   T        : Terminal;
   Log      : Text;
   Field    : Text_Input;
   Back     : Natural := 0;
   Quit     : Boolean := False;
   E        : Event;
   Previous : Unbounded_String;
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

   function Fixed (X : Float) return String is
      N : constant Integer := Integer (X * 100.0);
      A : constant Natural := abs N;
      F : constant String := Natural'Image (A mod 100);
   begin
      return (if N < 0 then "-" else "") & Natural'Image (A / 100) (2 .. Natural'Image (A / 100)'Last)
        & "." & (if A mod 100 < 10 then "0" & F (2 .. F'Last) else F (2 .. F'Last));
   end Fixed;

   procedure Say (Who : String; Who_Style : Style; What : String; What_Style : Style := Plain) is
      L : Line := To_Line (Who & ": ", Who_Style);
   begin
      Append (L, Raw (What, What_Style));
      Log.Append (L);
   end Say;

   procedure Draw_Frame is
      Frame  : Buffer (Width (T), Height (T));
      Rows   : constant Rect_Array :=
        Split (Area (Frame), Vertical, [Length (1), Fill, Length (3), Length (1)]);
      Talk   : Paragraph :=
        (Content => Log, Has_Block => True,
         Frame   => (Titled (" " & Aeterna.Name & " ", Rounded) with delta Border_Style => (Fg => Accent, others => <>)),
         others  => <>);
      Box    : constant Block :=
        (Titled (" You ", Rounded) with delta Border_Style => (Fg => Accent, others => <>));
      Inside : constant Rect := Inner (Talk.Frame, Rows (2));
      Cx     : Coord;
   begin
      Set_Style (Frame, Rows (1), (Bg => Rgb (40, 44, 60), others => <>));
      Set_String (Frame, 1, Rows (1).Y, "Eternity · " & Aeterna.Name & " · Sermo, running in Ada",
                  (Fg => White, Bg => Rgb (40, 44, 60), Bold => True, others => <>), Rows (1).Width);
      if Inside.Width > 0 then
         declare
            Total : constant Natural := Line_Count (Talk, Inside.Width);
            Lines : constant Natural := (if Total > Inside.Height then Total - Inside.Height else 0);
         begin
            Back := Natural'Min (Back, Lines);
            Talk.Scroll := Lines - Back;
         end;
      end if;
      Render (Talk, Rows (2), Frame);
      Render (Box, Rows (3), Frame);
      Render (Field, Inner (Box, Rows (3)), Frame, Plain, Cx);
      Set_String (Frame, 1, Rows (4).Y, To_String (Status) & " · Tab Sermo's proposals · Esc quit",
                  Muted, Rows (4).Width);
      Draw (T, Frame, Cursor => (True, Cx, Inner (Box, Rows (3)).Y));
   end Draw_Frame;

   procedure Answer (Msg : String) is
      Start_T : constant Time := Clock;
   begin
      Say ("You", You, Msg);
      Status := To_Unbounded_String ("thinking…");
      Back := 0;
      Draw_Frame;
      declare
         R    : constant Aeterna.Response := Aeterna.Respond (M, Msg, To_String (Previous));
         Secs : constant Float := Float (Clock - Start_T);
      begin
         Last := Replies (M, Prompt (M, To_String (Previous), Msg), Width => 4, Max_Tokens => 32);
         Last_In := To_Unbounded_String (Msg);
         case R.Kind is
            when Aeterna.Silent =>
               Say (Aeterna.Name, Them, "(no reply: no plan fits this turn, and none of Sermo's replies passed her guards)", Muted);
               Status := To_Unbounded_String ("silent · Tab shows what Sermo proposed and why each was refused");
            when others =>
               Say (Aeterna.Name, Them, To_String (R.Text));
               Previous := R.Text;
               Status := To_Unbounded_String
                 ((case R.Kind is
                     when Aeterna.By_Rule  => "by rule",
                     when Aeterna.By_Plan  => "a plan, chosen by Sermo (score " & Fixed (R.Score) & ")",
                     when Aeterna.By_Sermo => "Sermo's own words, past every guard (score " & Fixed (R.Score) & ")",
                     when Aeterna.Silent   => "")
                  & " · " & Fixed (Secs) & " s");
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
   Say (Aeterna.Name, Them, "Hello! I'm " & Aeterna.Name & ".");
   Status := To_Unbounded_String ("ready");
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
                     Say ("  Sermo", Muted, To_String (C.Text) & "  (" & Fixed (C.Score) & ": "
                          & Verdict (To_String (Last_In), To_String (C.Text), C.Score) & ")", Muted);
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
