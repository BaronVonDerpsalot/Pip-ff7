"""Everything the card needs to record the game, as one file: python3 jobs.py > jobs.json

Lines are performed in short runs by one speaker, so each has something before and after it. The first and last of a
run get a sacrificial line (cast.LEAD, cast.TAIL), which is cut off.
"""
import json
import re
from itertools import groupby
from pathlib import Path

import cast
import lines

MAX_LINES, MAX_CHARS = 4, 300


def directions() -> dict[str, str]:
    found = {}
    for row in (Path(__file__).parent / "directions.txt").read_text().splitlines():
        if row and not row.startswith("#"):
            key, rest = row.split("  # ")[0].split("|", 1)
            found[key] = rest
    return found


def directed(say: str, how: str) -> str:
    """The line with its directions in place: how is "start|N direction before sentence N"."""
    start, *later = how.split("|")
    at = {int(n): d for n, d in (x.split(" ", 1) for x in later)}
    parts = re.findall(r".+?(?:[.!?]+[\"”]?(?=\s|$)|$)", say.strip())
    return " ".join(f"[{start}] {p.strip()}" if n == 1 else f"[{at[n]}] {p.strip()}" if n in at else p.strip()
                    for n, p in enumerate(parts, 1))


def main() -> None:
    how, seen, blocks = directions(), set(), []
    script = [l | {"voice": cast.voice_of(l["speaker"], l["conv"])} for l in lines.lines()]
    script = [l for l in script if l["key"] not in seen and not seen.add(l["key"])]
    by_voice = sorted(cast.VOICES, key=list(cast.VOICES).index)
    for name in by_voice:
        mine, run = [l for l in script if l["voice"] == name], []
        for l in mine:
            alone = [x for x in mine if x["conv"] == l["conv"]]
            fits = run and len(run) < MAX_LINES and sum(len(x["say"]) for x in run) + len(l["say"]) < MAX_CHARS
            # keep a conversation together; string single remarks one after another
            if not fits or (run[-1]["conv"] != l["conv"] and len(alone) > 2):
                run = []
                blocks.append({"voice": name, "lines": run})
            run.append({"key": l["key"], "speaker": l["speaker"], "say": l["say"], "conv": l["conv"],
                        "directed": directed(l["say"], how.get(l["key"], "theatrical, lively"))})
    print(json.dumps({"voices": cast.VOICES, "lead": cast.LEAD, "tail": cast.TAIL, "blocks": blocks}, ensure_ascii=False))


if __name__ == "__main__":
    main()
