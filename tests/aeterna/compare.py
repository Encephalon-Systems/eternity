#!/usr/bin/env python3
"""Compare Aeterna's plan rules with Lexi's, turn by turn.

    compare.py <lexi.out> <aeterna.out>

EXACT (exit status 1 on any difference):
  fit     every template filled with every word, and whether the plan fits
MEASURED (the port tags words without the grammar engine), reported:
  cand    the plan candidates built from the turn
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
            out[cur] = {"fit": [], "cand": []}
            continue
        if cur is None:
            continue   # the engine's loading messages
        kind, _, rest = line.partition(" ")
        if kind in out[cur]:
            out[cur][kind].append(rest)
    return out


def main():
    lexi, aet = turns(sys.argv[1]), turns(sys.argv[2])
    if list(lexi) != list(aet):
        print("the two runs did not read the same turns")
        return 1
    bad = [t for t in lexi if lexi[t]["fit"] != aet[t]["fit"]]
    n = sum(len(lexi[t]["fit"]) for t in lexi)
    print(f"EXACT    fit  {n:7} lines: {'all identical' if not bad else f'{len(bad)} turns differ'}")
    for t in bad[:5]:
        a, b = lexi[t]["fit"], aet[t]["fit"]
        for x, y in zip(a + [None] * (len(b) - len(a)), b + [None] * (len(a) - len(b))):
            if x != y:
                print(f"    {t!r}\n      lexi:    {x}\n      aeterna: {y}")
                break
    total = len(lexi)
    same = [t for t in lexi if sorted(lexi[t]["cand"]) == sorted(aet[t]["cand"])]
    print(f"MEASURED cand {len(same)}/{total} turns agree ({100 * len(same) / total:.1f}%)")
    for t in lexi:
        lc, ac = set(lexi[t]["cand"]), set(aet[t]["cand"])
        if lc != ac:
            print(f"cand differs: {t}\n    only in lexi:    {sorted(lc - ac)}\n    only in aeterna: {sorted(ac - lc)}")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
