"""Check a region spec for the Map planning board before importing it.

Usage: python tools/map_board/spec_check.py tools/map_board/specs/<region>.json

Checks what board.html's importer (growApply) silently drops or gets wrong, plus
the house rules for scene specs (docs/recipes/region-specs.md). Prints counts and
problems; exits 1 if there is any problem.
"""
import json
import re
import sys
from collections import Counter, defaultdict

SHOTS = {"close", "mid", "wide"}
KINDS = {"lane", "plaza", "junction", "yard", "clearing"}
ENVS = {"ext", "extnosky", "int"}
TAIL_TYPES = {"shop", "quest", "vista", "secret", "minigame", "lore", "landmark", "home", "shortcut", "street"}
PROPS = {"stall", "shopfront", "house", "hut", "barn", "tree", "oak", "bush", "rock", "barrel", "crate", "lamp",
         "sign", "bench", "fence", "lowwall", "pond", "fountain", "well", "log", "mushroom", "stump", "heap",
         "pile", "stilt", "pillar", "arch", "bridge"}
SHAPE_RE = re.compile(r"^(block|cyl|roof)\s+(\d+(?:\.\d+)?)\s*[x×]\s*(\d+(?:\.\d+)?)(?:\s*[x×]\s*(\d+(?:\.\d+)?))?"
                      r"(?:\s*@\s*(-?\d+(?:\.\d+)?)\s*:\s*(-?\d+(?:\.\d+)?))?(?:\s*\^\s*(\d+(?:\.\d+)?))?"
                      r"(?:\s+(row|grid)\s+(\d+(?:\s*[x×]\s*\d+)?)\s+step\s+(\d+(?:\.\d+)?)(?:\s+turn\s+(-?\d+(?:\.\d+)?))?)?$")
REAL_WORLD = re.compile(r"\b(japan|japanese|tokyo|kyoto|china|chinese|london|england|paris|torii|ryokan|onsen|kimono|"
                        r"human|humans|people|person|man|woman|men|women|child|children)\b", re.I)


def main(path: str) -> int:
    spec = json.load(open(path, encoding="utf-8"))
    probs, notes = [], []
    regions = spec.get("regions") or []
    if not regions:
        probs.append("No 'regions' list at the top.")
    for r in regions:
        dists = r.get("districts") or []
        names = [d.get("name") for d in dists]
        if len(dists) > 10:
            probs.append(f"{len(dists)} districts: the importer keeps only 10.")
        if len(set(names)) != len(names):
            probs.append("Two districts share a name; districtLinks and gates need unique names.")
        adj = defaultdict(set)
        keys_of, scene_of, shots, total = {}, {}, Counter(), 0
        ow = Counter()
        if r.get("flavour") not in (None, "", "lantern", "bayou", "garden", "drowned"):
            probs.append(f"flavour '{r.get('flavour')}' is not lantern, bayou, garden or drowned.")
        for d in dists:
            dn = d["name"]
            keys = {}
            c = d.get("centre") or d.get("center")
            if not c:
                probs.append(f"{dn}: no centre scene.")
            tails = d.get("tails") or []
            if len(tails) > 12:
                probs.append(f"{dn}: {len(tails)} tails, the importer keeps 12.")
            if c and not 3 <= len(tails) <= 10:
                notes.append(f"{dn}: centre has {len(tails)} tails (rule of thumb 3 to 10).")
            scenes = ([("centre", c)] if c else []) + [(t, s) for t in tails for s in (t.get("scenes") or [])]
            for t in tails:
                if t.get("type") not in TAIL_TYPES:
                    probs.append(f"{dn}: tail '{t.get('name')}' type '{t.get('type')}' is not one of {sorted(TAIL_TYPES)}.")
                if len(t.get("scenes") or []) > 6:
                    probs.append(f"{dn}: tail '{t.get('name')}' has more than 6 scenes; the importer drops the rest.")
            for t, s in scenes:
                total += 1
                k = s.get("key")
                if not k:
                    probs.append(f"{dn}/{s.get('name')}: no key.")
                    continue
                if k in keys:
                    probs.append(f"{dn}: key '{k}' used twice.")
                keys[k] = s
                nm = s.get("name", "")
                where = f"{dn}/{nm}"
                if not nm or len(nm) > 60:
                    probs.append(f"{where}: name missing or over 60 characters.")
                for f in ("purpose", "pip", "artPrompt"):
                    if not s.get(f):
                        probs.append(f"{where}: no {f}.")
                shot = s.get("shot")
                shots[shot] += 1
                if shot not in SHOTS:
                    probs.append(f"{where}: shot '{shot}' is not close, mid or wide.")
                if s.get("kind") not in KINDS:
                    probs.append(f"{where}: kind '{s.get('kind')}' is not one of {sorted(KINDS)}.")
                if s.get("env", "ext") not in ENVS:
                    probs.append(f"{where}: env '{s.get('env')}' is not ext, extnosky or int.")
                art = s.get("artPrompt", "")
                if shot in SHOTS and not art.lower().startswith(shot + " shot:"):
                    probs.append(f"{where}: artPrompt must start with '{shot.capitalize()} shot:'.")
                if len(art) > 900:
                    probs.append(f"{where}: artPrompt over 900 characters (the importer cuts it).")
                for f in ("name", "purpose", "pip", "artPrompt"):
                    m = REAL_WORLD.search(s.get(f, ""))
                    if m:
                        probs.append(f"{where}: '{m.group(0)}' in {f} (no real-world names, no humans).")
                hero = False
                for tok in [x.strip() for x in re.split(r"[,;\n]", s.get("props", "")) if x.strip()]:
                    m = SHAPE_RE.match(tok.lower())
                    if m:
                        if m.group(5) is not None and abs(float(m.group(5))) <= 2 and -4 <= float(m.group(6)) <= 1:
                            hero = True
                        continue
                    mm = re.match(r"^([a-z ]+?)\s*(?:[x×*]\s*(\d+))?$", tok.lower())
                    if not mm or mm.group(1).strip().rstrip("s") not in PROPS and mm.group(1).strip() not in PROPS:
                        probs.append(f"{where}: prop '{tok}' is not a known prop or shape.")
                if shot == "close" and not hero:
                    probs.append(f"{where}: close shot needs a hero shape near the middle, e.g. 'block 3x1.4x1.1 @0:-1'.")
                scene_of[(dn, k)] = where
                if s.get("look") not in (None, "square", "grand", "overlook", "lane", "close", "room"):
                    probs.append(f"{where}: look '{s.get('look')}' is not square, grand, overlook, lane, close or room.")
                cam = s.get("camera")
                if cam is not None and not (isinstance(cam, dict) and cam.get("h") in ("low", "mid", "high", "overhead")
                                            and cam.get("d") in ("close", "mid", "wide")):
                    probs.append(f"{where}: camera must be {{h: low|mid|high|overhead, d: close|mid|wide, a: degrees}}.")
                if cam is None:
                    notes.append(f"{where}: no camera yet (run pick_cameras.js).")
                o = s.get("overworld")
                if o:
                    if o not in ("main", "second", "in", "out", "both"):
                        probs.append(f"{where}: overworld must be main, second, in, out or both.")
                    ow[o] += 1
                    adj[(dn, k)].add(("overworld", o))
            keys_of[dn] = keys
            # links inside the district: centre to each tail's first scene, then down the tail
            for t in tails:
                prev = "c" if c else None
                for s in (t.get("scenes") or [])[:6]:
                    if prev and s.get("key"):
                        adj[(dn, prev)].add((dn, s["key"]))
                        adj[(dn, s["key"])].add((dn, prev))
                    prev = s.get("key")
            for j in d.get("joins") or []:
                if not (isinstance(j, list) and len(j) == 2 and j[0] in keys and j[1] in keys):
                    probs.append(f"{dn}: join {j} names a key that does not exist.")
                    continue
                adj[(dn, j[0])].add((dn, j[1]))
                adj[(dn, j[1])].add((dn, j[0]))
        for a, b in r.get("districtLinks") or []:
            if a not in names or b not in names:
                probs.append(f"districtLink {a} - {b} names an unknown district.")
        for g in r.get("gates") or []:
            ends = []
            for e in g:
                dn, _, k = str(e).rpartition(":")
                if dn not in keys_of or k not in keys_of[dn]:
                    probs.append(f"gate end '{e}' does not exist (District name:key).")
                    ends = None
                    break
                ends.append((dn, k))
            if ends:
                adj[ends[0]].add(ends[1])
                adj[ends[1]].add(ends[0])
                pair = sorted([ends[0][0], ends[1][0]])
                if ends[0][0] != ends[1][0] and pair not in [sorted(x) for x in r.get("districtLinks") or []]:
                    notes.append(f"gate {g} has no matching districtLink.")
        # reachability from the first district's centre
        start = (names[0], "c") if names else None
        seen, todo = set(), [start] if start else []
        while todo:
            n = todo.pop()
            if n in seen:
                continue
            seen.add(n)
            todo.extend(adj[n] - seen)
        for n, w in scene_of.items():
            if n not in seen:
                probs.append(f"{w}: cannot be reached from {names[0]}'s centre.")
        if ow["main"] != 1:
            probs.append(f"{ow['main']} main overworld roads: give exactly one scene \"overworld\": \"main\" (Pip's first arrival).")
        if not (ow["second"] + ow["in"] + ow["out"] + ow["both"]):
            notes.append("Only one overworld road; the default is two (a main road and a second road).")
        dead = [w for n, w in scene_of.items() if len(adj[n]) == 1]
        print(f"Region {r.get('name')}: {len(dists)} districts, {total} scenes "
              f"(close {shots['close']}, mid {shots['mid']}, wide {shots['wide']}), "
              f"{len(r.get('districtLinks') or [])} district links, {len(r.get('gates') or [])} gates, "
              f"overworld roads main {ow['main']}, second {ow['second']}, other {ow['in'] + ow['out'] + ow['both']}, flavour {r.get('flavour') or 'none'}.")
        for d in dists:
            n = (1 if d.get("centre") else 0) + sum(len(t.get("scenes") or []) for t in d.get("tails") or [])
            print(f"  {d['name']}: {n} scenes, {len(d.get('tails') or [])} tails, {len(d.get('joins') or [])} joins")
        print(f"  Dead ends (one exit; fine for a shop or a hero spot): {len(dead)}")
        for w in dead:
            print("    -", w)
    for n in notes:
        print("Note:", n)
    for p in probs:
        print("PROBLEM:", p)
    print("OK" if not probs else f"{len(probs)} problem(s)")
    return 1 if probs else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
