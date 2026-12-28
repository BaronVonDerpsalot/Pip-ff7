#!/usr/bin/env python3
"""Prints the SPOTS AND ITEMS lines for the review call block (docs/recipes/review-call.md), as the game numbers and
letters them: spots in the order of their most pressing item, parked items left out.

    python3 tools/review/spots.py
"""
import glob
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]


def main() -> None:
    code = (ROOT / "scripts/review/review_list.gd").read_text(encoding="utf-8")
    names = dict(re.findall(r'^\t"(\w+)": "(.*)",', code.split("const STOPS := {")[1].split("\n}")[0], re.M))
    numbers = {k: int(v) for k, v in re.findall(r'"(\w+)": (\d+)', code.split("const SPOT_NO := {")[1].split("}")[0])}
    items = [json.loads(pathlib.Path(f).read_text(encoding="utf-8")) for f in sorted(glob.glob(str(ROOT / "data/review/*.json")))]
    items = [x for x in items if "parked" not in x]
    groups = ["me", "benefit", "probably", "claude"]
    items.sort(key=lambda x: (0, x["first"], 0) if "first" in x else
               (1, groups.index(x.get("who")) if x.get("who") in groups else 1, x.get("order", 1000)))
    spot = lambda x: x.get("stop") if x.get("stop") in names else "other"
    for s in dict.fromkeys(map(spot, items)):
        here = sorted((x for x in items if spot(x) == s), key=lambda x: x["no"])
        print("%d %s" % (numbers[s], names.get(s, "Not sorted yet")))
        for i, x in enumerate(here):
            print("  %s  #%d %s" % (chr(ord("a") + i), x["no"], x["title"]))


if __name__ == "__main__":
    main()
