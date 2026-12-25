"""The real chat in a terminal: two windows on one conversation, saves in
the same second, a saves folder that cannot be used, a long file, a rule
that breaks. Every conversation is in a temporary folder.

    python3 tests/windows.py [intellectus.bin]     (from chat/, after gprbuild; ~40 s)

With the weights, also: a note made while a conversation is loaded.
"""
import fcntl, glob, os, pty, select, shutil, signal, struct, sys, tempfile, termios, time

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

    def quit(self):
        if not self.dead:
            os.write(self.fd, b'\x03')
            self.wait(lambda: self.dead, 10)
        try:
            done, status = os.waitpid(self.pid, os.WNOHANG)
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
    yield 'she starts and answers without a saves folder', not a.dead and b'2 + 2 = 4' in a.out
    a.say(':save here', 'no saves folder')
    yield 'and says nothing is kept', b'saves folder cannot be used' in a.out and b'There is no saves folder' in a.out
    yield 'and leaves cleanly', a.quit() == 0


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


failed = 0
try:
    for part in (two_windows, newest_first, no_folder, long_file, broken_rule,
                 *([loading_another] if len(sys.argv) > 1 else [])):
        for what, ok in part():
            print('ok  ' if ok else 'FAIL', what, flush=True)
            failed += not ok
finally:
    shutil.rmtree(TOP)
print('\nall passed' if not failed else f'\n{failed} FAILED')
sys.exit(bool(failed))
