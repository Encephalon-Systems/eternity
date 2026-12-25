--  The conversation as a CommonMark document, so it can be read, kept or
--  shared without copying messages out of the terminal.
--
--  Message text is escaped so that a CommonMark parser renders exactly the
--  characters that were typed: "2 * 3 * 4" is not emphasis, "# 1" is not a
--  heading, "<b>" is not HTML, "1. first" is not a list. Every escape is a
--  backslash before ASCII punctuation, which CommonMark (0.31, section 2.4)
--  renders as the character itself.
package Transcript_Markdown is

   --  Text as the content of one paragraph (or one blockquote line).
   function Escape (S : String) return String;

   --  Start a document at Path, titled with the session's date and time.
   procedure Open (Path, Date, Time : String);

   --  Append an entry and rewrite the file, in one step (Safe_Files). Who is "" for a note of the
   --  session (written as a blockquote).
   procedure Add (Who, Stamp, What : String);

   --  Append a command and what it printed as a fenced code block, under
   --  "**Command**, HH:MM". Lines is the block's text, lines separated by
   --  LF; it is written verbatim (a code block's content is literal). The
   --  fence is one backtick longer than the longest run of backticks in
   --  Lines (at least three), so nothing in it can close the block early.
   procedure Add_Code (Stamp, Lines : String);

   --  The path being written, or "" before Open.
   function Path return String;

   --  Whether the last write failed. The file is then as it was before; the
   --  next entry writes everything again.
   function Failing return Boolean;

end Transcript_Markdown;
