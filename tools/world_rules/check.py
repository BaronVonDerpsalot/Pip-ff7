#!/usr/bin/env python3
"""The world's own rules, read out of the words: what Pip never does, who wears whose colours, when the sea is out, and what an update must keep.

  python3 tools/world_rules/check.py               what is wrong, and exit 1 if anything is
  python3 tools/world_rules/check.py --self-test   does it still find one of each kind of mistake
  python3 tools/world_rules/check.py --list        things worth a look that fail nothing: jokes told often, people who never notice, promises
  python3 tools/world_rules/check.py --update      only what would stop an update to the player (tools/build/update.py asks)
  python3 tools/world_rules/check.py --given       an update has gone to the player: what she has now is what the next one must keep

The lists it goes by are rules.json beside it. docs/recipes/world-rules.md.
"""
import json, re, sys
from collections import defaultdict
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
GIVEN = HERE / "given.json"
NOT_SAID = {"credits", "playthrough", "playthrough_map", "glossary", "quests", "story", "nudges", "routines", "days", "map"}
SPOKEN = re.compile(r"^([A-Z][\w .'-]*?)(?: \[[^\]]*\])?: (.+)")
ONES = "one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen".split()
TENS = "twenty thirty forty fifty sixty seventy eighty ninety hundred thousand million".split()
# "one" is hardly ever a count ("that one"), and a number run into another (sixty-twelve) is one he made up
NUMBER = re.compile(r"(?<![\w-])(" + "|".join(ONES[1:] + TENS) + r"|\d+)(?![\w-])", re.I)
SLEEPS = [
    re.compile(r"^\(.*\bPip\b[^.]*\b(falls? asleep|is asleep|fast asleep|sleeps|snores|dreams|naps|wakes(?: up)?|nods off)\b", re.I),
    re.compile(r"^Pip(?: \[[^\]]*\])?: .*\bI(?:'m| am| was| fell| must have been)? ?(asleep|slept|dreamt|dreamed|dream|woke|napped|(?:had|have|need) a (?:nap|dream|sleep))\b", re.I),
    re.compile(r"^(?!Pip)[A-Z][\w .']*: .*\b(you were asleep|you slept|you've slept|did you sleep|while you slept|when you woke|you fell asleep|Pip(?:'s| is) asleep|sleep well)\b", re.I),
]
READS = re.compile(r"^Pip(?: \[[^\]]*\])?: .*\b(?:I|I'll|I've|I can|I could|let me) (?:just )?(?:read|reads|have read)\b", re.I)
# told as so, not as when or if ("when the sea's out you can walk to it" is always true)
SEA_OUT = re.compile(r"(?<!when )(?<!once )(?<!until )(?:\bthe |^)(?:sea|tide|water)(?:'s| is| has) (?:gone )?out\b(?! and | of )|\blow tide\b", re.I)
SEA_IN = re.compile(r"(?<!when )(?<!once )(?<!until )(?:\bthe |^)(?:sea|tide|water)(?:'s| is| has) (?:come |right |very )?(?:in|up|close|high)\b(?! and out)|\bhigh tide\b", re.I)


class World:
    """Everything the rules are about, as text, so that a test can spoil a copy."""

    def __init__(self, root: Path = ROOT):
        self.rules = json.loads((HERE / "rules.json").read_text(encoding="utf-8"))
        self.given = json.loads(GIVEN.read_text(encoding="utf-8")) if GIVEN.exists() else {}
        self.lines = {p.stem: p.read_text(encoding="utf-8") for p in sorted((root / "lines").glob("*.txt"))}
        self.lines |= {"chat_" + p.stem: p.read_text(encoding="utf-8") for p in sorted((root / "lines/tide_chat").glob("*.txt"))}   # Pip and Firefly, as they walk
        self.menu = (root / "lines/menu.cfg").read_text(encoding="utf-8")
        self.towns = {p.stem: p.read_text(encoding="utf-8") for p in sorted((root / "scripts/towns").glob("*.gd"))}
        self.clothes = (root / "scripts/clothes_kit.gd").read_text(encoding="utf-8")
        self.scenes = {"res://" + p.relative_to(root).as_posix() for p in (root / "scenes").rglob("*.tscn")}

    def talks(self, file: str):
        """(talk, when, [(line number, text)]) for each talk in a lines file."""
        out, lines, when = "", [], ""
        for i, l in enumerate(self.lines.get(file, "").split("\n"), 1):
            if l.startswith("=="):
                if out:
                    yield out, when, lines
                out, lines, when = (l[2:].split() or [""])[0], [], ""
            elif l.startswith("when:"):
                when = l
            elif l.strip() and not l.startswith("#"):
                lines.append((i, l))
        if out:
            yield out, when, lines

    def said(self):
        for f in self.lines:
            if f not in NOT_SAID:
                for talk, when, lines in self.talks(f):
                    yield f, talk, when, lines


def kept_by_an_update(w: World) -> dict:
    """What a saved game can name."""
    canon = set()
    for t in w.lines.values():
        canon.update(re.findall(r"\| canon:(\w+=\w+)", t))
    return {
        "chapters": re.findall(r"(?m)^== (\w+)", w.lines["story"]),
        "quests": re.findall(r"(?m)^== (\w+)", w.lines["quests"]),
        "items": sorted(set(re.findall(r"(?m)^\[item\.(\w+)\]", w.menu))),
        "answers": sorted(canon),
    }


def check(w: World) -> list[str]:
    bad: list[str] = []
    excused = {**w.rules["allowed"], **w.rules["asked"]}
    used = set()

    def wrong(where: str, what: str):
        if where in excused:
            used.add(where)
        else:
            bad.append(f"{where}: {what}")

    tidesend = set(w.rules["tidesend"])
    for f, talk, when, lines in w.said():
        where = f"{f}/{talk}"
        before = []
        for i, l in lines:
            who = SPOKEN.match(l)
            if any(r.search(l) for r in SLEEPS):
                wrong(where, f"Pip never sleeps, he rests his eyes (line {i}): {l}")
            if READS.search(l):
                wrong(where, f"Pip can't read (line {i}): {l}")
            if who and who[1] == "Pip" and f.split("_")[0] in tidesend:
                new = [n for n in NUMBER.findall(who[2]) if not any(re.search(rf"\b{n}\b", b, re.I) for b in before)]
                if new:
                    wrong(where, f"Pip doesn't do numbers, unless he has just been told one or makes it up (line {i}): {l}")
            if who and who[1] == "Tad":
                if re.search(r"\b(?:my boy|son|old chap|I say)\b", who[2]):
                    wrong(where, f"Tad doesn't talk like that (line {i}): {l}")
                if re.search(r"(?<!Young Master )\bPip\b", who[2]):
                    wrong(where, f"Tad calls him Young Master Pip (line {i}): {l}")
            before.append(l)
        town = next((t for p, t in w.rules["tide_towns"].items() if talk.startswith(p)), "")
        if town:   # a stranger, a door or a shout can come at any tide
            by_chance = re.search(r"_(street|passing|doors)$", f) is not None
            code = "\n".join(t for n, t in w.towns.items() if n.startswith(town))
            for i, l in lines:
                tide = "low" if SEA_OUT.search(l) else "high" if SEA_IN.search(l) else ""
                if not tide or l.startswith("("):
                    continue
                if by_chance and re.search(r"_(low|mid|high)_", talk) is None and "tide" not in when:
                    wrong(where, f"says where the sea is, and can be said at any tide: name it ..._{tide}_1 (line {i}): {l}")
                elif not by_chance and re.search(rf'"{talk}"[^\n]*\n[^\n]*tide|tide[^\n]*"{talk}"', code) is None:
                    wrong(where, f"says where the sea is, and nothing by its name in scripts/towns/{town}*.gd looks at the tide (line {i}): {l}")

    for f, talks in w.rules["serious"].items():
        there = {t: lines for t, _, lines in w.talks(f)}
        for t in talks:
            if t not in there:
                bad.append(f"{f}/{t}: on the list of serious scenes, and there is no such talk")
            elif f"{f}/{t}" not in w.rules["fart_on_purpose"]:
                for i, l in there[t]:
                    if re.match(r"fart\b", l) or re.search(r"^\(.*\bPip farts|^\(.*\bfarts\b", l):
                        bad.append(f"{f}/{t}: a fart in a serious scene, and the user hasn't said yes to it (line {i}): {l}")

    folk = "\n".join(w.towns.values())
    wears = dict(re.findall(r'(?m)^const (\w+) := \{"creature".*?"outfit": "(\w+)"', folk))
    for who, outfit in w.rules["officials"].items():
        if wears.get(who) != outfit:
            bad.append(f"{who} serves one of the cousins and should wear {outfit}, not {wears.get(who, 'nothing')}")
    for who, outfit in wears.items():
        if outfit in w.rules["wardrobe"] and who not in w.rules["officials"]:
            bad.append(f"{who} wears {outfit}: only the cousins' own people do (officials in rules.json)")
    for outfit, colour in w.rules["wardrobe"].items():
        if f'"{outfit}": "{colour}"' not in w.clothes:
            bad.append(f"{outfit} isn't {colour} any more (scripts/clothes_kit.gd)")

    for flag in re.findall(r"(?m)^on_set: (\w+) \|.*\bpebbles:-\d+", "\n".join(w.lines.values())):
        if flag not in w.rules["spends"]:
            bad.append(f"update: {flag} costs pebbles: if the main story needs it, she can be stuck without the money. Say in `spends` (rules.json) why she can't be")
    for name, code in w.towns.items():
        if re.search(r"GameState\.pebbles -= ", code):
            bad.append(f"update: {name}.gd takes pebbles away by itself: only a shop does (Shop.buy), and never for something the main story needs")

    now = kept_by_an_update(w)
    for kind, had in w.given.items():
        if kind not in now:
            continue
        for gone in [x for x in had if x not in now[kind]]:
            bad.append(f"update: {gone} is gone from the {kind}, and her save may hold it")
    had = w.given.get("chapters", [])
    if [c for c in now["chapters"] if c in had] != [c for c in had if c in now["chapters"]]:
        bad.append("update: the chapters she has are in another order, so a save between two of them goes backwards")
    last = max((now["chapters"].index(c) for c in had if c in now["chapters"]), default=-1)
    for c in now["chapters"][:last + 1]:
        if c not in had:
            bad.append(f"update: chapter {c} is new and comes before {now['chapters'][last]}, which she may have done: it would pull her back. Put it at the end")

    for where in excused:
        if not excused[where]:
            bad.append(f"{where}: excused without a reason (rules.json)")
        elif where not in used:
            bad.append(f"{where}: excused, and there is nothing wrong with it any more: take it out of rules.json")
    return bad


SPOILT = {   # what to plant -> what must be said about it
    "a dream": ("lines", "quay", "Pip [happy]: I had a dream about a bun.", "never sleeps"),
    "a nap in the action": ("lines", "strand", "(Pip curls up on the sand and falls asleep.)", "never sleeps"),
    "a good night": ("lines", "tad", "Tad: Did you sleep all right?", "never sleeps"),
    "reading": ("lines", "strand", "Pip [happy]: I can read that!", "can't read"),
    "counting": ("lines", "quay", "Pip [happy]: That's seven bells!", "doesn't do numbers"),
    "a wrong name": ("lines", "tad", "Tad: Come along, Pip.", "Young Master Pip"),
    "a wrong word": ("lines", "tad", "Tad: Well done, son.", "doesn't talk like that"),
    "the sea at any time": ("lines", "quay_passing", "Neighbour: The sea's gone out.", "any tide"),
    "the sea in the quest": ("lines", "quay", "Mr Peel: The sea's gone out.", "looks at the tide"),
}


def self_test() -> list[str]:
    missed = []
    for name, (_, f, line, want) in SPOILT.items():
        w = World()
        start = "qy_zz_1" if f.startswith("quay") else "st_zz_1" if f.startswith("strand") else "dv_zz_1"
        w.lines[f] += f"\n\n== {start}\n{line}\n"
        if not any(want in b and "_zz_" in b for b in check(w)):
            missed.append(f"{name} got past: {line}")

    def spoil(name: str, want: str, how):
        w = World()
        how(w)
        if not any(want in b for b in check(w)):
            missed.append(f"{name} got past")

    def put(d, k, a, b):
        assert a in d[k], a
        d[k] = d[k].replace(a, b, 1)
    spoil("a fart at the goodbye", "serious scene", lambda w: put(w.lines, "tad", "== dv_tad_bye_jacket\n", "== dv_tad_bye_jacket\n(Pip farts.)\n"))
    spoil("the wrong livery", "should wear", lambda w: put(w.towns, "divide_folk", '"outfit": "duchess_servant"', '"outfit": "archduke_servant"'))
    spoil("a stranger in livery", "only the cousins", lambda w: put(w.towns, "strand_folk", '"outfit": "cap"', '"outfit": "duchess_servant"'))
    chapters = kept_by_an_update(World())["chapters"]
    spoil("a chapter put in the middle", "pull her back", lambda w: put(w.lines, "story", f"== {chapters[3]}\n", f"== wk_new\ntitle: New\n\n== {chapters[3]}\n"))
    spoil("a quest taken out", "is gone from the quests", lambda w: put(w.lines, "quests", "== owls_letter", "== owls_post"))
    spoil("a toll on the road", "costs pebbles", lambda w: w.lines.update(story_3d=w.lines["story_3d"] + "\non_set: gate_paid | pebbles:-50\n"))
    spoil("an excuse nobody needs", "take it out", lambda w: w.rules["allowed"].update({"tad/dv_tad": "why not"}))
    return missed


def listing(w: World) -> list[str]:
    out = []
    for name, g in w.rules["gags"].items():
        per = defaultdict(list)
        for f, talk, _, lines in w.said():
            for i, l in lines:
                m = SPOKEN.match(l)
                if m and (g["who"] in ("", m[1])) and re.search(g["words"], m[2], re.I):
                    region = "Tidesend" if f.split("_")[0] in w.rules["tidesend"] else "before Tidesend"
                    per[region].append(f"{f}/{talk}")
        for region, at in per.items():
            out.append(f"{'MORE THAN ONCE  ' if len(at) > 1 else ''}{name}, {region}: {len(at)} ({', '.join(at)})")
    for town in ("divide", "strand", "quay"):
        ids = [t for t, _, _ in w.talks(town)]
        roots = sorted({t[:-6] for t in ids if t.endswith("_again")})
        same = [r for r in roots if not any(t.startswith(r + "_") and not re.search(r"_(again|\d+)$", t) for t in ids)]
        out.append(f"{town}: {len(roots)} people with something to say twice, and no line of their own for after the big change: {', '.join(same) or 'nobody'}")
    asked = defaultdict(int)
    for t in list(w.lines.values()) + list(w.towns.values()):
        for q in re.findall(r"(?<!\| )canon:(\w+)", t):
            asked[q] += 1
    for q in sorted({a.split("=")[0] for a in kept_by_an_update(w)["answers"]}):
        out.append(f"answer {q}: {asked[q]} places read it" + ("   NOBODY EVER BRINGS IT UP" if asked[q] == 0 else ""))
    return out + [f"waiting on the user: {k}: {v}" for k, v in w.rules["asked"].items()]


def main():
    if "--given" in sys.argv:
        GIVEN.write_text(json.dumps(kept_by_an_update(World()), indent="\t") + "\n", encoding="utf-8")
        print(f"{GIVEN.name} now holds what is on this branch")
    elif "--self-test" in sys.argv:
        missed = self_test()
        print("\n".join(missed) or "all the planted mistakes found")
        sys.exit(1 if missed else 0)
    elif "--list" in sys.argv:
        print("\n".join(listing(World())))
    else:
        bad = [b for b in check(World()) if "--update" not in sys.argv or b.startswith("update:")]
        print("\n".join(bad) or "world rules read, nothing broken")
        sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
