#!/usr/bin/env python3
"""Writes data/platformer/levels/level_01.json, the hand-made prototype level of the platformer minigame
(THE-174). A tool we run by hand, not used by the game. Format: scripts/minigames/platformer_level.gd.
Run from the repo root: python3 tools/platformer/make_level_01.py
Coordinates here are (column, y up from the bottom row). Ground is two blocks thick, so Pip stands at y = 2."""
import json
from pathlib import Path

W, H = 100, 14
g = [["."] * W for _ in range(H)]


def put(c, y, ch):
    if 0 <= c < W and 0 <= y < H:
        g[H - 1 - y][c] = ch


def fill(c0, c1, y0, y1, ch="#"):
    for c in range(c0, c1 + 1):
        for y in range(y0, y1 + 1):
            put(c, y, ch)


def ground(c0, c1, top=2):
    fill(c0, c1, 0, top - 1)


# Ground with pits.
ground(0, 14)
ground(18, 29)          # pit 15 to 17
ground(30, 40)
ground(58, 72, top=4)   # a plateau after the stepping stones
ground(73, 78)
ground(82, 99)          # pit 79 to 81

put(3, 2, "S")

# 1. Warm-up coins and a first small pit.
for c in (8, 9, 10):
    put(c, 3, "c")
for c, y in ((15, 4), (16, 5), (17, 4)):
    put(c, y, "c")

# 2. A staircase up and down.
fill(21, 21, 2, 2)
fill(22, 22, 2, 3)
fill(23, 23, 2, 4)
fill(24, 24, 2, 3)
fill(25, 25, 2, 2)
for c in (22, 23):
    put(c, 5 if c == 23 else 4, "c")

# 3. A walker on flat ground, then spikes.
put(28, 2, "w")
for c in (33, 34):
    put(c, 2, "^")
put(33, 4, "c")
put(34, 4, "c")
put(37, 2, "w")

# 4. Stepping stones over a long pit (one-way platforms: jump up through them).
fill(42, 44, 3, 3, "=")
fill(48, 50, 4, 4, "=")
fill(53, 55, 5, 5, "=")
for c, y in ((43, 4), (49, 5), (54, 6), (56, 4)):
    put(c, y, "c")

# 5. Plateau with a walker, spikes and a tower.
put(62, 4, "w")
put(66, 4, "^")
put(67, 4, "^")
fill(69, 69, 4, 5)
fill(70, 70, 4, 6)
put(70, 7, "c")
put(65, 6, "c")
put(66, 6, "c")
put(67, 6, "c")

# 6. Down to the last stretch.
put(76, 2, "c")
put(77, 2, "c")
fill(74, 75, 2, 2)  # step: ground at 4 drops to 2 here (cells above ground 73-78 at 2)
put(80, 4, "c")

# 7. Final run, a walker pair and the flag.
put(86, 2, "w")
put(91, 2, "w")
fill(94, 94, 2, 2)
fill(95, 95, 2, 3)
put(98, 2, "F")
put(92, 4, "c")
put(93, 4, "c")
put(96, 5, "c")

rows = ["".join(r) for r in g]
level = {
    "format": 1,
    "meta": {
        "id": "pip-level-01",
        "title": "Reed Run",
        "author": "Pip FF7",
        "licence": "own work",
        "source": "tools/platformer/make_level_01.py",
        "version": 1,
    },
    "rows": rows,
}
out = Path(__file__).resolve().parents[2] / "data/platformer/levels/level_01.json"
out.write_text(json.dumps(level, indent=1) + "\n")
print("wrote", out, f"{W}x{H}")
