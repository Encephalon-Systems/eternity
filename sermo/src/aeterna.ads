--  Aeterna: the Eternity Edition's assistant (Encephalon's is Lexi).
--
--  As in Lexi, the rules speak first and Sermo only where they are silent.
--  So far the rules here are only who she is: Sermo was never taught a
--  name of its own and invents one ("My name is John"), so identity is
--  answered by rule, and a Sermo reply that names itself is never said.
package Aeterna is

   Name : constant String := "Aeterna";

   --  The reply to a question about who she is, or "" if Input is not one.
   function Identity_Reply (Input : String) return String;

   --  Whether a reply gives the speaker a name ("My name is John",
   --  "I'm Sarah", "call me Jake") other than Aeterna's.
   function Names_Itself (Reply : String) return Boolean;

end Aeterna;
