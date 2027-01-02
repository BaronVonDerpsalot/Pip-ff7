#!/usr/bin/env python3
"""Conditions that can never come true.

Every line, quest and evening that waits for something says so in a check, such as flag:lm_welcomed or town:quay:paid (the kinds are at the top of
lines/quests.txt). One that is misspelt, or waits for something nothing ever does, is silent: the line is simply never said. This reads them all,
in lines/, data/ and scripts/, and names the ones that can't pass: a kind or a name that doesn't exist, a flag nothing sets, a thing a town never
keeps, a talk nobody plays, two checks side by side that can't both hold, and a case that one above it always beats.

  python3 tools/conditions/check.py            what is wrong, and exit 1 if anything is
  python3 tools/conditions/check.py --self-test    does it still find one of each kind of mistake
  python3 tools/conditions/check.py --list     every check there is, and how many places ask it

Something that is right but waits for work not built yet goes in KNOWN below, with the reason. docs/recipes/conditions.md.
"""
import json, re, sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KINDS = ["flag", "item", "pebbles", "met", "talked", "woken", "npc", "visited", "quest", "town", "canon", "ch", "wake_all"]
CHECK = re.compile(r"(?<![\w/:.])(!?)(" + "|".join(KINDS) + r"):([A-Za-z0-9_*][A-Za-z0-9_:/+=.*-]*)")
# a check that is right, but nothing can make it true yet: why, and which issue will
KNOWN: dict[str, str] = {
    "flag:tamsin_met": "only games saved before her hello and her favour were one talk have it, and it is there for them",
}


def read(p: Path) -> str:
    return p.read_text(encoding="utf-8", errors="replace")


def code(text: str) -> str:
    """GDScript without its comments."""
    out = []
    for line in text.split("\n"):
        quote = ""
        for i, c in enumerate(line):
            if quote:
                if c == quote and line[i - 1] != "\\":
                    quote = ""
            elif c in "\"'":
                quote = c
            elif c == "#":
                line = line[:i]
                break
        out.append(line)
    return "\n".join(out)


class Game:
    """Everything a check could name, and everything that could make it true."""

    def __init__(self, root: Path = ROOT):
        self.root = root
        self.scripts = {p: code(read(p)) for p in sorted((root / "scripts").rglob("*.gd"))}
        self.lines = {p: read(p) for p in sorted((root / "lines").rglob("*")) if p.suffix in (".txt", ".cfg")}
        self.data = {p: read(p) for p in sorted((root / "data").rglob("*.json")) if not {"review", "districts"} & set(p.parts) and p.stat().st_size < 2_000_000}
        # the debug menu and the review list set things to look at them, which is not the game doing it
        self.playing = {p: t for p, t in self.scripts.items() if "debug" not in p.parts and "review" not in p.parts}
        self.setters()
        self.quests = set(re.findall(r"(?m)^== (\w+)", read(root / "lines/quests.txt")))
        self.chapters = re.findall(r"(?m)^== (\w+)", read(root / "lines/story.txt"))
        self.talks = {m for t in self.lines.values() for m in re.findall(r"(?m)^== (\S+)", t)}
        self.items = set(re.findall(r"(?m)^\[item\.(\w+)\]", read(root / "lines/menu.cfg")))
        self.picks = set(re.findall(r"\| canon:(\S+)", read(root / "lines/canon.txt")))
        # talks put together from a pattern in the code: "qy_house_%d", "dv_%s_after"
        made = {s for t in self.playing.values() for s in re.findall(r"\"(\w*%[sd][\w%]*)\"", t) if len(s.replace("%s", "").replace("%d", "")) > 3}
        self.made = re.compile("|".join(re.sub(r"%[sd]", r"\\w+", s) for s in sorted(made)) or r"$^")
        self.towns()

    def setters(self):
        """Every string that is somewhere other than in a question about it."""
        names, starts = set(), set()
        for t in self.playing.values():
            t = re.sub(r"get_flag\(\s*\"[^\"]*\"", "get_flag(", t)
            for s in re.findall(r"\"((?:[^\"\\\n]|\\.)*)\"", t):
                bare = CHECK.sub(" ", s)
                names.update(re.findall(r"[\w:]+", bare))
                if re.fullmatch(r"\w+[_:]", s):
                    starts.add(s)
                if "%" in s and re.match(r"\w+_%|\w+:%", s):
                    starts.add(s.split("%")[0])
        for t in list(self.lines.values()) + list(self.data.values()):
            for line in t.split("\n"):
                if not line.lstrip().startswith(("#", "(")) and not re.match(r"[A-Z][\w' .]*(\[\w+\])?:", line):   # not what somebody says
                    names.update(re.findall(r"[\w:]+", CHECK.sub(" ", line)))
        names.update([part for n in names if ":" in n for part in n.split(":")])   # count:yarn_found, sets:tub_counted
        self.names, self.starts = names, starts

    def settable(self, flag: str) -> bool:
        return flag in self.names or any(flag.startswith(s) and len(s) > 3 for s in self.starts)

    def asked(self):
        """Every check with where it is: (file, line number, [(not, kind, rest), ...]) for the ones that have to hold together."""
        for p, t in list(self.lines.items()) + list(self.data.items()) + list(self.scripts.items()):
            for n, line in enumerate(t.split("\n"), 1):
                if p.suffix in (".txt", ".cfg") and line.lstrip().startswith("#"):
                    continue
                strings = re.findall(r"\"((?:[^\"\\\n]|\\.)*)\"", line) if p.suffix in (".gd", ".json") else [line]
                for s in strings:
                    got = [(m[1] == "!", m[2], m[3].rstrip(".:+-/")) for m in CHECK.finditer(s)]
                    if got:
                        yield p.relative_to(self.root), n, got

    def towns(self):
        """What each town of Tidesend keeps (GameState.towns), and which of it is ever written."""
        self.kept: dict[str, set[str]] = defaultdict(set)
        for p, t in self.playing.items():
            key = re.search(r"const KEY\b[^=]*=\s*\"(\w+)\"", t)
            if not key:   # the few in trouble in a district with no story of its own yet
                key = re.search(r"^extends HelpingQuest()", t, re.M) and [None, p.name.removesuffix("_helping.gd")]
            if not key:
                continue
            for listed in re.findall(r"const KEPT\b[^=]*=\s*\[([^\]]*)\]", t):
                about = "\n".join(x for q, x in self.playing.items() if q.parent == p.parent)
                about = re.sub(r"(?m)^\s*var .*$", "", about)
                about_sets = {a + b for a in re.findall(r"set\(\"(\w+_)\" \+", about) for b in re.findall(r"\"(\w+)\"", about)}   # set("put_" + id, true)
                for k in re.findall(r"\"(\w+)\"", listed):
                    if re.search(r"\b%s\b(\[[^\]]*\])?\s*(\+?=(?!=)|\.append|\.assign)|set\([^)\n]*\"%s\"|\"%s\":" % (k, k, k), about) or k in about_sets:
                        self.kept[key[1]].add(k)
            for d in re.findall(r"towns\[KEY\]\s*=\s*\{([^\n]*)\}", t):
                self.kept[key[1]].update(re.findall(r"\"(\w+)\":", d))

    def played(self, talk: str) -> bool:
        return talk in self.names or bool(self.made.fullmatch(talk))

    def wrong(self, kind: str, rest: str) -> str:
        """Why this check can never pass, or ""."""
        parts = rest.split(":")
        name = parts[0]
        if kind == "flag":
            flag = ":".join(parts[:-1]) if len(parts) > 1 and parts[-1].isdigit() else rest
            return "" if self.settable(flag) else f"nothing ever sets the flag {flag}"
        if kind == "item":
            if name not in self.items:
                return f"lines/menu.cfg has no item called {name}"
            return "" if name in self.names else f"nothing ever gives him the {name}"
        if kind == "quest":
            return "" if name in self.quests else f"lines/quests.txt has no quest called {name}"
        if kind == "ch":
            return "" if name in self.chapters or name.removesuffix("_done") in self.chapters else f"lines/story.txt has no chapter called {name}"
        if kind == "canon":
            return "" if name in self.picks or any(p.startswith(name + "=") for p in self.picks) else f"lines/canon.txt has no answer {name}"
        if kind in ("met", "talked", "woken", "npc"):
            return "" if name in self.names else f"there is nobody called {name}"
        if kind == "visited":
            return "" if (self.root / rest.removeprefix("res://").lstrip("/")).exists() or "tscn" not in rest else f"there is no scene {rest}"
        if kind == "town":
            if name not in self.kept:
                return f"no town called {name} keeps anything"
            for one in (parts[1] if len(parts) > 1 else "").split("+"):
                why = [self.keeps(name, k) for k in one.split("/")]
                if all(why):
                    return why[0]
                typo = [w for w in why if w and "never" not in w]   # the others would do, but this one is a mistake
                if typo:
                    return typo[0]
        return ""

    def keeps(self, town: str, key: str) -> str:
        if key in self.kept[town]:
            return ""
        if key not in self.talks:
            return f"{town} doesn't keep {key}, and it isn't a talk either"
        return "" if self.played(key) else f"the talk {key} is never played"

    def clash(self, got) -> str:
        """Why these can't all hold at once, or ""."""
        want = {(k, r) for neg, k, r in got if not neg}
        never = {(k, r) for neg, k, r in got if neg}
        for k, r in want & never:
            return f"it wants {k}:{r} and not {k}:{r}"
        # a chapter stays open once it is, and is done before the next one opens
        at = {c: i for i, c in enumerate(self.chapters)}
        when = lambda r: 2 * at[r.removesuffix("_done")] + r.endswith("_done") if r.removesuffix("_done") in at else None
        for k, r in want:
            for k2, r2 in never:
                if k == k2 == "ch" and when(r) is not None and when(r2) is not None and when(r2) <= when(r):
                    return f"by the time ch:{r} is true, ch:{r2} is too"
        return ""

    def hidden(self, where: str, got) -> str:
        """Somebody's `case:` lines are read from the top, and the first that passes is said. Is one above this always true when this is?"""
        for above in self.cases.get(where, []):
            if above <= set(got):
                return "it is never reached: a case above it is true whenever it is"
        return ""

    def faults(self):
        """(where, the check, why) for each that can never come true."""
        out = []
        for p, n, got in self.asked():
            for _neg, kind, rest in got:
                why = self.wrong(kind, rest)
                if why and f"{kind}:{rest}" not in KNOWN:
                    out.append((f"{p}:{n}", f"{kind}:{rest}", why))
        for p, t in self.playing.items():   # the same question asked in code: folk.heard.has("dv_tad_bed")
            if p.parent.name == "towns":
                for m in re.finditer(r"heard(?:\.has)?\(\"(\w+)\"\)", t):
                    why = "no talk is called that" if m[1] not in self.talks else "" if self.played(m[1]) else "it is never played"
                    if why:
                        out.append((f"{p.relative_to(self.root)}:{t[:m.start()].count(chr(10)) + 1}", f"heard {m[1]}", why))
        for where, got, odd in self.lists():
            for o in odd:
                out.append((where, o, "I don't know this kind of check"))
            why = self.clash(got) or self.hidden(where, got)
            if why:
                out.append((where, " + ".join(("!" if a else "") + f"{b}:{c}" for a, b, c in got), why))
        return out

    def lists(self):
        """The checks that all have to hold together: one `when:` line, or one "when": [...] in a json."""
        own = re.compile(r"(beat|seen):\w+")   # the glossary's own two
        self.cases: dict[str, list] = {}
        for p, t in self.lines.items():
            above: list = []
            for n, line in enumerate(t.split("\n"), 1):
                if line.startswith("=="):
                    above = []
                m = re.match(r"\s*(when|starts|opens|needs|over|case|here|away|follows):\s*([^|]*)", line)
                if m and ":" in m[2] and "res://" not in m[2]:
                    parts = [x.strip() for x in re.split(r"\s\+\s", m[2].strip())]
                    it = self._list(f"{p.relative_to(self.root)}:{n}", parts, own)
                    if m[1] == "case":
                        self.cases[it[0]] = list(above)
                        above.append(set(it[1]))
                    yield it
        for p, t in self.data.items():
            for m in re.finditer(r"\"(?:when|needs)\":\s*\[([^\]\[{}]*)\]", t):
                parts = re.findall(r"\"([^\"]*)\"", m[1])
                if any(":" in x for x in parts):
                    yield self._list(f"{p.relative_to(self.root)}:{t[:m.start()].count(chr(10)) + 1}", parts, own)

    @staticmethod
    def _list(where, parts, own):
        got, odd = [], []
        for x in parts:
            m = CHECK.fullmatch(x)
            if m:
                got.append((m[1] == "!", m[2], m[3]))
            elif not own.fullmatch(x):
                odd.append(x)
        return where, got, odd


# one of every kind of mistake, and a few that are right
PLANTED = """== npc planted
when: flag:lm_welcommed
when: itme:small_flannel
when: item:small_flanel
when: met:fennick_glisade
when: quest:tiptoes
when: ch:wk_arive
when: canon:crate=som
when: town:quay:payed
when: town:quay:qy_peal
when: town:quays:paid
when: ch:wk_arrive_done + !ch:wk_arrive
when: flag:lm_welcomed + !flag:lm_welcomed
case: flag:lm_welcomed | a
case: flag:lm_welcomed + flag:firefly_joined | b
"""
RIGHT = """== npc right
when: flag:lm_welcomed + !flag:firefly_joined
when: town:quay:paid/qy_peel
when: ch:wk_arrive + !ch:wk_arrive_done
case: flag:lm_welcomed + flag:firefly_joined | b
case: flag:lm_welcomed | a
"""


def self_test() -> int:
    game = Game()
    was = len(game.faults())
    at = ROOT / "lines/planted.txt"
    game.lines = {at: PLANTED}
    game.data, game.scripts, game.playing = {}, {}, {}
    found = {int(where.split(":")[1]) for where, _w, _y in game.faults()}
    want = {n for n, line in enumerate(PLANTED.split("\n"), 1) if line.startswith("when")} | {PLANTED.count("\n")}
    game.lines = {at: RIGHT}
    wrong = game.faults()
    print(f"{len(found & want)} of {len(want)} mistakes found, {len(wrong)} right ones blamed, {was} in the game")
    for n in sorted(want - found):
        print("  missed: " + PLANTED.split("\n")[n - 1])
    for w in wrong:
        print("  blamed:", *w)
    return 0 if found == want and not wrong else 1


def main() -> int:
    if "--self-test" in sys.argv:
        return self_test()
    game = Game()
    if "--list" in sys.argv:
        count: dict[str, int] = defaultdict(int)
        for _p, _n, got in game.asked():
            for _neg, kind, rest in got:
                count[f"{kind}:{rest}"] += 1
        for c in sorted(count):
            print(f"{count[c]:4}  {c}")
        return 0
    bad = game.faults()
    for where, what, why in bad:
        print(f"{where}: {what}: {why}")
    print(f"{sum(len(g) for _p, _n, g in game.asked())} checks read, {len(bad)} can never come true")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
