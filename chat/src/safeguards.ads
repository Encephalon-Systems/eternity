--  The user's safeguards (2026-12-25): Aeterna acts only in userspace and
--  can never create an online account, so that she could not go rogue even
--  if a model behind her grew able to try. The walls are outside the
--  models: Intellectus only writes text, fixed rules decide every action,
--  and chat.sh starts her in a namespace with no network at all (only a
--  loopback that is down), so no code path, foreseen or not, reaches out.
--  Here, the checks the program itself makes.
package Safeguards is

   --  Run as root (effective uid 0)? She refuses to start then.
   function As_Root return Boolean;

   --  Is Path inside the user's home (or Aeterna's own home)? Files are
   --  read and written only there. Path is made absolute and its links
   --  followed first, so "~/../.." and a link out of the home do not pass.
   function In_Userspace (Path : String) return Boolean;

   --  Has the network been taken away (no interface but loopback is up)?
   --  chat.sh arranges it; the tests check it.
   function Offline return Boolean;

end Safeguards;
