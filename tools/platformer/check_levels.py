#!/usr/bin/env python3
"""Checks that every platformer level can be finished, from the start and from each checkpoint, that its secret can
be got, and lists the places Pip can get to but not finish from (THE-261). A tool we run by hand, not used by the game. From the repo root:
    python3 tools/platformer/check_levels.py [level.json ...]
Needs g++ (it builds check_levels.cpp beside it, which holds the search)."""
import json
import os
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
LEVELS = HERE.parents[1] / "data/platformer/levels"


def build() -> str:
    exe = str(Path(tempfile.mkdtemp()) / "check_levels")
    subprocess.run(["g++", "-O2", "-std=c++17", "-o", exe, str(HERE / "check_levels.cpp")], check=True)
    return exe


def check(exe: str, level: dict) -> dict:
    rows = level["rows"]
    width = max(map(len, rows))
    text = f"{width} {len(rows)}\n" + "\n".join(r.ljust(width, ".") for r in rows) + "\n"
    text += "%d %d\n" % tuple(level.get("secret", [-1, -1]))
    text += "".join(f"{x} {y}\n" for x, y in level.get("checkpoints", []))
    out = {"stuck": [], "path": [], "checkpoint": [], "keys": [], "stand": []}
    for line in subprocess.run([exe], input=text, capture_output=True, text=True, check=True).stdout.splitlines():
        name, *nums = line.split()
        nums = [int(n) for n in nums]
        if name in out:
            out[name].append(nums)
        else:
            out[name] = nums[0]
    return out


if __name__ == "__main__":
    exe = build()
    bad = False
    paths = [Path(a) for a in sys.argv[1:]] or sorted(LEVELS.glob("*.json"))
    levels = [json.loads(p.read_text()) for p in paths]
    with ThreadPoolExecutor(os.cpu_count()) as pool:  # each search is its own process
        results = list(pool.map(lambda level: check(exe, level), levels))
    for path, r in zip(paths, results):
        lost = [c[:2] for c in r["checkpoint"] if not c[2]]
        bad = bad or not r["goal"] or bool(lost) or not r["secret"]
        print(f"{path.stem}: {'can be finished' if r['goal'] else 'CANNOT BE FINISHED, stops at column %d' % r['far']}"
              f"{'' if r['nofart'] or not r['goal'] else ', needs the fart jump'}; "
              f"{len(r['checkpoint'])} checkpoints{', LOST FROM %s' % lost if lost else ''}; secret {'ok' if r['secret'] else 'OUT OF REACH'}; stuck spots: {r['stuck'] or 'none'}")
    sys.exit(bad)
