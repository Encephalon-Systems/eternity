"""The real chat in a terminal: two windows on one conversation, saves in
the same second, a saves folder that cannot be used, a long file, a rule
that breaks; and typing: pastes, the wheel, Esc, messages in line. Every conversation is in a temporary folder.

    python3 tests/windows.py [intellectus.bin]     (from chat/, after gprbuild; ~30 s)

With the weights, also: a note made while a conversation is loaded, one
learner at a time, and :forget.
"""
import fcntl, glob, multiprocessing, os, pty, re, select, shutil, signal, struct, sys, tempfile, termios, time

TOP = tempfile.mkdtemp(prefix='aeterna-windows-')


class Chat:
    def __init__(self, home, rules='../prolog', *weights):
        self.home, self.out, self.dead = home, b'', False
        self.pid, self.fd = pty.fork()
        if self.pid == 0:
            os.environ.update(AETERNA_HOME=home, TERM='xterm-256color')
            try:
                os.execv('bin/aeterna_chat', ['bin/aeterna_chat', rules, *weights])
            finally:
                os._exit(127)
        fcntl.ioctl(self.fd, termios.TIOCSWINSZ, struct.pack('HHHH', 40, 130, 0, 0))
        self.wait(lambda: b'ENTRY' in self.out, 20)

    def wait(self, done, limit):
        end = time.time() + limit
        while time.time() < end and not self.dead and not done():
            if select.select([self.fd], [], [], .1)[0]:
                try:
                    self.out += os.read(self.fd, 65536)
                except OSError:
                    self.dead = True
        return done()

    def say(self, text, until, limit=20):
        """Type text; wait until the saves (or the screen) hold until."""
        if self.dead:
            return False
        os.write(self.fd, text.encode())
        self.wait(lambda: False, .3)
        os.write(self.fd, b'\r')
        ok = self.wait(lambda: until in saved(self.home) or until.encode() in self.out, limit)
        self.wait(lambda: False, .3)
        return ok

    def send(self, data, pause=.4):
        """Raw keys, and time for them to show."""
        if not self.dead:
            os.write(self.fd, data.encode())
            self.wait(lambda: False, pause)

    def screen(self):
        """The rows now on screen: Fenestra writes text, colours, places and
        whole clearings, nothing else."""
        cells, x, y = {}, 0, 0
        for m in re.finditer(r'\x1b\[([?0-9;]*)([A-Za-z])|([^\x00-\x1f])', self.out.decode(errors='replace')):
            args, code, char = m.groups()
            if char:
                cells[y, x] = char
                x += 1
            elif code == 'H':
                y, x = [int(n) - 1 for n in args.split(';')] if args else (0, 0)
            elif code == 'J':
                cells.clear()
        return [''.join(cells.get((r, c), ' ') for c in range(130)).rstrip() for r in range(40)]

    def entry(self):
        """The entry box's rows, without its border."""
        rows = self.screen()
        top = max(i for i, r in enumerate(rows) if '┌ ENTRY' in r)
        end = next(i for i in range(top + 1, 40) if rows[i].startswith('└'))
        return [r[1:].rstrip('│ ') for r in rows[top + 1:end]]

    def shows(self, text):
        return any(text in r for r in self.screen())

    def quit(self):
        if not self.dead:
            os.write(self.fd, b'\x03')
            self.wait(lambda: self.dead, 10)
        try:
            # The terminal closes a moment before the process has ended.
            for _ in range(100):
                done, status = os.waitpid(self.pid, os.WNOHANG)
                if done:
                    break
                time.sleep(.05)
            if not done:
                os.kill(self.pid, signal.SIGKILL)
                os.waitpid(self.pid, 0)
                return 'hung'
            return os.waitstatus_to_exitcode(status)
        except ChildProcessError:
            return None


def files(home):
    return {os.path.basename(f): open(f, errors='replace').read() for f in glob.glob(home + '/saves/*.aeterna')}


def saved(home):
    return ''.join(files(home).values())


def new(name):
    os.mkdir(f'{TOP}/{name}')
    return f'{TOP}/{name}'


def two_windows():
    home = new('two')
    a = Chat(home)
    a.say('My dog is called Rex.', 'your dog is called Rex')
    a.quit()
    a, b = Chat(home), Chat(home)
    a.say('My cat is called Tom.', 'your cat is called Tom')
    b.say('My brother is called Sam.', 'your brother is called Sam')
    told = 'is open in another window' in saved(home)
    b.say('What is my dog called?', 'Your dog is called Rex.')
    one = [n for n, t in files(home).items() if 'called Tom' in t][:1]
    if one:
        b.say(':load ' + one[0][:-8], 'so it was not opened here')
    b.quit(), a.quit()
    text = saved(home)
    yield 'both windows keep what they were told', 'called Tom' in text and 'called Sam' in text
    yield 'the second one says why it is a new conversation', told
    yield 'and knows what was told before', any('called Sam' in t and 'Your dog is called Rex.' in t for t in files(home).values())
    yield 'and cannot load the first one', 'so it was not opened here' in text
    c = Chat(home)
    c.say('Hello!', 'Hello!')
    yield 'once closed it can be opened again', len(files(home)) == 2
    c.quit()


def newest_first():
    home = new('newest')
    a = Chat(home)
    a.say('My dog is called Rex.', 'your dog is called Rex')
    a.say(':new', 'New conversation')
    a.say('My brother is called Sam.', 'your brother is called Sam')
    a.quit()
    a = Chat(home)
    a.wait(lambda: b'brother' in a.out, 3)
    yield 'the conversation used last is the one continued', b'brother' in a.out
    a.quit()


def no_folder():
    home = new('nofolder')
    open(home + '/saves', 'w').write('x')
    open(home + '/transcripts', 'w').write('x')
    a = Chat(home)
    a.say('What is 2 plus 2?', '2 + 2 = 4')
    yield 'it starts and answers without a saves folder', not a.dead and b'2 + 2 = 4' in a.out
    a.say(':save here', 'no saves folder')
    yield 'and says nothing is kept', b'saves folder cannot be used' in a.out and b'There is no saves folder' in a.out
    a.say('My dog is called Rex.', 'your dog is called Rex')
    a.send(':forget\r')
    yield 'and :forget still counts what was told', a.wait(lambda: a.shows('1 fact or note'), 5)
    a.send('n')
    yield 'and leaves cleanly', a.quit() == 0
    a = Chat(home + '/not/made/yet')
    a.say('What is 2 plus 2?', '2 + 2 = 4')
    yield 'a home that is not there yet is made', '2 + 2 = 4' in saved(home + '/not/made/yet')
    a.quit()


def long_file():
    home = new('long')
    open(home + '/big.txt', 'w').write('The harbour is old.\n' * 20000)
    a = Chat(home)
    a.say(f':read {home}/big.txt', 'only the first', 60)
    a.quit()
    yield 'a file read in part is said to be', 'only the first 256 KB of 391 KB' in saved(home)


def broken_rule():
    home = new('broken')
    shutil.copytree('../prolog', home + '/prolog')
    rules = open(home + '/prolog/aeterna_math.pl').read()
    head = 'aeterna_math_reply(Input, Reply) :-'
    assert head in rules
    open(home + '/prolog/aeterna_math.pl', 'w').write(
        rules.replace(head, "aeterna_math_reply(boom, _) :- throw(broken_on_purpose).\n" + head, 1))
    a = Chat(home, home + '/prolog')
    a.say('boom', 'broken_on_purpose', 8)
    yield 'a rule that breaks is not passed off as not knowing', 'broken_on_purpose' in saved(home)
    a.say('What is 2 plus 2?', '2 + 2 = 4')
    yield 'and the next question is answered', '2 + 2 = 4' in saved(home)
    a.quit()


PASTE, PASTED = '\x1b[200~', '\x1b[201~'
UP, DOWN, ESC = '\x1b[A', '\x1b[B', '\x1b'


def typing():
    home = new('typing')
    a = Chat(home)
    shown = a.shows('HARDWARE')
    a.say(':hardware off', 'panel is hidden')
    hidden = not a.shows('HARDWARE')
    a.say(':hardware', 'panel is shown')
    yield ':hardware hides the panel and brings it back', shown and hidden and a.shows('HARDWARE')
    a.send(PASTE + 'What is\ra whale?\r' + PASTED)
    yield 'a paste of two lines waits in the box, on two rows', (
        a.entry() == ['What is', 'a whale?'] and 'whale' not in saved(home))
    a.say('', 'marine mammal')
    yield 'and is sent as one message', '\tWhat is a whale?' in saved(home)
    a.say('What is 2 plus 2?', '2 + 2 = 4')
    a.send('half a')
    a.send(UP)
    first = a.entry()
    a.send(UP), a.send(UP)
    second = a.entry()
    a.send(DOWN), a.send(DOWN), a.send(DOWN)
    yield 'Up brings back the last message, then the one before', (first, second) == (
        ['What is 2 plus 2?'], ['What is', 'a whale?'])
    yield 'and Down what was being typed', a.entry() == ['half a']
    a.send(ESC)
    yield 'Esc clears the text and does not quit', a.entry() == [''] and not a.dead
    a.send(UP)
    yield 'which Up brings back', a.entry() == ['half a']
    a.send(ESC)
    a.send('word ' * 60)
    a.wait(lambda: len(' '.join(a.entry()).split()) == 60 and a.entry()[-1].endswith('word'), 5)
    rows = a.entry()
    yield 'a long message is shown on several rows', len(rows) == 3 and ' '.join(rows).split() == ['word'] * 60
    a.send(ESC), a.send(PASTE + '\r'.join(f'line {i}' for i in range(1, 13)) + PASTED)
    yield 'at most five, the cursor in view', a.entry() == [f'line {i}' for i in range(8, 13)] and a.shows('line 12 of 12')
    a.send(ESC), a.send(PASTE + 'x' * 9000 + PASTED)
    yield 'one too long is refused, and said', a.entry() == [''] and a.shows('Too long for one message')
    a.send(PASTE + ':forget\r' + PASTED)
    yield 'a pasted command is not run', a.entry() == [':forget'] and not a.shows('FORGET WHAT')
    a.send(ESC), a.send(ESC)
    a.send(ESC)
    asked = a.shows('Press Esc again to leave') and not a.dead
    a.send('x'), a.send(ESC), a.send(ESC)
    yield 'Esc asks before it leaves, and typing calls it off', asked and not a.dead
    a.send(ESC)
    yield 'pressed twice it leaves', a.wait(lambda: a.dead, 5) and a.quit() == 0


def erasing():
    home = new('erasing')
    a = Chat(home)
    a.say('My dog is called Rex.', 'your dog is called Rex')
    a.send(':forget\r')
    asked = a.shows('FORGET WHAT YOU TOLD AETERNA')
    a.send('\r'), a.send(PASTE + 'y' + PASTED), a.send('n')
    a.say('What is my dog called?', 'Your dog is called Rex.')
    yield ':forget asks, and No keeps everything', asked and 'Your dog is called Rex.' in saved(home)
    a.send(':clear now\r')
    asked = a.shows('CLEAR THIS CONVERSATION')
    a.send(ESC)
    yield ':clear asks, and Esc keeps everything', asked and 'My dog is called Rex.' in saved(home) and not a.dead
    a.send(':clear\r'), a.send('y')
    yield 'and Yes clears', 'My dog is called Rex.' not in saved(home) and 'Conversation cleared.' in saved(home)
    a.send(UP)
    yield 'also from Up', a.entry() == ['']
    a.send(':forget\r'), a.send('Y')
    a.say('What is my dog called?', "You haven't told me")
    yield 'and Yes forgets', "You haven't told me" in saved(home)
    a.quit()


def in_line():
    """Three messages sent at once: the first is slow to answer."""
    home = new('inline')
    shutil.copytree('../prolog', home + '/prolog')
    rules = open(home + '/prolog/aeterna_math.pl').read()
    head = 'aeterna_math_reply(Input, Reply) :-'
    open(home + '/prolog/aeterna_math.pl', 'w').write(rules.replace(
        head, "slow_count(0).\nslow_count(N) :- N > 0, M is N - 1, slow_count(M).\n"
        "aeterna_math_reply(slowly, 'Done slowly.') :- slow_count(SLOW).\n".replace('SLOW', '12000000') + head, 1))
    a = Chat(home, home + '/prolog')
    a.send('slowly\r'), a.send('What is 2 plus 2?\r'), a.send('What is 3 plus 3?\r'), a.send('What is 4 plus 4?\r')
    early = 'Done slowly.' in saved(home)
    waiting = sum('waiting' in r for r in a.screen())
    a.send(ESC)
    taken = a.entry()
    a.send(ESC)
    a.wait(lambda: '3 + 3 = 6' in saved(home), 60)
    text = saved(home)
    order = [text.find(t) for t in ('Done slowly.', '\tWhat is 2 plus 2?', '2 + 2 = 4', '\tWhat is 3 plus 3?', '3 + 3 = 6')]
    yield 'messages sent while it answers wait in line, and show', not early and waiting == 3
    yield 'Esc takes the last one back', taken == ['What is 4 plus 4?'] and '4 + 4' not in text
    yield 'the rest are answered in their order', -1 not in order and order == sorted(order)
    a.send(''.join(f'word{i} ' for i in range(3)), .3)
    a.send(ESC)
    a.say(':read ../README.md', 'Aeterna has read')
    for _ in range(14):
        a.say('What is 2 plus 2?', 'nothing to wait for', .5)
    a.send(UP * 3)
    yield 'the wheel scrolls the transcript, not the history', a.shows('lines back') and a.entry() == ['']
    a.send(DOWN * 3)
    yield 'and back', not a.shows('lines back')
    a.quit()


def loading_another():
    """Loading alpha makes a note (Intellectus must learn again); written
    too soon, it put alpha's record in beta's file."""
    home = new('loading')
    a = Chat(home, '../prolog', sys.argv[1])
    a.say('My dog is called Rex.', 'your dog is called Rex')
    a.say(':save alpha', 'now saved as alpha')
    a.say(':new', 'New conversation')
    a.say('My brother is called Sam.', 'your brother is called Sam')
    a.say(':save beta', 'now saved as beta')
    a.say(':load alpha', 'Conversation alpha loaded')
    text = files(home)
    yield 'loading one conversation leaves the last as it was', (
        'learning it again' in text['alpha.aeterna'] and 'My brother is called Sam.' in text['beta.aeterna'])
    a.quit()
    number = home + '/learned/learning.pid'      # the learner it started
    for _ in range(50):
        if os.path.exists(number) and open(number).read().strip():
            os.kill(int(open(number).read()), signal.SIGKILL)
            break
        time.sleep(.2)


def learners(home):
    """The learners at work on this home's lessons."""
    found = []
    for n in filter(str.isdigit, os.listdir('/proc')):
        try:
            line = open(f'/proc/{n}/cmdline', 'rb').read()
        except OSError:
            continue
        if b'aeterna_learn' in line and home.encode() in line:
            found.append(int(n))
    return found


def forgetting():
    """One learner at a time, however fast :learn comes again; and :forget
    unlearns: nothing it was told stays on the disk."""
    home = new('forgetting')
    a = Chat(home, '../prolog', sys.argv[1])
    try:
        a.send(':learn My dog is called Zebulon.\r:learn My cat is called Quillon.\r', 1.5)
        a.wait(lambda: 'as soon as it is done' in saved(home), 10)
        yield 'a second :learn at once starts no second learner', len(learners(home)) == 1
        a.say(':forget', 'cannot be undone')
        a.send('y', 2)
        left = [f for f in glob.glob(home + '/learned/*')]
        yield ':forget ends the learner and deletes its lessons', not learners(home) and left == []
        yield 'and it goes on', a.say('What is 6 times 7?', '42')
        a.quit()
        yield 'nothing is learned on leaving', not learners(home)
    finally:
        for n in learners(home):
            os.kill(n, signal.SIGKILL)


def run(part):
    try:
        return list(part())
    except Exception as e:                        # one part broken: the rest still count
        return [(f'{part.__name__}: {e!r}', False)]


if __name__ == '__main__':
    parts = [two_windows, newest_first, no_folder, long_file, broken_rule, typing, erasing, in_line]
    parts += [loading_another, forgetting] if len(sys.argv) > 1 else []
    failed = 0
    try:
        # Each part has its own folder and its own chats.
        with multiprocessing.get_context('fork').Pool(3) as pool:
            for results in pool.imap(run, parts, 1):
                for what, ok in results:
                    print('ok  ' if ok else 'FAIL', what, flush=True)
                    failed += not ok
    finally:
        shutil.rmtree(TOP)
    print('\nall passed' if not failed else f'\n{failed} FAILED')
    sys.exit(bool(failed))
