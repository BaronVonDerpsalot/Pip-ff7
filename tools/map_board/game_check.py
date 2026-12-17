#!/usr/bin/env python3
"""Checks a region's game-data sidecar against its scene spec and prints the gaps.

Usage: python3 tools/map_board/game_check.py specs/<region>.json [specs/game/<region>.game.json]
Format and reasons: docs/map-board-game-fields.md. Read-only; never touches the board.
Refs are "District:key" (a scene), "District" (a whole district) or "overworld:main" / "overworld:second".
Flag grammar is lines/quests.txt's (flag:x, quest:x, item:x:n, woken:x, wake_all:Area) plus tide:low|mid|high.
"""
import json, os, re, sys
from collections import Counter, defaultdict

CHECK = re.compile(r"^(flag|quest|item|woken|talked|wake_all|tide)(:[A-Za-z0-9_]+){1,2}$")


def main(spec_path, side_path=None):
    region = json.load(open(spec_path, encoding="utf-8"))["regions"][0]
    side_path = side_path or os.path.join(os.path.dirname(spec_path), "game", os.path.basename(spec_path).replace(".json", ".game.json"))
    scenes, kind_of, dists = {}, {}, {}
    for d in region["districts"]:
        dists[d["name"]] = d
        for t, s in [("centre", d["centre"])] + [(t["type"], s) for t in d["tails"] for s in t["scenes"]]:
            ref = f"{d['name']}:{s['key']}"
            scenes[ref] = s
            kind_of[ref] = t
            if s.get("overworld"):
                scenes[f"overworld:{s['overworld']}"] = s
    gates = [tuple(g) for g in region.get("gates", [])]
    n = len([r for r in scenes if not r.startswith("overworld")])
    print(f"{region['name']}: {n} scenes, {len(dists)} districts, {len(gates)} gates in the spec")
    if not os.path.exists(side_path):
        print(f"  No game sidecar ({side_path}): nothing is pinned. Every gate is open, no scene has an NPC, quest, pickup, fight or music.")
        return 0
    g = json.load(open(side_path, encoding="utf-8"))
    probs, gaps = [], []
    used = defaultdict(set)  # scene ref -> what pins it

    def ref_ok(ref, what):
        base = ref if ":" in ref else ref
        if ref in dists:
            return True
        if ref not in scenes:
            probs.append(f"{what}: '{ref}' is not a scene or district in the spec.")
            return False
        return True

    def pin(ref, what):
        if isinstance(ref, list):
            for x in ref:
                pin(x, what)
            return
        if ref_ok(ref, what) and ref in scenes:
            used[ref].add(what.split(":")[0])

    sets_, needs = set(), []
    cast = {c["id"]: c for c in g.get("cast", [])}
    for c in cast.values():
        if not c.get("at"):
            gaps.append(f"cast '{c['id']}' has no home scene.")
        for r in c.get("at", []):
            pin(r, "cast")
    for q in g.get("quests", []):
        if q.get("giver") and q["giver"] not in cast:
            probs.append(f"quest '{q['id']}': giver '{q['giver']}' is not in cast.")
        for s in q.get("steps", []):
            if not s.get("at"):
                gaps.append(f"quest '{q['id']}' step '{s.get('id')}' has no scene.")
            for r in ([s["at"]] if isinstance(s.get("at"), str) else s.get("at", [])):
                pin(r, "quest")
            for f in s.get("sets", []):
                sets_.add(f)
            if s.get("check") and not CHECK.match(s["check"]):
                probs.append(f"quest '{q['id']}' step '{s.get('id')}': check '{s['check']}' is not in the flag grammar.")
    groups = defaultdict(list)
    for p in g.get("pickups", []):
        pin(p["at"], "pickup")
        for f in p.get("sets", []):
            sets_.add(f)
        if p.get("group"):
            groups[p["group"]].append(p)
    for k, ps in groups.items():
        total = {p["n"].split("/")[1] for p in ps if "/" in p.get("n", "")}
        have = sorted(int(p["n"].split("/")[0]) for p in ps if "/" in p.get("n", ""))
        if total and have != list(range(1, int(max(total)) + 1)):
            gaps.append(f"pickup group '{k}': pieces {have} of {sorted(total)}.")
    for e in g.get("encounters", []):
        for r in ([e["at"]] if isinstance(e["at"], str) else e["at"]):
            pin(r, "fight")
        if e.get("item"):
            pin(e["item"]["at"], "pickup")
        for f in e.get("sets", []):
            sets_.add(f)
    gate_conds = {}
    for x in g.get("gates", []):
        a, b = x["a"], x["b"]
        pin(a, "gate"); pin(b, "gate")
        if not CHECK.match(x.get("needs", "")) and x.get("needs"):
            probs.append(f"gate {a} to {b}: needs '{x['needs']}' is not in the flag grammar.")
        gate_conds[frozenset((a, b))] = x
        if x.get("needs"):
            needs.append((f"gate {a} to {b}", x["needs"]))
        for f in x.get("sets", []):
            sets_.add(f)
    for a, b, *_ in gates:
        if frozenset((a, b)) not in gate_conds and g.get("gates_default") != "open":
            gaps.append(f"gate {a} to {b} has no condition (open from the start).")
    for r, s in scenes.items():
        if r.startswith("overworld") and f"overworld:{s['overworld']}" == r:
            cond = [x for x in g.get("gates", []) if r in (x["a"], x["b"])]
            if not cond:
                gaps.append(f"road {r} has no condition (when does it open?).")
    for d in dists:
        a = g.get("audio", {}).get(d)
        if not a:
            gaps.append(f"district '{d}' has no music or ambience.")
    for v in g.get("variants", []):
        pin(v["at"], "variant")
    for r in g.get("lights", []):
        pin(r, "light")
    for f in g.get("flags", {}):
        sets_.add(f)
    for what, cond in needs:
        m = re.match(r"^(flag|quest|tide):([A-Za-z0-9_]+)", cond)
        if m and m.group(1) == "flag" and m.group(2) not in sets_:
            gaps.append(f"{what} needs '{cond}', but nothing sets {m.group(2)}.")
    orphan = [r for r in scenes if not r.startswith("overworld") and r not in used]
    byk = Counter(kind_of[r] for r in orphan)
    cnt = Counter(w for ws in used.values() for w in ws)
    print(f"  pinned: {n - len(orphan)}/{n} scenes; by kind {dict(cnt)}")
    print(f"  cast {len(cast)}, quests {len(g.get('quests', []))}, pickups {len(g.get('pickups', []))}, fights {len(g.get('encounters', []))}, spec gates with an entry {sum(1 for a, b, *_ in gates if frozenset((a, b)) in gate_conds)}/{len(gates)}")
    print(f"  scenes nothing pins: {len(orphan)} by tail type {dict(byk)}")
    for r in orphan[:12]:
        print(f"    {r}  {scenes[r]['name']}  ({kind_of[r]})")
    for p in probs:
        print("  PROBLEM:", p)
    for x in gaps:
        print("  gap:", x)
    return 1 if probs else 0


if __name__ == "__main__":
    sys.exit(main(*sys.argv[1:3]))
