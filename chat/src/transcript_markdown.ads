--  The conversation as a CommonMark document, so it can be read, kept or
--  shared without copying messages out of the terminal.
--
--  Message text is escaped so that a CommonMark parser renders exactly the
--  characters that were typed: "2 * 3 * 4" is not emphasis, "# 1" is not a
--  heading, "<b>" is not HTML, "1. first" is not a list. Every escape is a
--  backslash before ASCII punctuation, which CommonMark (0.31, section 2.4)
--  renders as the character itself, and only where the character could
--  mean something there: "snake_case", "A & B", "x > y" and "2 * 3" are
--  written as they are, so the file reads well as plain text too.
--
--  The layout: the title and date; the session's opening notes, together,
--  as one quotation; each message under a small heading with its speaker's
--  name and time (readers leave room above a heading, so each turn stands
--  apart), its lines kept, a run of lines that are list items ("- ", "* ",
--  "1. ") as a Markdown list; each command under a heading that shows it,
--  what it printed as a code block; at the end, how long the session was.
package Transcript_Markdown is

   --  Text as the content of one paragraph (or one blockquote line).
   function Escape (S : String) return String;

   --  Start a document at Path, titled with the session's date and time.
   procedure Open (Path, Date, Time : String);

   --  Append an entry and rewrite the file, in one step (Safe_Files). Who is "" for a note of the
   --  session (written as a blockquote).
   procedure Add (Who, Stamp, What : String);

   --  Append a command and what it printed as a fenced code block, under a
   --  heading that shows the command ("#### `:why`, HH:MM", taken from
   --  Lines's first line "> :why"; "#### Command" if there is none, and then
   --  the whole of Lines is the block). Lines is the text, lines separated by
   --  LF; it is written verbatim (a code block's content is literal). The
   --  fence is one backtick longer than the longest run of backticks in
   --  Lines (at least three), so nothing in it can close the block early.
   procedure Add_Code (Stamp, Lines : String);

   --  The session ends at Stamp: "Session ended at 15:20, 12 messages."
   --  Nothing more is written after it, until the next Open.
   procedure Close (Stamp : String);

   --  The messages added since Open (notes and commands are not counted).
   function Messages return Natural;

   --  The path being written, or "" before Open.
   function Path return String;

   --  Whether the last write failed. The file is then as it was before; the
   --  next entry writes everything again.
   function Failing return Boolean;

end Transcript_Markdown;
