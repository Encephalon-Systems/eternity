with Prolog.Atoms;  use Prolog.Atoms;
with Ada.Exceptions;
with Prolog.Errors;
with Stamps;
with Prolog.Engine;
with Prolog.Terms;  use Prolog.Terms;
with Intellectus.Network;
with Intellectus.Reader;
with Intellectus.Network.Learning;
with Ada.Command_Line;
with Ada.Directories;
with Ada.IO_Exceptions;
with Ada.Streams.Stream_IO;
with Ada.Text_IO;
with Ada.Calendar;
with Ada.Real_Time;
with Ada.Strings.Fixed;
with GNAT.OS_Lib;
with Interfaces.C;
with Safe_Files;

package body Aeterna is

   --------------------------------------------------- calling Prolog

   function Atom (S : String) return Cell is (Mk_Atom (Intern (S)));

   function Text (C : Cell) return String is
      D : constant Cell := Deref (C);
   begin
      return (if D.T = Atm then Prolog.Atoms.Name (D.Atom) else "");
   end Text;

   --  After an error in Pred: the bindings and cells it made are undone, as
   --  after an answer, so the next turn starts clean; and it is told on.
   procedure Broke_Off (Pred : String; E : Ada.Exceptions.Exception_Occurrence;
                        Heap : Prolog.Terms.Index; Trail : Natural) with No_Return;
   procedure Broke_Off (Pred : String; E : Ada.Exceptions.Exception_Occurrence;
                        Heap : Prolog.Terms.Index; Trail : Natural)
   is
      use type Ada.Exceptions.Exception_Id;
      What : constant String :=
        (if Ada.Exceptions.Exception_Identity (E) = Prolog.Errors.Thrown'Identity then Prolog.Errors.Ball_Image
         else Ada.Exceptions.Exception_Name (E));
   begin
      Undo_To (Trail);
      Reset_Heap (Heap);
      raise Rule_Error with Pred & ": " & What (What'First .. Integer'Min (What'Last, What'First + 149));
   end Broke_Off;

   --  Run Pred (Args..., Result) once. Found is False if it failed. Holds
   --  what Result was bound to only while Use_Result runs; then the
   --  bindings and the cells made are undone.
   generic
      with procedure Use_Result (Result : Cell);
   procedure Query (Pred : String; Args : Cell_Array; Found : out Boolean);

   procedure Query (Pred : String; Args : Cell_Array; Found : out Boolean) is
      Heap  : constant Prolog.Terms.Index := Heap_Top;
      Trail : constant Natural := Trail_Top;
      R     : constant Cell := New_Var;
      Goal  : constant Cell := Mk_Struct (Intern (Pred), Args & R);
   begin
      Found := Prolog.Engine.Solve_Once (Goal);
      if Found then
         Use_Result (Deref (R));
      end if;
      Undo_To (Trail);
      Reset_Heap (Heap);
   exception
      when E : others => Broke_Off (Pred, E, Heap, Trail);
   end Query;

   --  Pred (Args...) holds; nothing is kept.
   function Holds (Pred : String; Args : Cell_Array) return Boolean is
      Heap  : constant Prolog.Terms.Index := Heap_Top;
      Trail : constant Natural := Trail_Top;
      Ok    : Boolean;
   begin
      Ok := Prolog.Engine.Solve_Once (Mk_Struct (Intern (Pred), Args));
      Undo_To (Trail);
      Reset_Heap (Heap);
      return Ok;
   exception
      when E : others => Broke_Off (Pred, E, Heap, Trail);
   end Holds;

   --  An atom answer, or "".
   function Answer (Pred : String; Args : Cell_Array) return String is
      Result : Unbounded_String;
      procedure Keep (C : Cell) is
      begin
         Result := To_Unbounded_String (Text (C));
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run (Pred, Args, Found);
      return To_String (Result);
   end Answer;

   Started : Boolean := False;

   procedure Start (Prolog_Dir : String) is
   begin
      if Started then
         return;
      end if;
      Prolog.Engine.Initialize;
      Prolog.Engine.Consult (Prolog_Dir & "/unicode.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_data.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_knowledge.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_definitions.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_concepts.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_reason.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_intellectus.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_intellectus_rules.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_ext.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_planets_facts.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_planets.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_math.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_math_ext.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_user.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_memory.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_depends.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_intent.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_typos.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_think.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_grammar.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_turns.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/chronos.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/chronos_ext.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_dates.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_care.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_reading_tables.pl");
      Prolog.Engine.Consult (Prolog_Dir & "/aeterna_readings.pl");
      Started := True;
   end Start;

   function Identity_Reply (Input : String) return String is
     (Answer ("aeterna_identity", [1 => Atom (Input)]));

   function Candidates (Input : String) return Plan_Vectors.Vector is
      Result : Plan_Vectors.Vector;
      procedure Keep (L : Cell) is
      begin
         for C of List_Items (L) loop
            declare
               D : constant Cell := Deref (C);
               N : constant Cell := Deref (Arg (D, 2));
            begin
               Result.Append (Plan_Candidate'(To_Unbounded_String (Text (Arg (D, 1))), Natural (N.Ival)));
            end;
         end loop;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_candidates", [1 => Atom (Input)], Found);
      return Result;
   end Candidates;

   function Fit_Lines (Input : String) return Fit_Vectors.Vector is
      Result : Fit_Vectors.Vector;
      procedure Keep (L : Cell) is
      begin
         for C of List_Items (L) loop
            declare
               D : constant Cell := Deref (C);
            begin
               Result.Append (Fit'(Text (Arg (D, 1)) = "yes", To_Unbounded_String (Text (Arg (D, 2)))));
            end;
         end loop;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_fit_lines", [1 => Atom (Input)], Found);
      return Result;
   end Fit_Lines;

   ------------------------------------------------------------ a turn

   function Chosen (Input : String) return Plan_Vectors.Vector is
      Cands  : constant Plan_Vectors.Vector := Candidates (Input);
      Result : Plan_Vectors.Vector;
   begin
      --  The fullest tier, in the rules' own order.
      for Tier in reverse 0 .. 2 loop
         for C of Cands loop
            if C.Slots = Tier then
               Result.Append (C);
            end if;
         end loop;
         exit when not Result.Is_Empty;
      end loop;
      return Result;
   end Chosen;

   function Has_Question (S : String) return Boolean is
   begin
      for C of S loop
         if C = '?' then
            return True;
         end if;
      end loop;
      return False;
   end Has_Question;

   function Respond (Input : String) return Response is
      Rule : constant String := Identity_Reply (Input);
   begin
      if Rule'Length > 0 then
         return (By_Rule, To_Unbounded_String (Rule));
      end if;
      declare
         Plans : constant Plan_Vectors.Vector := Chosen (Input);
         --  "Thanks for listening. Goodbye.": the farewell is said too,
         --  after the plan the rules put first (a conversation, 2026-12-28).
         Farewell : constant String := "Goodbye! See you soon.";
      begin
         if not Plans.Is_Empty then
            for P of Plans loop
               if To_String (P.Text) = Farewell and then To_String (Plans.First_Element.Text) /= Farewell then
                  return (By_Plan, Plans.First_Element.Text & " " & Farewell);
               end if;
            end loop;
            return (By_Plan, Plans.First_Element.Text);
         end if;
      end;
      return (Silent, Null_Unbounded_String);
   end Respond;

   --  What it knows about the thing the turn asks about: the first of the
   --  rules' wordings of the facts, or "".
   function Knowledge (Input, Previous : String) return String is
      Result : Unbounded_String;
      procedure Keep (L : Cell) is
         Items : constant Cell_Array := List_Items (L);
      begin
         if Items'Length > 0 then
            Result := To_Unbounded_String (Text (Items (Items'First)));
         end if;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_followup_replies", [Atom (Previous), Atom (Input)], Found);
      if not Found then
         Run ("aeterna_knowledge_replies", [1 => Atom (Input)], Found);
      end if;
      return To_String (Result);
   end Knowledge;

   I_Model   : Intellectus.Network.Model;
   I_Loaded  : Boolean := False;
   I_Reading : Unbounded_String;

   I_Path    : Unbounded_String;
   I_Learned : Boolean := False;
   I_Adapter : Intellectus.Network.Learning.Adapter;   --  merged into I_Model when I_Learned

   procedure Load_Intellectus (Path : String) is
   begin
      Intellectus.Network.Load (I_Model, Path);
      I_Path := To_Unbounded_String (Path);
      I_Loaded := True;
      --  What it says it is names Intellectus only when it is loaded.
      if not Holds ("aeterna_set_intellectus", [1 => Atom ("on")]) then
         raise Program_Error with "aeterna_set_intellectus/1 failed";
      end if;
   end Load_Intellectus;

   function Has_Intellectus return Boolean is (I_Loaded);

   function Learned_Path (Home : String) return String is (Home & "/learned/intellectus.dsc");

   function Learned_Fits (Home : String) return Boolean is
      use Ada.Directories;
      P : constant String := Learned_Path (Home);
      F : Ada.Text_IO.File_Type;
   begin
      if not I_Loaded or else not Exists (P) or else not Exists (P & ".model") then
         return False;
      end if;
      Ada.Text_IO.Open (F, Ada.Text_IO.In_File, P & ".model");
      declare
         Print : constant String := Ada.Text_IO.Get_Line (F);
      begin
         Ada.Text_IO.Close (F);
         return Print = Intellectus.Network.Learning.Fingerprint (To_String (I_Path));
      end;
   exception
      when others =>
         return False;
   end Learned_Fits;

   procedure Apply_Learned (Home : String; Applied : out Boolean) is
      use Ada.Directories;
      P : constant String := Learned_Path (Home);
   begin
      Applied := False;
      if not I_Loaded or else not Exists (P) or else not Exists (P & ".model") then
         return;
      end if;
      declare
         F : Ada.Text_IO.File_Type;
      begin
         Ada.Text_IO.Open (F, Ada.Text_IO.In_File, P & ".model");
         declare
            Print : constant String := Ada.Text_IO.Get_Line (F);
         begin
            Ada.Text_IO.Close (F);
            if Print /= Intellectus.Network.Learning.Fingerprint (To_String (I_Path)) then
               return;
            end if;
         end;
      end;
      --  Read it whole before touching the model: a file that does not load
      --  leaves the model as it was.
      declare
         Fresh : Intellectus.Network.Learning.Adapter;
      begin
         Intellectus.Network.Learning.Load (Fresh, I_Model, P);
         if I_Learned then
            Intellectus.Network.Learning.Merge (I_Model, I_Adapter, Sign => -1.0);
            I_Learned := False;
         end if;
         Intellectus.Network.Learning.Merge (I_Model, Fresh);
      end;
      Intellectus.Network.Learning.Load (I_Adapter, I_Model, P);
      I_Learned := True;
      Applied := True;
   exception
      when others =>
         Applied := False;
   end Apply_Learned;

   function Learned_Applied return Boolean is (I_Learned);

   function Teach (Text : String) return String is
      Ack : constant String := Answer ("aeterna_memory_hear", [1 => Atom (Text)]);
   begin
      if Ack'Length > 0 then
         return Ack;
      end if;
      --  A liking is kept with no reply of its own.
      declare
         Late : constant String := Answer ("aeterna_memory_late_ack", [1 => Atom (Text)]);
      begin
         return (if Late'Length > 0 then Late else Keep_Text (Text));
      end;
   end Teach;

   function Keep_Text (Text : String) return String is
     (Answer ("aeterna_memory_note_ack", [1 => Atom (Text)]));

   --  The learner started last, if it is still running (Linux's /proc).
   function Learner_Running (Dir : String) return Boolean is
      use Ada.Directories;
      Pid_File : constant String := Dir & "/learning.pid";
      F        : Ada.Text_IO.File_Type;
   begin
      if not Exists (Pid_File) then
         return False;
      end if;
      Ada.Text_IO.Open (F, Ada.Text_IO.In_File, Pid_File);
      declare
         Pid : constant String := Ada.Text_IO.Get_Line (F);
      begin
         Ada.Text_IO.Close (F);
         if not Exists ("/proc/" & Pid & "/cmdline") then
            return False;
         end if;
         Ada.Text_IO.Open (F, Ada.Text_IO.In_File, "/proc/" & Pid & "/cmdline");
         declare
            Line : constant String := Ada.Text_IO.Get_Line (F);
         begin
            Ada.Text_IO.Close (F);
            return Ada.Strings.Fixed.Index (Line, "aeterna_learn") > 0;
         end;
      end;
   exception
      when others =>
         if Ada.Text_IO.Is_Open (F) then
            Ada.Text_IO.Close (F);
         end if;
         return False;
   end Learner_Running;

   --  Text as the whole of the file Path. Raises Use_Error when it cannot.
   procedure Write_Whole (Path, Text : String) is
      F : Ada.Streams.Stream_IO.File_Type;
   begin
      Ada.Streams.Stream_IO.Create (F, Ada.Streams.Stream_IO.Out_File, Path & ".tmp");
      String'Write (Ada.Streams.Stream_IO.Stream (F), Text);
      Ada.Streams.Stream_IO.Close (F);
      Safe_Files.Replace (Path & ".tmp", Path, Durable => False);
   exception
      when others =>
         Safe_Files.Drop (F, Path & ".tmp");
         raise Ada.IO_Exceptions.Use_Error with "cannot write " & Path;
   end Write_Whole;

   procedure Remove (Path : String) is
      Ok : Boolean;   --  what is not there need not go
   begin
      GNAT.OS_Lib.Delete_File (Path, Ok);
   end Remove;

   function Learning_Status (Home : String) return Learning_State is
      use Ada.Directories;
      Dir    : constant String := Home & "/learned";
      Result : Learning_State;
      F      : Ada.Text_IO.File_Type;
   begin
      if Exists (Dir & "/learning.progress") then
         Ada.Text_IO.Open (F, Ada.Text_IO.In_File, Dir & "/learning.progress");
         declare
            Line : constant String := Ada.Text_IO.Get_Line (F);
            S1   : constant Natural := Ada.Strings.Fixed.Index (Line, " ");
            S2   : constant Natural :=
              (if S1 = 0 then 0 else Ada.Strings.Fixed.Index (Line (S1 + 1 .. Line'Last), " "));
         begin
            Ada.Text_IO.Close (F);
            if S2 > 0 then
               Result.Phase := (if Line (Line'First .. S1 - 1) = "done" then Finished
                                elsif Line (Line'First .. S1 - 1) = "learning" then Training
                                else Preparing);
               --  Within bounds, whatever the file says: the clock may
               --  have been set back since the learner started.
               Result.Fraction := Float'Min (1.0, Float'Max (0.0, Float'Value (Line (S1 + 1 .. S2 - 1))));
               Result.Seconds := Float'Min (1.0E6, Float'Max (0.0, Float'Value (Line (S2 + 1 .. Line'Last))));
            end if;
         end;
      end if;
      --  Stopped: no learner runs, and none has just been started (a new
      --  one writes its process id once it has loaded the model).
      if Result.Phase /= Finished and then Result.Phase /= Not_Learning
        and then not Learner_Running (Dir)
        and then Ada.Calendar."-" (Ada.Calendar.Clock, Modification_Time (Dir & "/learning.progress")) > 15.0
      then
         Result.Phase := Stopped;
      end if;
      return Result;
   exception
      when others =>
         if Ada.Text_IO.Is_Open (F) then
            Ada.Text_IO.Close (F);
         end if;
         return (Phase => (if Learner_Running (Dir) then Preparing else Not_Learning), others => <>);
   end Learning_Status;

   function Learn_In_Background (Home : String; Force : Boolean) return Learning_Start is
      use Ada.Directories;
      Dir     : constant String := Home & "/learned";
      Lessons : constant String := Dir & "/lessons.tsv";
      Told    : Unbounded_String;
      Taught  : Natural := 0;
      procedure Keep (L : Cell) is
      begin
         for Item of List_Items (L) loop
            declare
               S : constant String := Text (Item);
            begin
               Append (Told, S & ASCII.LF);
               if S'Length > 0 and then S (S'Last) /= ASCII.HT then
                  Taught := Taught + 1;
               end if;
            end;
         end loop;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;

      function Old_Lessons return String is
         F      : Ada.Text_IO.File_Type;
         Result : Unbounded_String;
      begin
         if not Exists (Lessons) then
            return "";
         end if;
         Ada.Text_IO.Open (F, Ada.Text_IO.In_File, Lessons);
         while not Ada.Text_IO.End_Of_File (F) loop
            Append (Result, Ada.Text_IO.Get_Line (F) & ASCII.LF);
         end loop;
         Ada.Text_IO.Close (F);
         return To_String (Result);
      end Old_Lessons;
   begin
      if not I_Loaded then
         return No_Model;
      end if;
      if Learner_Running (Dir) then
         return Still_Learning;
      end if;
      Run ("aeterna_memory_lessons", [1 .. 0 => <>], Found);
      if Taught = 0 then
         Remove (Learned_Path (Home));
         Remove (Learned_Path (Home) & ".model");
         Remove (Lessons);
         return Nothing_To_Learn;
      end if;
      --  Unchanged lessons are learned again only for another model: an
      --  adapter fits the model it was trained on and no other.
      --  Nor is a run that was cut short taken for one that finished.
      if not Force and then Learned_Fits (Home) and then Old_Lessons = To_String (Told)
        and then Learning_Status (Home).Phase = Finished
      then
         return Already_Learned;
      end if;
      Create_Path (Dir);
      --  A fresh start for the bar: the last run's "done" must not show,
      --  and the last run's process id is not this one's.
      Remove (Dir & "/learning.pid");
      Write_Whole (Dir & "/learning.progress", "preparing 0.0 0.0" & ASCII.LF);
      Write_Whole (Lessons, To_String (Told));
      declare
         use GNAT.OS_Lib;
         Learner : constant String :=
           Containing_Directory (Full_Name (Ada.Command_Line.Command_Name)) & "/aeterna_learn";
         Setsid  : GNAT.OS_Lib.String_Access := Locate_Exec_On_Path ("setsid");
         Args    : Argument_List :=
           [new String'(Learner), new String'(To_String (I_Path)), new String'(Lessons),
            new String'(Learned_Path (Home))];
         Pid     : Process_Id;
      begin
         if not Exists (Learner) then
            Free (Setsid);
            for A of Args loop
               Free (A);
            end loop;
            return Cannot_Start;
         end if;
         --  Its own session, so closing the terminal does not end it.
         if Setsid /= null then
            Pid := Non_Blocking_Spawn (Setsid.all, Args, Dir & "/learning.log", Err_To_Out => True);
         else
            Pid := Non_Blocking_Spawn (Learner, Args (2 .. 4), Dir & "/learning.log", Err_To_Out => True);
         end if;
         Free (Setsid);
         for A of Args loop
            Free (A);
         end loop;
         if Pid = Invalid_Pid then
            return Cannot_Start;
         end if;
         --  Its number now, not when it has loaded the model: until then a
         --  second learner could be started beside it.
         Write_Whole (Dir & "/learning.pid",
                      Ada.Strings.Fixed.Trim (Integer'Image (Pid_To_Integer (Pid)), Ada.Strings.Left) & ASCII.LF);
         return Learning_Started;
      end;
   exception
      when Ada.IO_Exceptions.Name_Error | Ada.IO_Exceptions.Use_Error =>
         return Cannot_Start;
   end Learn_In_Background;

   --  All that holds what it was told, or was made from it.
   Learned_Files : constant array (1 .. 6) of Unbounded_String :=
     [To_Unbounded_String ("intellectus.dsc"), To_Unbounded_String ("intellectus.dsc.model"),
      To_Unbounded_String ("lessons.tsv"), To_Unbounded_String ("learning.progress"),
      To_Unbounded_String ("learning.pid"), To_Unbounded_String ("learning.log")];

   procedure Forget_Learned (Home : String) is
      function C_Kill (Pid, Signal : Interfaces.C.int) return Interfaces.C.int
        with Import, Convention => C, External_Name => "kill";
      SIGKILL : constant := 9;
      Dir     : constant String := Home & "/learned";
      Ignored : Interfaces.C.int;
   begin
      if Learner_Running (Dir) then
         declare
            F : Ada.Text_IO.File_Type;
         begin
            Ada.Text_IO.Open (F, Ada.Text_IO.In_File, Dir & "/learning.pid");
            Ignored := C_Kill (Interfaces.C.int'Value (Ada.Text_IO.Get_Line (F)), SIGKILL);
            Ada.Text_IO.Close (F);
         exception
            when others =>
               if Ada.Text_IO.Is_Open (F) then
                  Ada.Text_IO.Close (F);
               end if;
         end;
         for Wait in 1 .. 100 loop
            exit when not Learner_Running (Dir);
            delay 0.01;
         end loop;
      end if;
      if I_Learned then
         Intellectus.Network.Learning.Merge (I_Model, I_Adapter, Sign => -1.0);
         I_Learned := False;
      end if;
      for Name of Learned_Files loop
         Remove (Dir & "/" & To_String (Name));
         Remove (Dir & "/" & To_String (Name) & ".tmp");
      end loop;
   end Forget_Learned;

   --------------------------------------------------- what a reply rests on

   E_Rule  : Unbounded_String;   --  the rule that answered
   E_Steps : Unbounded_String;   --  what it answered from, a line each

   procedure Clear_Evidence is
   begin
      E_Rule := Null_Unbounded_String;
      E_Steps := Null_Unbounded_String;
   end Clear_Evidence;

   procedure Cite (Label, What : String) is
   begin
      if Length (E_Steps) > 0 then
         Append (E_Steps, ASCII.LF);
      end if;
      Append (E_Steps, Label & ": " & What);
   end Cite;

   --  A reply, and the rule it came from: "aeterna_math_more/2, aeterna_math_ext.pl".
   function Reply_By (Kind : Reply_Kind; Said, Rule : String) return Response is
   begin
      E_Rule := To_Unbounded_String (Rule);
      return (Kind, To_Unbounded_String (Said));
   end Reply_By;

   I_Thoughts : Unbounded_String;

   --  "What is a quokka?" as "what is a quokka?", to follow "By the way,".
   function Lowered_First (S : String) return String is
     (if S'Length > 0 and then S (S'First) in 'A' .. 'Z'
      then Character'Val (Character'Pos (S (S'First)) + 32) & S (S'First + 1 .. S'Last) else S);
   function Last_Thoughts return String is (To_String (I_Thoughts));

   function Last_Evidence return String is
     (if Length (E_Rule) = 0 then To_String (E_Steps)
      else "Rule: " & To_String (E_Rule)
           & (if Length (E_Steps) = 0 then "" else ASCII.LF & To_String (E_Steps)));

   --  Time spent in the model, for the hardware panel.
   protected Meter is
      procedure Start;
      procedure Stop;
      function Total return Duration;
      function Latest return Duration;
   private
      Running : Boolean := False;
      Since   : Ada.Real_Time.Time := Ada.Real_Time.Time_First;
      Sum     : Duration := 0.0;
      Last    : Duration := 0.0;
   end Meter;

   protected body Meter is
      procedure Start is
      begin
         Running := True;
         Since := Ada.Real_Time.Clock;
      end Start;
      procedure Stop is
      begin
         if Running then
            Last := Ada.Real_Time.To_Duration (Ada.Real_Time."-" (Ada.Real_Time.Clock, Since));
            Sum := Sum + Last;
            Running := False;
         end if;
      end Stop;
      function Total return Duration is
        (if Running then Sum + Ada.Real_Time.To_Duration (Ada.Real_Time."-" (Ada.Real_Time.Clock, Since))
         else Sum);
      function Latest return Duration is (Last);
   end Meter;

   function Inference_Seconds return Duration is (Meter.Total);
   function Last_Inference return Duration is (Meter.Latest);

   function Read_With_Model (Context, Input : String) return String is
   begin
      Meter.Start;
      return Read : constant String := Intellectus.Reader.Reading (I_Model, Context, Input) do
         Meter.Stop;
      end return;
   exception
      when others =>
         Meter.Stop;
         raise;
   end Read_With_Model;

   function Last_Reading return String is (To_String (I_Reading));

   I_Retold : Boolean := False;
   function Last_Retold return Boolean is (I_Retold);

   --  Reply, or Intellectus's retelling of the entry it came from when the
   --  retelling passes Aeterna's check. Rules first: the rules worked out
   --  Reply; Intellectus only says it again, in other words, or is not heard.
   function Own_Words (Input, Reply : String) return String is
   begin
      declare
         Fetched    : constant String := Answer ("aeterna_retelling_entry", [Atom (Input), Atom (Reply)]);
         --  A fact the user told it is retold from its own entry.
         Entry_Text : constant String :=
           (if Fetched'Length > 0 then Fetched else Answer ("aeterna_memory_entry", [1 => Atom (Reply)]));
      begin
         if Entry_Text'Length = 0 then
            return Reply;
         end if;
         Cite ((if Fetched'Length > 0 then "Entry" else "What you told Aeterna"), Entry_Text);
         if not I_Loaded then
            return Reply;
         end if;
         Set_Stage (Reading);
         declare
            Read   : constant String := Read_With_Model ("Entry: " & Entry_Text, Input);
            --  "It's called Lena." for a sister is "She's called Lena.": the
            --  rules know what the word says (aeterna_ext.pl).
            Fixed  : constant String := Answer ("aeterna_retelling_pronoun", [Atom (Entry_Text), Atom (Read)]);
            Retold : constant String := (if Fixed'Length > 0 then Fixed else Read);
         begin
            Set_Stage (Fetching);
            if Retold'Length > 0
              and then Holds ("aeterna_retelling_ok", [Atom (Entry_Text), Atom (Retold)])
            then
               I_Retold := True;
               Cite ("Wording", "Intellectus's own, checked: no word, number or name that the entry lacks");
               return Retold;
            end if;
            Cite ("Wording", "the rules' own; Intellectus's was refused because it did not hold to the entry"
                  & (if Retold'Length > 0 then ": """ & Retold & """" else ""));
         end;
         return Reply;
      end;
   end Own_Words;

   function User_Name (Which : Name_Kind) return String is
     (Answer ("aeterna_user_saved", [1 => Atom (if Which = Memory then "memory" else "intro")]));

   procedure Set_User_Name (Which : Name_Kind; Name : String) is
      Ok : constant Boolean :=
        Holds ("aeterna_user_set", [Atom (if Which = Memory then "memory" else "intro"), Atom (Name)]);
   begin
      pragma Assert (Ok);
   end Set_User_Name;

   procedure Forget_User (Everything : Boolean) is
      Which : constant String := (if Everything then "all" else "intro");
      Ok    : constant Boolean := Holds ("aeterna_user_clear", [1 => Atom (Which)])
        and then Holds ("aeterna_memory_clear", [1 => Atom (Which)]);
   begin
      pragma Assert (Ok);
   end Forget_User;

   function Facts return Fact_Lists.Vector is
      Result : Fact_Lists.Vector;
      procedure Keep (L : Cell) is
      begin
         for Item of List_Items (L) loop
            declare
               S     : constant String := Text (Item);
               Parts : array (1 .. 4) of Unbounded_String;
               P     : Positive := 1;
            begin
               for C of S loop
                  if C = ASCII.HT and then P < 4 then
                     P := P + 1;
                  else
                     Append (Parts (P), C);
                  end if;
               end loop;
               if P = 4 then
                  Result.Append (Fact'(Parts (1), Parts (2), Parts (3), Parts (4)));
               end if;
            end;
         end loop;
      end Keep;
      procedure Run is new Query (Keep);
      Found : Boolean;
   begin
      Run ("aeterna_memory_lines", [1 .. 0 => <>], Found);
      return Result;
   end Facts;

   procedure Restore_Fact (F : Fact) is
      Ok : constant Boolean :=
        Holds ("aeterna_memory_restore",
               [Atom (To_String (F.Subject)), Atom (To_String (F.Relation)),
                Atom (To_String (F.Value)), Atom (To_String (F.Said))]);
   begin
      pragma Assert (Ok);
   end Restore_Fact;

   --  Intellectus reads the question; the rules answer what the reading
   --  names, in their own words. Intellectus only understands: it does not
   --  word answers (note_to_claude.md 4.3). "" unless every step held.
   function Understood (Input, Previous : String) return String is
   begin
      I_Reading := Null_Unbounded_String;
      if not I_Loaded or else not Holds ("aeterna_intellectus_worth_reading", [1 => Atom (Input)]) then
         return "";
      end if;
      Set_Stage (Reading);
      I_Reading := To_Unbounded_String (Read_With_Model ("", Input));
      Set_Stage (Fetching);
      declare
         Said : constant String :=
           Answer ("aeterna_intellectus_reply", [Atom (To_String (I_Reading)), Atom (Input)]);
      begin
         if Said'Length > 0 and then Said /= Previous then
            Cite ("Intellectus read the question as", To_String (I_Reading));
            return Said;
         end if;
         Cite ("Intellectus read the question as", To_String (I_Reading) & " (not used: no rule answered that)");
         return "";
      end;
   end Understood;

   protected Progress is
      procedure Set (S : Stage);
      function Get return Stage;
   private
      Now : Stage := Idle;
   end Progress;

   protected body Progress is
      procedure Set (S : Stage) is
      begin
         Now := S;
      end Set;
      function Get return Stage is (Now);
   end Progress;

   function Current_Stage return Stage is (Progress.Get);
   procedure Set_Stage (S : Stage) is
   begin
      Progress.Set (S);
   end Set_Stage;

   function Converse_Staged (Input, Previous : String; Misses : in out Natural) return Response;

   Rules_Enabled : Boolean := True;

   procedure Set_Rules (On : Boolean) is
   begin
      Rules_Enabled := On;
   end Set_Rules;

   function Rules_On return Boolean is (Rules_Enabled);

   --  Intellectus alone: "passage || question", or the turn by itself.
   --  Whether Text says the same few words over and over: a model that has
   --  lost its way goes round until its context is full.
   function Goes_Round (Text : String) return Boolean is
      Rounds : constant := 4;
   begin
      for Length in 2 .. Integer'Min (80, Text'Length / Rounds) loop
         for From in Text'First .. Text'Last - Length * Rounds + 1 loop
            --  Every character the same as the one Length before it.
            if (for all K in From + Length .. From + Length * Rounds - 1 => Text (K) = Text (K - Length)) then
               return True;
            end if;
         end loop;
      end loop;
      return False;
   end Goes_Round;

   --  What a statement means when its words do not say it plainly: an
   --  idiom, a figure of speech, a word's sense, who is to do what, whom a
   --  pronoun means (aeterna_readings.pl). Silent when no rule reads it.
   --  Read by rule, not by Intellectus, since 2026-12-28 (the owner's
   --  decision): the model no longer learns these.
   function Rule_Reading (Context, Input : String) return Response is
      Ruled : constant String := Answer ("aeterna_reading_said", [Atom (Context), Atom (Input)]);
   begin
      if Ruled'Length = 0 then
         return (Silent, Null_Unbounded_String);
      end if;
      I_Reading := To_Unbounded_String (Ruled);
      Clear_Evidence;
      if Context'Length > 0 then
         Cite ("Passage", Context);
      end if;
      Cite ("Read by rule", Answer ("aeterna_reading_family", [Atom (Context), Atom (Input)]));
      return Reply_By (By_Rule, Ruled, "aeterna_reading_said/3, aeterna_readings.pl");
   end Rule_Reading;

   function Model_Alone (Input : String) return Response is
      Bar : constant Natural := Ada.Strings.Fixed.Index (Input, "||");
      Ctx : constant String :=
        (if Bar = 0 then "" else Ada.Strings.Fixed.Trim (Input (Input'First .. Bar - 1), Ada.Strings.Both));
      Q   : constant String :=
        (if Bar = 0 then Input else Ada.Strings.Fixed.Trim (Input (Bar + 2 .. Input'Last), Ada.Strings.Both));
      --  Idioms, figures of speech, word senses, control and pronoun
      --  reference are read by rule first, with the rules off as well (the
      --  owner's decision, 2026-12-28): the model no longer learns them.
      Ruled  : constant Response := Rule_Reading (Ctx, Q);
   begin
      if Ruled.Kind /= Silent then
         Set_Stage (Done);
         return Ruled;
      end if;
      if not I_Loaded then
         return (By_Model, To_Unbounded_String ("(Intellectus is not loaded.)"));
      end if;
      Set_Stage (Reading);
      declare
         Read : constant String := Read_With_Model (Ctx, Q);
      begin
         I_Reading := To_Unbounded_String (Read);
         Set_Stage (Done);
         Clear_Evidence;
         Cite ("Rules", "off; Intellectus answered alone and nothing checked it");
         if Ctx'Length > 0 then
            Cite ("Passage", Ctx);
         end if;
         return (By_Model, To_Unbounded_String
                   (if Read'Length = 0 then "(no reading: the prompt does not fit its context)"
                    elsif Goes_Round (Read)
                    then "(Intellectus lost its way in that one and repeated itself, so its reply is left out.)"
                    else Read));
      end;
   end Model_Alone;

   --  A turn as it stands, its slips put right or not.
   function Converse_As_Read (Input, Previous : String; Misses : in out Natural) return Response is
      R : Response;
      --  "By the way, what is 8 times 7?": the opener says nothing.
      Plain : constant String := Answer ("aeterna_opener_split", [1 => Atom (Input)]);
   begin
      I_Retold := False;
      Clear_Evidence;
      if Plain'Length > 0 then
         return Converse_As_Read (Plain, Previous, Misses);
      end if;
      Set_Stage (Rules);
      --  "Hello. Do you remember my name?": the greeting is a move of its
      --  own, as in Lexi (aeterna_turns.pl): "Hello!", then the rest
      --  answered. When the rest draws nothing, the whole turn is answered.
      declare
         Rest : constant String := Answer ("aeterna_greeting_split", [1 => Atom (Input)]);
      begin
         if Rest'Length > 0 then
            R := Converse_Staged (Rest, Previous, Misses);
            if R.Kind /= Silent and then Length (R.Text) > 0 then
               R.Text := "Hello! " & R.Text;
               Set_Stage (Done);
               return R;
            end if;
            Set_Stage (Rules);
            Clear_Evidence;
         end if;
      end;
      R := Converse_Staged (Input, Previous, Misses);
      Set_Stage (Done);
      return R;
   exception
      when others =>
         Set_Stage (Done);
         raise;
   end Converse_As_Read;

   I_Read_As : Unbounded_String;
   function Last_Read_As return String is (To_String (I_Read_As));

   function Converse_Turn (Input, Previous : String; Misses : in out Natural) return Response;

   --  A turn, then the question thinking has about it: a word nothing names
   --  ("What is a quokka?"), asked after a plan's reply, in place of a
   --  silence or of "I don't know", once a word (aeterna_think.pl).
   function Converse (Input, Previous : String; Misses : in out Natural) return Response is
      R : Response := Converse_Turn (Input, Previous, Misses);
   begin
      if Rules_Enabled
        and then (R.Kind in Silent | By_Plan
                  or else Ada.Strings.Fixed.Index (To_String (E_Rule), "aeterna_dont_know") = 1)
      then
         declare
            Fixed    : constant String := Answer ("aeterna_typos_fix", [1 => Atom (Input)]);
            Question : constant String :=
              Answer ("aeterna_think_curious", [1 => Atom (if Fixed'Length > 0 then Fixed else Input)]);
         begin
            if Question'Length > 0 then
               if R.Kind = By_Plan then
                  R.Text := R.Text & " By the way, " & Lowered_First (Question);
               else
                  R := Reply_By (By_Thinking, Question, "aeterna_think_curious/2, aeterna_think.pl");
               end if;
            end if;
         end;
      end if;
      return R;
   end Converse;

   function Converse_Turn (Input, Previous : String; Misses : in out Natural) return Response is
   begin
      --  Nothing of the last reply's: its source is not this one's.
      I_Read_As := Null_Unbounded_String;
      I_Retold := False;
      I_Thoughts := Null_Unbounded_String;
      Clear_Evidence;
      --  Someone in danger, or a loss, before anything else, and with the
      --  rules off too: no plan or model answers these (aeterna_care.pl).
      --  "passage || question" is a text to read, not something said.
      if Rules_Enabled or else Ada.Strings.Fixed.Index (Input, "||") = 0 then
         declare
            First : constant String := Answer ("aeterna_care_reply", [1 => Atom (Input)]);
            Care  : constant String :=
              (if First'Length > 0 then First
               else Answer ("aeterna_care_followup", [Atom (Previous), Atom (Input)]));
         begin
            if Care'Length > 0 then
               Set_Stage (Done);
               return Reply_By (By_Rule, Care,
                                (if First'Length > 0 then "aeterna_care_reply/2, aeterna_care.pl"
                                 else "aeterna_care_followup/3, aeterna_care.pl"));
            end if;
         end;
      end if;
      --  The safeguards: a request to act online (an account, a purchase,
      --  a message, a search) is declined as a rule, before anything else
      --  could take it up, with the rules off as well (aeterna_care.pl).
      declare
         Online : constant String := Answer ("aeterna_online_reply", [1 => Atom (Input)]);
      begin
         if Online'Length > 0 then
            Set_Stage (Done);
            return Reply_By (By_Rule, Online, "aeterna_online_reply/2, aeterna_care.pl");
         end if;
      end;
      if not Rules_Enabled then
         return Model_Alone (Input);
      end if;
      --  It thinks before it answers: every word looked up, then the words
      --  of what it found, read as facts (aeterna_think.pl), past its typos.
      Set_Stage (Thinking);
      declare
         Fixed : constant String := Answer ("aeterna_typos_fix", [1 => Atom (Input)]);
      begin
         I_Thoughts := To_Unbounded_String
           (Answer ("aeterna_think_text", [1 => Atom (if Fixed'Length > 0 then Fixed else Input)]));
      end;
      --  The answer to its own question ("What is a quokka?" "It's a small
      --  wallaby."): read as the fact it gives, "A quokka is a small wallaby."
      declare
         Said : constant String := Answer ("aeterna_think_answer", [Atom (Previous), Atom (Input)]);
      begin
         if Said'Length > 0 then
            declare
               R : constant Response := Converse_As_Read (Said, Previous, Misses);
            begin
               if R.Kind /= Silent then
                  I_Read_As := To_Unbounded_String ("that as """ & Said & """");
                  return R;
               end if;
            end;
         end if;
      end;
      --  A remark about it ("You are a jackass.", "Idiot."): answered
      --  before memory, which would keep it as a fact (aeterna_care.pl).
      declare
         Remark : constant String := Answer ("aeterna_remark_reply", [1 => Atom (Input)]);
      begin
         if Remark'Length > 0 then
            Set_Stage (Done);
            return Reply_By (By_Rule, Remark, "aeterna_remark_reply/2, aeterna_care.pl");
         end if;
      end;
      Set_Stage (Rules);
      --  Slips of the keyboard first, then of grammar: a fact would
      --  otherwise be kept with its slips in it. When a reading draws no
      --  answer the one before it is tried, and last the turn as typed.
      declare
         function Or_Else (Fixed, As_It_Was : String) return String is
           (if Fixed'Length > 0 then Fixed else As_It_Was);

         Typed   : constant String := Or_Else (Answer ("aeterna_typos_fix", [1 => Atom (Input)]), Input);
         Grammar : constant String := Or_Else (Answer ("aeterna_grammar_fix", [1 => Atom (Typed)]), Typed);
         --  Asked before the turn is answered: answering can teach it words.
         Slips   : constant String :=
           (if Typed /= Input then Answer ("aeterna_typos_list", [1 => Atom (Input)]) else "");
         Reading : constant String :=
           (if Grammar /= Typed then Answer ("aeterna_grammar_note", [1 => Atom (Typed)]) else "");
         R       : Response;

         --  Whether Text drew an answer (in R).
         function Answered (Text : String) return Boolean is
            Tried : Natural := Misses;
         begin
            R := Converse_As_Read (Text, Previous, Tried);
            return R.Kind /= Silent and then Tried = Misses;
         end Answered;
      begin
         if Grammar /= Typed and then Answered (Grammar) then
            I_Read_As := To_Unbounded_String (Or_Else (Reading, Slips));
            if Slips'Length > 0 then
               Cite ("Read past a typo", Slips);
            end if;
            if Reading'Length > 0 then
               Cite ("Read past the grammar", Reading);
            end if;
            return R;
         elsif Typed /= Input and then Answered (Typed) then
            I_Read_As := To_Unbounded_String (Slips);
            Cite ("Read past a typo", Slips);
            return R;
         end if;
      end;
      return Converse_As_Read (Input, Previous, Misses);
   end Converse_Turn;

   --  A question about a date or the time, answered by Chronos from this
   --  computer's clock (aeterna_dates.pl), or "".
   function Date_Reply (Input : String) return String is
      Y    : Ada.Calendar.Year_Number;
      M    : Ada.Calendar.Month_Number;
      D    : Ada.Calendar.Day_Number;
      Secs : Ada.Calendar.Day_Duration;
   begin
      Ada.Calendar.Split (Ada.Calendar.Clock, Y, M, D, Secs);
      declare
         --  Rounded down: 21:05:59 is still 21:05.
         Minutes : constant Natural := Stamps.Whole_Seconds (Secs) / 60;
         Today   : constant Cell :=
           Mk_Struct (Intern ("date"), [Mk_Int (Long_Long_Integer (Y)), Mk_Int (Long_Long_Integer (M)),
                                        Mk_Int (Long_Long_Integer (D))]);
      begin
         return Answer ("aeterna_date_reply",
                        [Mk_Struct (Intern ("now"), [Today, Mk_Int (Long_Long_Integer (Minutes))]), Atom (Input)]);
      end;
   end Date_Reply;

   --  A question about a text the user gave to learn: Intellectus reads the
   --  passage around the best sentence and its answer is said if it holds to
   --  the passage; else the best sentence is quoted. Silent when no passage
   --  answers.
   function From_The_Passage (Input : String) return Response is
      Passage : constant String := Answer ("aeterna_memory_note_passage_text", [1 => Atom (Input)]);
   begin
      if Passage'Length = 0 then
         return (Silent, Null_Unbounded_String);
      end if;
      Cite ("Passage you gave Aeterna", Passage);
      if I_Loaded then
         Set_Stage (Reading);
         declare
            Read : constant String := Read_With_Model (Passage, Input);
         begin
            if Read'Length > 0
              and then Holds ("aeterna_memory_reading_ok", [Atom (Passage), Atom (Read)])
            then
               I_Retold := True;
               Cite ("Wording", "Intellectus's own, checked against the passage");
               return Reply_By (By_Document, "From what you gave me: " & Read,
                                "aeterna_memory_reading_ok/2, aeterna_memory.pl");
            end if;
            Cite ("Wording", "the passage's own; Intellectus's was refused because it did not hold to it"
                  & (if Read'Length > 0 then ": """ & Read & """" else ""));
         end;
      end if;
      return Reply_By (By_Document,
                       "From what you gave me: "
                       & Answer ("aeterna_memory_note_best_text", [1 => Atom (Input)]),
                       "aeterna_memory_note_best_text/2, aeterna_memory.pl");
   end From_The_Passage;

   function Converse_Staged (Input, Previous : String; Misses : in out Natural) return Response is
      Dated : constant String := Date_Reply (Input);
      --  Arithmetic first, as Lexi's answer does: worked out exactly by
      --  aeterna_math.pl, never worded by a model.
      --  Every turn is heard for a name the user gives ("My name is Joey.").
      Heard : constant Boolean := Holds ("aeterna_user_hear", [1 => Atom (Input)]);
      Ported : constant String := Answer ("aeterna_math_reply", [1 => Atom (Input)]);
      Sum  : constant String :=
        (if Ported'Length > 0 then Ported else Answer ("aeterna_math_more", [1 => Atom (Input)]));
      Named : constant String :=
        (if Sum'Length > 0 then "" else Answer ("aeterna_user_reply", [1 => Atom (Input)]));
      --  What the user told it (aeterna_memory.pl): "Forget my favourite
      --  colour.", "What is my dog called?", then a fact told ("My dog is
      --  called Rex."), kept and acknowledged; a liking is kept silently
      --  and the turn goes on to its plan ("I love rowing.").
      Forgot : constant String :=
        (if Sum'Length > 0 or else Named'Length > 0 then ""
         else Answer ("aeterna_memory_forget_reply", [1 => Atom (Input)]));
      Recall : constant String :=
        (if Sum'Length > 0 or else Named'Length > 0 or else Forgot'Length > 0 then ""
         else Answer ("aeterna_memory_reply", [1 => Atom (Input)]));
      Told : constant String :=
        (if Sum'Length > 0 or else Named'Length > 0 or else Forgot'Length > 0 or else Recall'Length > 0 then ""
         else Answer ("aeterna_memory_hear", [1 => Atom (Input)]));
      Mine : constant String :=
        (if Named'Length > 0 then Named
         elsif Forgot'Length > 0 then Forgot
         elsif Recall'Length > 0 then Own_Words (Input, Recall)
         else Told);
      --  A question about its tastes ("Is there any kind of music you like?").
      Taste : constant String :=
        (if Sum'Length > 0 or else Mine'Length > 0 then ""
         else Answer ("aeterna_taste_reply", [1 => Atom (Input)]));
      Rule : constant String :=
        (if Sum'Length > 0 or else Mine'Length > 0 or else Taste'Length > 0 then ""
         else Answer ("aeterna_rule_reply", [1 => Atom (Input)]));
      --  The solar system, from the planetary science pack: before the
      --  kinds, which would call the planets "kinds of planet".
      Sky : constant String :=
        (if Sum'Length > 0 or else Mine'Length > 0 or else Taste'Length > 0 or else Rule'Length > 0 then ""
         else Answer ("aeterna_planets_reply", [1 => Atom (Input)]));
      --  "What types of bears are there?": the kinds it knows.
      Kinds : constant String :=
        (if Sum'Length > 0 or else Mine'Length > 0 or else Taste'Length > 0 or else Rule'Length > 0
           or else Sky'Length > 0 then ""
         else Answer ("aeterna_kinds_reply", [1 => Atom (Input)]));
   begin
      pragma Assert (Heard);
      if Dated'Length > 0 then
         return Reply_By (By_Calculation, Dated, "aeterna_date_reply/3, aeterna_dates.pl");
      end if;
      if Sum'Length > 0 then
         return Reply_By ((if Holds ("aeterna_math_rounded", [1 => Atom (Sum)]) then By_Rounding else By_Calculation),
                          Sum,
                          (if Ported'Length > 0 then "aeterna_math_reply/2, aeterna_math.pl"
                           else "aeterna_math_more/2, aeterna_math_ext.pl"));
      end if;
      --  A claim the knowledge says is wrong ("A whale is a fish."): doubted
      --  only on a No the reasoner earns (aeterna_think.pl).
      declare
         Doubt : constant String := Answer ("aeterna_think_doubt", [1 => Atom (Input)]);
      begin
         if Doubt'Length > 0 then
            return Reply_By (By_Thinking, Doubt, "aeterna_think_doubt/2, aeterna_think.pl");
         end if;
      end;
      --  "What does that mean?" after a reading that named an idiom.
      declare
         Meant : constant String := Answer ("aeterna_reading_meaning", [Atom (Previous), Atom (Input)]);
      begin
         if Meant'Length > 0 then
            return Reply_By (By_Rule, Meant, "aeterna_reading_meaning/3, aeterna_readings.pl");
         end if;
      end;
      if Mine'Length > 0 then
         return Reply_By (By_Memory, Mine,
                          (if Named'Length > 0 then "aeterna_user_reply/2, aeterna_user.pl"
                           elsif Forgot'Length > 0 then "aeterna_memory_forget_reply/2, aeterna_memory.pl"
                           elsif Recall'Length > 0 then "aeterna_memory_reply/2, aeterna_memory.pl"
                           else "aeterna_memory_hear/2, aeterna_memory.pl"));
      end if;
      if Taste'Length > 0 then
         return Reply_By (By_Rule, Taste, "aeterna_taste_reply/2, aeterna_turns.pl");
      end if;
      if Rule'Length > 0 then
         return Reply_By (By_Rule, Rule, "aeterna_rule_reply/2, aeterna_ext.pl");
      end if;
      if Sky'Length > 0 then
         return Reply_By (By_Knowledge, Sky, "aeterna_planets_reply/2, aeterna_planets.pl");
      end if;
      if Kinds'Length > 0 then
         return Reply_By (By_Knowledge, Kinds, "aeterna_kinds_reply/2, aeterna_ext.pl");
      end if;
      --  What was given to learn, word for word: the sentences that share
      --  most with the question. Intellectus reads them to answer; its
      --  answer is said only if it holds to them, else the sentence is.
      declare
         Partial : constant String := Answer ("aeterna_memory_note_partial", [1 => Atom (Input)]);
      begin
         if Partial'Length > 0 then
            return Reply_By (By_Document, Partial, "aeterna_memory_note_partial/2, aeterna_memory.pl");
         end if;
      end;
      declare
         Given : constant Response := From_The_Passage (Input);
      begin
         if Given.Kind /= Silent then
            return Given;
         end if;
      end;
      declare
         Read : constant String := Understood (Input, Previous);
      begin
         if Read'Length > 0 then
            return Reply_By (By_Intellectus, Own_Words (Input, Read),
                             "aeterna_intellectus_reply/3, aeterna_intellectus_rules.pl");
         end if;
      end;
      --  What Intellectus learned from you, recalled closed-book (its
      --  reading of the question, with the adapter merged): said only when
      --  it repeats, word for word, something you told it.
      --  A request ("Tell me my dog's name.") is not read above: read it
      --  here, for what was learned.
      if I_Learned and then Length (I_Reading) = 0 and then Holds ("amem_note_asked", [1 => Atom (Input)]) then
         Set_Stage (Reading);
         I_Reading := To_Unbounded_String (Read_With_Model ("", Input));
      end if;
      if I_Learned and then Length (I_Reading) > 0
        and then Holds ("aeterna_memory_recall_ok", [1 => Atom (To_String (I_Reading))])
      then
         I_Retold := True;
         Cite ("Wording", "Intellectus's own, from what it learned; checked: you told Aeterna this");
         return Reply_By (By_Memory, To_String (I_Reading), "aeterna_memory_recall_ok/1, aeterna_memory.pl");
      end if;
      Set_Stage (Reasoning);
      --  What thinking worked out from the definitions: a Yes earned by a
      --  chain of is-a facts, where something probably lives. It leaves
      --  alone what the taxonomy knows, which the reasoner below answers.
      declare
         Thought : constant String := Answer ("aeterna_think_reply", [1 => Atom (Input)]);
      begin
         if Thought'Length > 0 then
            return Reply_By (By_Thinking, Thought, "aeterna_think_reply/2, aeterna_think.pl");
         end if;
      end;
      declare
         Verdict : constant String := Answer ("aeterna_isa_reply", [1 => Atom (Input)]);
      begin
         if Verdict'Length > 0 then
            return Reply_By (By_Reasoning, Verdict, "aeterna_isa_reply/2, aeterna_reason.pl");
         end if;
      end;
      Set_Stage (Fetching);
      declare
         Known : constant String := Knowledge (Input, Previous);
      begin
         if Known'Length > 0 then
            return Reply_By (By_Knowledge, Own_Words (Input, Known), "aeterna_knowledge_replies/2, aeterna_ext.pl");
         end if;
      end;
      --  A question about someone the user described, which nothing they
      --  said answers ("What does Rex eat?").
      declare
         Untold : constant String := Answer ("aeterna_memory_untold", [1 => Atom (Input)]);
      begin
         if Untold'Length > 0 then
            return Reply_By (By_Memory, Untold, "aeterna_memory_untold/2, aeterna_memory.pl");
         end if;
      end;
      --  However the question is worded: anything Aeterna knows that it names
      --  (aeterna_topic_reply/2), before plans and before "I don't know".
      declare
         Topic : constant String := Answer ("aeterna_topic_reply", [1 => Atom (Input)]);
      begin
         if Topic'Length > 0 and then Topic /= Previous then
            return Reply_By (By_Knowledge, Own_Words (Input, Topic), "aeterna_topic_reply/2, aeterna_ext.pl");
         end if;
      end;
      --  A statement whose meaning the reading rules work out ("Jonas hit
      --  the sack."): worked out, so before any plan's stock reply.
      declare
         Ruled : constant Response := Rule_Reading ("", Input);
      begin
         if Ruled.Kind /= Silent and then To_String (Ruled.Text) /= Previous then
            return Ruled;
         end if;
      end;
      Set_Stage (Rules);
      declare
         R : constant Response := Respond (Input);
      begin
         if R.Kind /= Silent and then To_String (R.Text) /= Previous then
            E_Rule := To_Unbounded_String (if R.Kind = By_Plan then "aeterna_candidates/2, aeterna.pl"
                                           else "aeterna_identity/2, aeterna.pl");
            return R;
         end if;
      end;
      --  A plain reply to a social question ("How are you?").
      declare
         Stock : constant String := Answer ("aeterna_social_stock", [1 => Atom (Input)]);
      begin
         if Stock'Length > 0 and then Stock /= Previous then
            return Reply_By (By_Rule, Stock, "aeterna_social_stock/2, aeterna_ext.pl");
         end if;
      end;
      --  A liking kept for a plan that did not come ("I love jazz.").
      declare
         Ack : constant String := Answer ("aeterna_memory_late_ack", [1 => Atom (Input)]);
      begin
         if Ack'Length > 0 then
            return Reply_By (By_Memory, Ack, "aeterna_memory_late_ack/2, aeterna_memory.pl");
         end if;
      end;
      --  "I am going to conduct a test.": asked about, when nothing else
      --  had a reply (aeterna_intent.pl).
      declare
         Intent : constant String := Answer ("aeterna_intent_reply", [1 => Atom (Input)]);
      begin
         if Intent'Length > 0 and then Intent /= Previous then
            return Reply_By (By_Rule, Intent, "aeterna_intent_reply/2, aeterna_intent.pl");
         end if;
      end;
      --  A question asking for information that nothing answered is
      --  admitted; any other turn (a statement, a request, an offer, a
      --  social question with no stock reply) gets no reply.
      if not Has_Question (Input)
        or else not Holds ("aeterna_info_question", [1 => Atom (Input)])
      then
         return (Silent, Null_Unbounded_String);
      end if;
      Misses := Misses + 1;
      return Reply_By (By_Rule, Answer ("aeterna_dont_know", [1 => Mk_Int (Long_Long_Integer (Misses))]),
                       "aeterna_dont_know/2, aeterna_ext.pl: nothing Aeterna has answers this");
   end Converse_Staged;

end Aeterna;
