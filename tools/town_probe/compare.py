#!/usr/bin/env python3
"""Compare a town fingerprint against two taken before the change (fingerprint.gd).

    python3 tools/town_probe/compare.py before1.txt before2.txt after.txt

Two runs of the same code differ a little (things that bob, pulse or walk), so only what both "before" runs agree on has
to still be there, and anything "after" has that neither did is listed. Prints PASS or FAIL lines."""
import re
import sys
from collections import Counter


def read(path):
    # creature parts breathe and the hosts' rings and titles pulse: their exact pose is not compared
    out = Counter()
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if "QuadMesh" in line and line.endswith("shader: <null>"):   # loose petals, scattered afresh every run
            continue
        if " blocker " in line and line.endswith(" 0.45"):   # a villager's own, which walks (and parks far off) with them
            continue
        if "marker_ring" in line or " Label3D " in line:
            line = re.sub(r"^(\S+ \S+) \S+ \S+ \S+", r"\1", line)
        out[line] += 1
    return out


def loose(line):
    """(what it is, where it is): for matching a thing that only moved a little, such as a creature shifting its weight."""
    f = line.split(" ", 5)
    if len(f) < 6 or not re.match(r"-?[\d.]+,", f[2]):
        return line, None
    return "%s %s %s %s" % (f[0], f[1], f[3], f[5]), [float(v) for v in f[2].split(",")]


def unmatched(gone, extra):
    """Pairs off the leftovers that are the same thing within a metre, and returns what is left of each."""
    pool = {}
    for line in extra.elements():
        key, at = loose(line)
        pool.setdefault(key, []).append((at, line))
    left = []
    for line in gone.elements():
        key, at = loose(line)
        near = [i for i, (to, _) in enumerate(pool.get(key, [])) if at is None or sum((x - y) ** 2 for x, y in zip(at, to)) < 1.0]
        if near:
            pool[key].pop(near[0])
        else:
            left.append(line)
    return left, [line for rest in pool.values() for _, line in rest]


a, b, new = (read(p) for p in sys.argv[1:4])
# against each "before" run in turn: only what is unaccounted for against both counts
(gone_a, extra_a), (gone_b, extra_b) = (unmatched(x - new, new - x) for x in (a, b))
gone, extra = (list((Counter(p) & Counter(q)).elements()) for p, q in ((gone_a, gone_b), (extra_a, extra_b)))
print("lines: %d before, %d after" % (sum(a.values()), sum(new.values())))
for name, got in (("gone", gone), ("new", extra)):
    for line in got[:15]:
        print("  %s: %s" % (name, line[:200]))
    print("%s %d lines %s" % ("PASS" if not got else "FAIL", len(got), name))
if sum(a.values()) != sum(new.values()):
    print("FAIL the number of things changed")
