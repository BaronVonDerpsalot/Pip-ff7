#!/usr/bin/env python3
"""Prints the lists that fill the review call block (docs/recipes/review-call.md): the spots, the items under each big
question (an item's "ask"), what is new or changed since the last run ("new"), and those with none, which need a proper look. Codes are as the game numbers and letters them.

    python3 tools/review/spots.py
"""
import glob
import json
import pathlib
import re

ROOT = pathlib.Path(__file__).resolve().parents[2]
## The big questions, in the order to ask them. An item's "ask" names one.
QUESTIONS = {
    "divide": "What's The Divide like to arrive in and wander round?",
    "tad": "What do you make of Tad and Posy?",
    "race": "How's the kart race?",
    "fights": "How are the fights, and the road out of town?",
    "pip": "How does Pip feel to move about?",
    "talk": "How are the talking and the menus?",
}


def main() -> None:
    code = (ROOT / "scripts/review/review_list.gd").read_text(encoding="utf-8")
    names = dict(re.findall(r'^\t"(\w+)": "(.*)",', code.split("const STOPS := {")[1].split("\n}")[0], re.M))
    numbers = {k: int(v) for k, v in re.findall(r'"(\w+)": (\d+)', code.split("const SPOT_NO := {")[1].split("}")[0])}
    items = [json.loads(pathlib.Path(f).read_text(encoding="utf-8")) for f in sorted(glob.glob(str(ROOT / "data/review/*.json")))]
    items = [x for x in items if "parked" not in x]
    unknown = sorted({x["ask"] for x in items if "ask" in x} - set(QUESTIONS))
    assert not unknown, "no such question in QUESTIONS: %s" % unknown
    spot = lambda x: x.get("stop") if x.get("stop") in names else "other"
    used = sorted(set(map(spot, items)), key=numbers.get)
    codes = {}
    for s in used:
        here = sorted((x for x in items if spot(x) == s), key=lambda x: x["no"])
        for i, x in enumerate(here):
            codes[x["no"]] = "%d%s" % (numbers[s], chr(ord("a") + i))
    line = lambda x: "  %s #%d %s%s" % (codes[x["no"]], x["no"], x["title"], " (%s)" % x["hint"] if "hint" in x else "")
    listed = sorted(items, key=lambda x: codes[x["no"]])
    print("SPOTS")
    print("\n".join("%d %s" % (numbers[s], names.get(s, "Not sorted yet")) for s in used))
    new = [x for x in listed if x.get("new")]
    listed = [x for x in listed if not x.get("new")]
    if new:
        print("\nNEW SINCE MY LAST RUN (only if I'm playing, or have played the latest version)")
        print("\n".join(map(line, new)))
    print("\nTHE BIG QUESTIONS")
    n = 0
    for key, question in QUESTIONS.items():
        here = [x for x in listed if x.get("ask") == key]
        if here:
            n += 1
            print("Q%d. %s" % (n, question))
            print("\n".join(map(line, here)))
    look = [x for x in listed if "ask" not in x]
    if look:
        print("\nNEEDS A PROPER LOOK (only while I'm playing)")
        print("\n".join(map(line, look)))


if __name__ == "__main__":
    main()
