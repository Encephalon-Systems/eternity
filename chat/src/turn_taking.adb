package body Turn_Taking with SPARK_Mode is

   pragma Assertion_Policy (Ignore);

   procedure Receive (S : in out State; Msg : String; Result : out Reception) is
   begin
      if Free (S) and then S.Count = 0 then
         Result := Go;
      elsif S.Count = Most_Waiting then
         Result := Refused;
      else
         S.Count := S.Count + 1;
         S.Waiting (S.Count).Length := Msg'Length;
         S.Waiting (S.Count).Text (1 .. Msg'Length) := Msg;
         Result := In_Line;
      end if;
   end Receive;

   procedure Next (S : in out State; Msg : out Message; Got : out Boolean) is
   begin
      Msg := (others => <>);
      Got := Free (S) and then S.Count > 0;
      if Got then
         Msg := S.Waiting (1);
         S.Waiting (1 .. S.Count - 1) := S.Waiting (2 .. S.Count);
         S.Count := S.Count - 1;
      end if;
   end Next;

   procedure Take_Back (S : in out State; Msg : out Message; Got : out Boolean) is
   begin
      Msg := (others => <>);
      Got := S.Count > 0;
      if Got then
         Msg := S.Waiting (S.Count);
         S.Count := S.Count - 1;
      end if;
   end Take_Back;

   procedure Ask (S : in out State; What : Erasure) is
   begin
      S.Asking := What;
   end Ask;

   procedure Answer (S : in out State; Yes : Boolean; Allowed : out Erasure) is
   begin
      Allowed := (if Yes then S.Asking else Nothing);
      S.Asking := Nothing;
   end Answer;

end Turn_Taking;
