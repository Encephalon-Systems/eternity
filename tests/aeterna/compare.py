#!/usr/bin/env python3
"""Compare Aeterna's output with Lexi's, turn by turn.

    compare.py <lexi.out> <aeterna.out>

EXACT parts must agree on every line (exit status 1 otherwise):
  fit     every template filled with every word, and whether the plan fits
  beam    plan verdicts of Sermo's replies (plan:fits / plan:unfit / not a plan)
  guard   the free-text guards on the words alone, for every reply of Sermo's
MEASURED parts (the port tags words and judges free text without the
grammar engine) are reported as agreement rates, with the differences:
  cand    the plan candidates built from the turn
  chosen  the plans Sermo would say
  free    free-text verdicts of Sermo's replies
  said    what is said in the end
"""
import sys
from collections import OrderedDict


def turns(path):
    out = OrderedDict()
    cur = None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("turn "):
            cur = line[5:]
            out[cur] = {"fit": [], "cand": [], "chosen": [], "beam_plan": [], "beam_free": [], "guard": [], "said": []}
            continue
        if cur is None:
            continue   # the engine's loading messages
        kind, _, rest = line.partition(" ")
        if kind == "beam":
            bits, verdict_text = rest.split(" ", 1)
            verdict, text = verdict_text.split(" | ", 1)
            if verdict.startswith("plan:"):
                out[cur]["beam_plan"].append((bits, verdict, text))
            else:
                out[cur]["beam_plan"].append((bits, "free", text))
                free, _, guard = verdict.partition(" ")
                out[cur]["beam_free"].append((text, free))
                out[cur]["guard"].append((text, guard))
        elif kind in out[cur]:
            out[cur][kind].append(rest)
    return out


def main():
    lexi, aet = turns(sys.argv[1]), turns(sys.argv[2])
    if list(lexi) != list(aet):
        print("the two runs did not read the same turns")
        return 1
    failed = False
    for kind in ("fit", "beam_plan", "guard"):
        bad = [t for t in lexi if lexi[t][kind] != aet[t][kind]]
        n = sum(len(lexi[t][kind]) for t in lexi)
        print(f"EXACT    {kind:9} {n:7} lines: {'all identical' if not bad else f'{len(bad)} turns differ'}")
        for t in bad[:5]:
            a, b = lexi[t][kind], aet[t][kind]
            for x, y in zip(a + [None] * (len(b) - len(a)), b + [None] * (len(a) - len(b))):
                if x != y:
                    print(f"    {t!r}\n      lexi:    {x}\n      aeterna: {y}")
                    break
        failed |= bool(bad)
    total = len(lexi)
    for kind in ("cand", "chosen", "said"):
        same = [t for t in lexi if (sorted(lexi[t][kind]) if kind == "cand" else lexi[t][kind]) ==
                (sorted(aet[t][kind]) if kind == "cand" else aet[t][kind])]
        print(f"MEASURED {kind:9} {len(same)}/{total} turns agree ({100 * len(same) / total:.1f}%)")
    pairs = [(t, x, y) for t in lexi for x, y in zip(lexi[t]["beam_free"], aet[t]["beam_free"])]
    agree = sum(1 for _, x, y in pairs if x == y)
    print(f"MEASURED free      {agree}/{len(pairs)} free-text verdicts agree ({100 * agree / max(1, len(pairs)):.1f}%)")
    print()
    for t in lexi:
        if lexi[t]["said"] != aet[t]["said"]:
            print(f"said differs: {t}\n    lexi:    {lexi[t]['said']}\n    aeterna: {aet[t]['said']}")
            lc, ac = set(lexi[t]["cand"]), set(aet[t]["cand"])
            if lc != ac:
                print(f"    candidates only in lexi: {sorted(lc - ac)}\n    only in aeterna: {sorted(ac - lc)}")
    for t, x, y in pairs:
        if x != y:
            print(f"free verdict differs: {t}\n    reply: {x[0]}\n    lexi: {x[1]}  aeterna: {y[1]}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
