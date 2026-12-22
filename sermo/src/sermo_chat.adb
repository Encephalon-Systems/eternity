--  Talk to Aeterna, the Eternity Edition's assistant. For now she is Sermo
--  with one rule: who she is (package Aeterna) is answered by rule, and a
--  Sermo reply that names itself is passed over. Otherwise there are no
--  plans and no guards yet, so this shows the model itself. Each turn is
--  the beam search Lexi uses (width 4, 32 tokens), with the previous reply
--  as context. The status line shows the reply's mean log-probability per
--  token (Lexi will not use free text below -1.6) and how long it took.
--
--     sermo_chat <sermo.bin>      (tools/chat.sh finds the weights)
--
--  Enter sends; Tab shows the other candidates of the last turn; Page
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
   Floor  : constant Float := -1.6;   --  answer::sermo_reply's FLOOR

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
      Set_String (Frame, 1, Rows (4).Y, To_String (Status) & " · Tab other candidates · Esc quit",
                  Muted, Rows (4).Width);
      Draw (T, Frame, Cursor => (True, Cx, Inner (Box, Rows (3)).Y));
   end Draw_Frame;

   procedure Answer (Msg : String) is
      Start : constant Time := Clock;
   begin
      Say ("You", You, Msg);
      Status := To_Unbounded_String ("Sermo is thinking…");
      Back := 0;
      Draw_Frame;
      Last.Clear;
      declare
         Rule : constant String := Aeterna.Identity_Reply (Msg);
      begin
         if Rule'Length > 0 then
            Say (Aeterna.Name, Them, Rule);
            Previous := To_Unbounded_String (Rule);
            Status := To_Unbounded_String ("answered by rule, not by Sermo");
            return;
         end if;
      end;
      Last := Replies (M, Prompt (M, To_String (Previous), Msg), Width => 4, Max_Tokens => 32);
      declare
         Secs    : constant Float := Float (Clock - Start);
         Skipped : Natural := 0;
      begin
         --  Never let the model give her another name.
         while not Last.Is_Empty and then Aeterna.Names_Itself (To_String (Last.First_Element.Text)) loop
            Last.Delete_First;
            Skipped := Skipped + 1;
         end loop;
         if Last.Is_Empty then
            Say (Aeterna.Name, Them, "(no reply)", Muted);
            Status := To_Unbounded_String ("no reply");
         else
            declare
               Best : constant Candidate := Last.First_Element;
            begin
               Say (Aeterna.Name, Them, To_String (Best.Text));
               Previous := Best.Text;
               Status := To_Unbounded_String
                 ("Sermo, score " & Fixed (Best.Score)
                  & (if Best.Score < Floor then " (below Lexi's floor)" else "")
                  & (if Skipped > 0 then " ·" & Natural'Image (Skipped) & " self-naming passed over" else "")
                  & " · " & Fixed (Secs) & " s");
            end;
         end if;
      end;
   end Answer;

begin
   if Argument_Count /= 1 then
      Ada.Text_IO.Put_Line ("usage: sermo_chat <sermo.bin>");
      Set_Exit_Status (Failure);
      return;
   end if;
   Load (M, Argument (1));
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
                  for K in 2 .. Natural (Last.Length) loop
                     Say ("  also", Muted, To_String (Last (K).Text) & "  (" & Fixed (Last (K).Score) & ")", Muted);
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
