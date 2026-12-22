#!/usr/bin/env python3
"""Fits the converted platformer levels to Pip (THE-261). A tool we run by hand, not used by the game:
    python3 tools/platformer/fit_levels.py && python3 tools/platformer/check_levels.py
SuperTux's moving platforms and swimming don't convert, which leaves gaps nobody can cross. PLANKS puts one-way planks
in those (x from, x to, y, in cells, y up from the bottom row). It also writes each level's checkpoints: every
CHECKPOINT_EVERY columns or so, beside a way through, on solid ground clear of spikes and walkers. And it hides one ice cream in every level: LEFT levels get LEFT_ROOM columns before the start, for anyone who
goes left instead of right, and HIDDEN levels get a stretch of false wall ("h") with the ice cream at the end.
Running it twice changes nothing."""
import json
import os
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from check_levels import LEVELS, build, check

CHECKPOINT_EVERY = 32
WALKER_ROOM = 5
PLANKS = {
    "attnw1-07-brazil-to-mexico": [(30, 32, 12), (39, 40, 15)],
    "attnw1-20-monochrome-valley": [(96, 98, 14), (121, 122, 13)],
    "industrial-island-csecret1": [(217, 219, 6), (222, 224, 6)],
    "treskalle-island-of-moob-mount-iceshrub": [(23, 25, 13)],
    "wolf-levels-bridge": [(200, 202, 18), (222, 223, 20)],
}
LEFT_ROOM = 16
LEFT = ["level_01", "cschaefer-tux-strikes-back-tsb-level01", "cschaefer-tux-strikes-back-tsb-level03",
        "cschaefer-tux-strikes-back-tsb-level05", "treskalle-island-of-moob-mount-iceshrub", "industrial-island-csecret1"]
# (x, y) where Pip stands facing the wall, the way in (1 right, -1 left), in cells. Then, if they aren't
# HIDDEN_LONG, how long the false wall is and how far in the ice cream stands.
HIDDEN = {
    "attnw1-07-brazil-to-mexico": (80, 9, 1),
    "attnw1-20-monochrome-valley": (51, 11, 1),
    "lmh-matties-world-l-fields": (143, 7, 1, 1, 5),  # into the vault of coins
    "lolkat-levels-1": (34, 9, -1),
    "wolf-levels-bridge": (21, 7, 1),
}
HIDDEN_LONG = 4
NOTE = "planks added by tools/platformer/fit_levels.py where Pip can't jump the gap"


def at(rows: list, x: int, y: int) -> str:
    row = rows[len(rows) - 1 - y] if 0 <= y < len(rows) else ""
    return row[x] if 0 <= x < len(row) else "."


def good_spot(rows: list, x: int, y: int) -> bool:
    """Solid ground three wide with headroom, and nothing that hurts nearby."""
    if any(at(rows, x + dx, y - 1) != "#" or any(at(rows, x + dx, y + dy) in "#=^F" for dy in range(3)) for dx in (-1, 0, 1)):
        return False
    return not any(at(rows, x + dx, y + dy) == "w" for dx in range(-WALKER_ROOM, WALKER_ROOM + 1) for dy in range(-2, 4))


def add_left(rows: list) -> list:
    """The columns before the start: ground on from the first column, a gap, then a ledge with a wall behind it."""
    high = len(rows)
    floor = next(y for y in range(high) if at(rows, 0, y) == "#" and at(rows, 0, y + 1) != "#") + 1
    roof = next((y for y in range(floor + 4, high) if at(rows, 0, y) == "#"), high)
    out = []
    for r, row in enumerate(rows):
        y = high - 1 - r
        new = ""
        for x in range(LEFT_ROOM):
            top = floor + 5 if x == 0 else floor + 1 if x < 5 else 0 if x < 8 else floor
            new += "#" if y < top or y >= roof else "."
        out.append(list(new) + row)
    return out


def hide(rows: list, x: int, y: int, way: int, long: int = HIDDEN_LONG, deep: int = 0) -> list:
    """Turns the wall he faces into false wall. Returns where the ice cream goes."""
    for i in range(1, long + 1):
        for up in range(2):
            assert at(rows, x + way * i, y + up) in "#h" and at(rows, x + way * i, y + 2) == "#"
            rows[len(rows) - 1 - y - up][x + way * i] = "h"
    return [x + way * (deep or long), y]


def fit(exe: str, name: str, level: dict) -> None:
    rows = [list(r) for r in level["rows"]]
    before = level.get("left_room", 0)
    for x0, x1, y in PLANKS.get(name, []):
        for x in range(x0 + before, x1 + before + 1):
            assert at(rows, x, y) in ".=", f"{name}: something is at {x}, {y}"
            rows[len(rows) - 1 - y][x] = "="
        level["meta"]["changes"] = NOTE
    if name in LEFT:
        if not before:
            rows = add_left(rows)
            level["left_room"] = LEFT_ROOM
        level["secret"] = [2, next(y for y in range(len(rows)) if at(rows, 2, y) != "#")]
    elif name in HIDDEN:
        level["secret"] = hide(rows, *HIDDEN[name])
    level["rows"] = rows = ["".join(r) for r in rows]
    level.pop("checkpoints", None)
    way = check(exe, level)
    if not way["goal"]:
        print(f"{name}: still stops at column {way['far']}")
        return
    start = next(r.index("S") for r in rows if "S" in r)
    end = next(r.index("F") for r in rows if "F" in r)
    spots, last = [], start
    beside = {(x + dx, y + dy) for x, y in way["path"] for dx in (-1, 0, 1) for dy in range(-4, 4)}
    beside &= {tuple(c) for c in way["stand"]}
    for x, y in sorted(beside, key=lambda c: (c[0], -c[1])):
        if x >= last + CHECKPOINT_EVERY and x < end - CHECKPOINT_EVERY // 2 and good_spot(rows, x, y):
            spots.append([x, y])
            last = x
    level["checkpoints"] = spots
    print(f"{name}: checkpoints {spots}, secret at {level.get('secret')} {'ok' if way['secret'] else 'OUT OF REACH'}")


def fit_file(exe: str, path: Path) -> None:
    level = json.loads(path.read_text())
    fit(exe, path.stem, level)
    path.write_text(json.dumps(level, indent=1) + "\n")


if __name__ == "__main__":
    exe = build()
    with ThreadPoolExecutor(os.cpu_count()) as pool:
        list(pool.map(lambda path: fit_file(exe, path), sorted(LEVELS.glob("*.json"))))
