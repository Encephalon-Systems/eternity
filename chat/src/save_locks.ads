--  Who has a conversation open. Two windows on one save file would each
--  write the whole of it, and the last would undo the other, so a window
--  claims a conversation before it reads or writes it.
--
--  A claim is a lock the kernel holds on one byte of <folder>/.lock, chosen
--  by the file's name. It ends with the process however that ends, so a
--  crash never leaves a conversation locked.
package Save_Locks is

   --  Cannot_Tell: this file system has no locks. The conversation can be
   --  used, but nothing keeps another window from it.
   type Claim_Result is (Claimed, In_Use_Elsewhere, Cannot_Tell);

   --  Claiming what this process already holds is Claimed.
   function Claim (Path : String) return Claim_Result;
   procedure Release (Path : String);

   --  Whether another process holds Path; claims nothing.
   function In_Use (Path : String) return Boolean;

end Save_Locks;
