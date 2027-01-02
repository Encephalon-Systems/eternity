"""practice_facts.py <out.pl> <passage.txt>... : the practice set as reader facts.

The practice set is ORIGINAL reading material written for Aeterna: passages
and grade-5-style questions to develop the reader against, so that the real
tests stay unseen. The facts have the shape the test harness reads:

    mcas_passage(Pid, Title, Paragraphs)    Paragraphs = [N-Text, ...]
    mcas_question(Qid, Pids, Stem, Options, Answer, Standard, Previous)

A passage file:

    title: The Lantern Keeper
    kind: story                     (story, article, poem, play, letter)
    0: An introduction, if any (paragraph 0, before the numbered ones).
    1: The first paragraph.
    2: The second paragraph.
    ...
    question: 1 RL.5.3
    What does Mara do first?
    A: She ...
    B: She ...
    C: She ...
    D: She ...
    answer: B

A Part A / Part B pair is "question: 4a RL.5.1" then "question: 4b RL.5.1";
Part B's Previous is its Part A. A question on two passages of a pair names
them: "question: 9 RL.5.9 on: lantern, river" (the file names without .txt).
"answer: A C" gives two letters for "choose two". Blank lines and lines
starting with "#" are ignored; a long paragraph may continue on lines that
start with whitespace.
"""
import os
import sys


def q(s):
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'") + "'"


def read(path):
    stem = os.path.splitext(os.path.basename(path))[0]
    pid = 'px_' + stem
    title, paras, questions = stem, [], []
    cur = None          # the question being read
    last = None         # where a continuation line goes
    with open(path, encoding='utf-8') as f:
        for raw in f:
            line = raw.rstrip('\n')
            if not line.strip() or line.lstrip().startswith('#'):
                continue
            if line[0] in ' \t' and last is not None:
                last[1] = last[1] + ' ' + line.strip()
                continue
            head, _, rest = line.partition(':')
            head, rest = head.strip(), rest.strip()
            if cur is None and head == 'title':
                title = rest
            elif cur is None and head == 'kind':
                pass
            elif cur is None and head.isdigit():
                last = [int(head), rest]
                paras.append(last)
            elif head == 'question':
                parts = rest.split()
                num, std = parts[0], parts[1]
                on = [pid]
                if 'on:' in rest:
                    on = ['px_' + n.strip() for n in rest.split('on:', 1)[1].split(',')]
                cur = {'num': num, 'std': std, 'on': on, 'stem': None, 'opts': [], 'ans': None}
                questions.append(cur)
                last = None
            elif cur is not None and head in ('A', 'B', 'C', 'D', 'E', 'F') and cur['stem'] is not None:
                last = [head, rest]
                cur['opts'].append(last)
            elif cur is not None and head == 'answer':
                cur['ans'] = rest.split()
            elif cur is not None and cur['stem'] is None:
                last = ['stem', line.strip()]
                cur['stem'] = last
            else:
                sys.exit('%s: cannot read line: %s' % (path, line))
    return stem, pid, title, paras, questions


def main():
    out, files = sys.argv[1], sys.argv[2:]
    lines = [':- dynamic(mcas_passage/3).', ':- dynamic(mcas_question/7).', '']
    for path in files:
        stem, pid, title, paras, questions = read(path)
        ps = ', '.join('%d-%s' % (n, q(t)) for n, t in paras)
        lines.append('mcas_passage(%s, %s, [%s]).' % (q(pid), q(title), ps))
        ids = {}
        for x in questions:
            qid = 'qx_%s_%s' % (stem, x['num'])
            ids[x['num']] = qid
            if not x['ans'] or len(x['opts']) < 2 or x['stem'] is None:
                sys.exit('%s: question %s is incomplete' % (path, x['num']))
            letters = [o[0] for o in x['opts']]
            for a in x['ans']:
                if a not in letters:
                    sys.exit('%s: question %s answer %s is not an option' % (path, x['num'], a))
            prev = 'none'
            if x['num'][-1] in 'bcd' and x['num'][:-1] + 'a' in ids:
                prev = q(ids[x['num'][:-1] + chr(ord(x['num'][-1]) - 1)])
            opts = ', '.join('%s-%s' % (q(o[0]), q(o[1])) for o in x['opts'])
            stem_text = x['stem'][1]
            if x['num'][-1] == 'a' and len(x['num']) > 1:
                stem_text = 'Part A ' + stem_text
            elif x['num'][-1] in 'bcd' and prev != 'none':
                stem_text = 'Part B ' + stem_text
            lines.append('mcas_question(%s, [%s], %s, [%s], [%s], %s, %s).' % (
                q(qid), ', '.join(q(p) for p in x['on']), q(stem_text), opts,
                ', '.join(q(a) for a in x['ans']), q(x['std']), prev))
        lines.append('')
    with open(out, 'w', encoding='utf-8') as f:
        f.write('\n'.join(lines))


if __name__ == '__main__':
    main()
