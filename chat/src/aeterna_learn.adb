--  aeterna_learn MODEL LESSONS ADAPTER
--  aeterna_learn --check MODEL
--  aeterna_learn --try MODEL ADAPTER CONTEXT INPUT
--
--  Trains the adapter Intellectus keeps apart from its model (see
--  Intellectus.Network.Learning) on LESSONS, and writes it to ADAPTER,
--  with the model's fingerprint in ADAPTER & ".model". The model file is
--  only read. The chat runs this between sessions; it uses half the
--  physical cores (Discere.Parallel).
--
--  LESSONS: one per line, context TAB input TAB reply. An empty reply is a
--  replay lesson: the model's own reading before any learning, so what it
--  already did is kept while it learns the rest.
--
--  Progress goes to learning.progress beside ADAPTER, rewritten as it
--  goes: "preparing|learning <fraction of the whole> <seconds so far>",
--  then "done <seconds>". The chat draws its bar from it.
--
--  --check: an adapter that has learned nothing must read exactly as the
--  model does; prints the largest difference in log-probability.
--  --try: the reading of INPUT after CONTEXT, without and with ADAPTER.
with Safe_Files;
with Ada.Command_Line;     use Ada.Command_Line;
with Ada.Text_IO;          use Ada.Text_IO;
with Ada.Strings.Fixed;
with Ada.Containers.Vectors;
with Ada.Directories;
with Ada.Calendar;
with Ada.Environment_Variables;
with Ada.Strings;
with GNAT.OS_Lib;
with Intellectus;          use Intellectus;
with Intellectus.Vocab;    use Intellectus.Vocab;
with Intellectus.Network;  use Intellectus.Network;
with Intellectus.Network.Learning;
with Intellectus.Reader;
with Discere;

with Safeguards;
procedure Aeterna_Learn is

   package L renames Intellectus.Network.Learning;

   --  Passes over the lessons: at most 8, fewer when they are many or long
   --  (a text file's notes), so a run stays near Token_Budget tokens of
   --  training (about 25 minutes on half of six cores); at least 2. A
   --  closed-book lesson (no context: Intellectus must remember, not
   --  read) is short, and needs more passes, so it comes Closed_Weight
   --  times in each. Replay lessons come once a pass and do not count
   --  against the budget: more of them must not mean less learning.
   Most_Epochs   : constant := 8;
   Step_Budget   : constant := 900;   --  lessons, for the first estimate
   Token_Budget  : constant := 36_000;
   Closed_Weight : constant := 3;
   --  Then closed-book lessons alone, until each has come this many times:
   --  remembering takes more passes than retelling.
   Closed_Passes : constant := 24;
   Epochs        : Positive := Most_Epochs;
   Batch  : constant := 4;
   Rate   : constant := 2.0E-3;

   M : Model;

   procedure Check is
      A : L.Adapter;
      V : constant Intellectus.Vocab.Vocabulary := Intellectus.Network.Vocabulary (M);
      P : constant Ids := Intellectus.Reader.Prompt
        (V, "Entry: Your dog is called Rex.", "What is my dog called?");
      R : Ids;
   begin
      L.Create (A, M);
      R.Append (STOP);
      declare
         Pr   : L.Prepared := L.Prepare (M, (Prompt => P, Reply => R));
         Mine : constant Discere.Real_Array := L.Last_Log_Probs (A, M, Pr);
         Base : constant Discere.Real_Array := Next_Log_Probs (M, P);
         Worst : Float := 0.0;
      begin
         for I in Mine'Range loop
            Worst := Float'Max (Worst, abs (Mine (I) - Base (I - Mine'First + Base'First)));
         end loop;
         Put_Line ("largest difference from the model:" & Float'Image (Worst));
         L.Release (Pr);
         if Worst > 1.0E-2 then
            Set_Exit_Status (Failure);
         end if;
      end;
   end Check;

   function Gcd (A, B : Natural) return Natural is (if B = 0 then A else Gcd (B, A mod B));

   package Lesson_Vectors is new Ada.Containers.Vectors (Positive, L.Prepared, L."=");
   package Index_Vectors is new Ada.Containers.Vectors (Positive, Positive);

   procedure Learn (Lessons, Adapter_Path : String) is
      use type Ada.Calendar.Time;
      V    : constant Intellectus.Vocab.Vocabulary := Intellectus.Network.Vocabulary (M);
      F    : File_Type;
      Set  : Lesson_Vectors.Vector;
      Order : Index_Vectors.Vector;   --  a pass: Set's indices, closed-book ones repeated
      Closed : Index_Vectors.Vector;  --  the closed-book lessons
      Replays : Index_Vectors.Vector;  --  the replay lessons (no reply given)
      Extra  : Natural := 0;          --  closed-book passes after the full ones
      A    : L.Adapter;
      Started  : constant Ada.Calendar.Time := Ada.Calendar.Clock;
      Progress : constant String :=
        Ada.Directories.Containing_Directory (Adapter_Path) & "/learning.progress";
      Count_In : Natural := 0;   --  lessons in the file
      Work, Done_Work : Natural := 0;

      --  Rewritten whole (a temporary file renamed over it), so the chat
      --  never reads half a line.
      procedure Report (Phase : String) is
         G   : File_Type;
         Tmp : constant String := Progress & ".tmp";
         Fr  : constant Float := (if Work = 0 then 0.0 else Float (Done_Work) / Float (Work));
      begin
         Create (G, Out_File, Tmp);
         Put_Line (G, Phase & Float'Image (Fr) & Duration'Image (Ada.Calendar.Clock - Started));
         Close (G);
         Safe_Files.Replace (Tmp, Progress, Durable => False);
      exception
         when others => null;   --  progress is only shown
      end Report;
   begin
      --  Its own process id, for the chat to see it is still at work
      --  (the id it was started with may be setsid's, which can fork).
      declare
         G : File_Type;
      begin
         Create (G, Out_File, Ada.Directories.Containing_Directory (Adapter_Path) & "/learning.pid");
         Put_Line (G, Ada.Strings.Fixed.Trim
                     (Integer'Image (GNAT.OS_Lib.Pid_To_Integer (GNAT.OS_Lib.Current_Process_Id)), Ada.Strings.Left));
         Close (G);
      end;
      Open (F, In_File, Lessons);
      while not End_Of_File (F) loop
         declare
            Line : constant String := Get_Line (F);
            pragma Unreferenced (Line);
         begin
            Count_In := Count_In + 1;
         end;
      end loop;
      Close (F);
      Epochs := Positive'Max (2, Positive'Min (Most_Epochs, Step_Budget / Natural'Max (1, Count_In)));
      --  Preparing a lesson costs about one training step; there are
      --  Epochs of those per lesson.
      Work := Count_In * (1 + Epochs);
      Report ("preparing");
      Open (F, In_File, Lessons);
      while not End_Of_File (F) loop
         declare
            Line : constant String := Get_Line (F);
            T1   : constant Natural := Ada.Strings.Fixed.Index (Line, [1 => ASCII.HT]);
            T2   : constant Natural :=
              (if T1 = 0 then 0 else Ada.Strings.Fixed.Index (Line (T1 + 1 .. Line'Last), [1 => ASCII.HT]));
         begin
            Done_Work := Done_Work + 1;
            if T2 > 0 then
               declare
                  P     : constant Ids := Intellectus.Reader.Prompt
                    (V, Line (Line'First .. T1 - 1), Line (T1 + 1 .. T2 - 1));
                  Reply : Ids := Intellectus.Reader.Encode (V, Line (T2 + 1 .. Line'Last));
               begin
                  if T2 = Line'Last then
                     Reply := Greedy (M, P, STOP, Shape (M).Context);
                  end if;
                  Reply.Append (STOP);
                  declare
                     Pr : constant L.Prepared := L.Prepare (M, (Prompt => P, Reply => Reply));
                  begin
                     if L.Usable (Pr) then
                        Set.Append (Pr);
                        for Times in 1 .. (if T1 = Line'First and then T2 < Line'Last then Closed_Weight else 1) loop
                           Order.Append (Set.Last_Index);
                        end loop;
                        if T2 = Line'Last then
                           Replays.Append (Set.Last_Index);
                        end if;
                        if T1 = Line'First then
                           Closed.Append (Set.Last_Index);
                        end if;
                     end if;
                  end;
               end;
            end if;
            Report ("preparing");
         end;
      end loop;
      Close (F);
      Put_Line (Natural'Image (Natural (Set.Length)) & " lessons");
      --  Lessons that did not fit the context are not trained on.
      declare
         Tokens : Natural := 0;
      begin
         for I of Order loop
            if not Replays.Contains (I) then
               Tokens := Tokens + L.Rows (Set (I));
            end if;
         end loop;
         Epochs := Positive'Max (2, Positive'Min (Most_Epochs, Token_Budget / Natural'Max (1, Tokens)));
         --  AETERNA_LEARN_EPOCHS overrides it (for experiments).
         if Ada.Environment_Variables.Exists ("AETERNA_LEARN_EPOCHS") then
            Epochs := Positive'Value (Ada.Environment_Variables.Value ("AETERNA_LEARN_EPOCHS"));
         end if;
         Extra := Natural'Max (0, Closed_Passes - Closed_Weight * Epochs);
         Put_Line (Natural'Image (Natural (Order.Length)) & " steps a pass," & Natural'Image (Tokens)
                   & " tokens;" & Natural'Image (Epochs) & " passes, then" & Natural'Image (Extra)
                   & " over the" & Natural'Image (Natural (Closed.Length)) & " closed-book lessons");
      end;
      Done_Work := Count_In;
      Work := Count_In + Epochs * Natural (Order.Length) + Extra * Natural (Closed.Length);
      L.Create (A, M);
      for E in 1 .. Epochs + Extra loop
         declare
            Pass  : constant Index_Vectors.Vector := (if E <= Epochs then Order else Closed);
            Total : Float := 0.0;
            N     : Natural := 0;
            --  A fixed order that differs by epoch: stride through the set.
            Count : constant Natural := Natural (Pass.Length);
            Stride : Positive := 1;
         begin
            --  The step coprime to Count nearest above half of it, so
            --  every lesson comes once an epoch.
            if Count > 2 then
               Stride := (Count / 2) + 1;
               while Gcd (Stride, Count) /= 1 loop
                  Stride := Stride + 1;
               end loop;
            end if;
            for K in 0 .. Count - 1 loop
               declare
                  I : constant Positive := Pass (((K * Stride + E) mod Count) + 1);
               begin
                  Total := Total + L.Loss (A, M, Set (I), Learn => True);
                  N := N + 1;
                  Done_Work := Done_Work + 1;
                  Report ("learning");
                  if N mod Batch = 0 or else K = Count - 1 then
                     L.Step (A, Rate, (if N mod Batch = 0 then Batch else N mod Batch));
                  end if;
               end;
            end loop;
            if Count > 0 then
               Put_Line ("epoch" & Natural'Image (E) & "  loss" & Float'Image (Total / Float (Count)));
            end if;
         end;
      end loop;
      L.Save (A, Adapter_Path);
      declare
         Tmp : constant String := Adapter_Path & ".model.tmp";
         G   : File_Type;
      begin
         Create (G, Out_File, Tmp);
         Put_Line (G, L.Fingerprint (Argument (1)));
         Close (G);
         Safe_Files.Replace (Tmp, Adapter_Path & ".model");
      end;
      for P of Set loop
         L.Release (P);
      end loop;
      Done_Work := Work;
      Report ("done");
   end Learn;

begin
   --  The safeguards: it acts in the user's space only, never as root.
   if Safeguards.As_Root then
      Ada.Text_IO.Put_Line ("Aeterna does not run as root.");
      Set_Exit_Status (Failure);
      return;
   end if;
   if Argument_Count = 2 and then Argument (1) = "--check" then
      Load (M, Argument (2));
      Check;
   elsif Argument_Count = 5 and then Argument (1) = "--try" then
      Load (M, Argument (2));
      Put_Line ("model:   " & Intellectus.Reader.Reading (M, Argument (4), Argument (5)));
      declare
         A : L.Adapter;
      begin
         L.Load (A, M, Argument (3));
         L.Merge (M, A);
      end;
      Put_Line ("adapted: " & Intellectus.Reader.Reading (M, Argument (4), Argument (5)));
   elsif Argument_Count = 3 then
      Load (M, Argument (1));
      Learn (Argument (2), Argument (3));
   else
      Put_Line (Standard_Error, "usage: aeterna_learn MODEL LESSONS ADAPTER | aeterna_learn --check MODEL");
      Set_Exit_Status (Failure);
   end if;
end Aeterna_Learn;
