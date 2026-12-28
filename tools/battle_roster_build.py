#!/usr/bin/env python3
"""Builds the generated battle roster files from the scaling formula, and checks everything.

Usage: python3 tools/battle_roster_build.py          (write files, print the report)
       python3 tools/battle_roster_build.py --check  (write nothing, exit 1 if the files on disk are out of date or wrong)

Reads data/battle/scaling.json, archetypes.json and encounters.json. Writes data/battle/par.json, foes/<archetype>_p<par>.json,
groups/<encounter id>.json and zones.json. Never touches the battle lab's five hand-made foes and their groups (the files
without 'generated'). Docs: docs/plans/battle-roster.md. The formula is tools/battle_scale.py.
"""
import json, os, sys, glob
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import battle_scale as B

ROOT = B.ROOT
S = B.rd("scaling.json")
ARCH = B.rd("archetypes.json")["archetypes"]
ENC = B.rd("encounters.json")["encounters"]
ITEMS = {i["id"] for i in S["items"]}
WP = S["waypoints"]
problems = []
out_files = {}   # relative path -> object


def bad(m):
    problems.append(m)


def freed_exp_scale(a):
    return a.get("freed", {}).get("exp_scale", 1.0) if a.get("hypnotised") else 1.0


# ---- par levels: the level the story-only path reaches on arriving at each waypoint (fixed point)
def story_path(par):
    level, total, arrival, rows = 1, 0, {}, []
    for wp in WP:
        arrival[wp] = level
        for e in ENC:
            if e["waypoint"] != wp or e.get("optional") or e["kind"] not in ("tutorial", "monster_tail", "set_piece"):
                continue
            gain = 0
            for fid in e["foes"]:
                st = B.foe_stats(S, ARCH[fid], par[wp], e.get("hp_scale", 1.0), e.get("dmg_scale", 1.0))
                gain += st["exp"] * freed_exp_scale(ARCH[fid]) * B.exp_share(S, level, par[wp])
            total += gain
            level = B.level_at(S, total)
            rows.append((wp, e["id"], int(gain), int(total), level))
    return arrival, rows


par = {w: 1 for w in WP}
for _ in range(60):
    arrival, rows = story_path(par)
    if arrival == par:
        break
    par = dict(arrival)
else:
    bad("par levels did not settle; change the level curve or the EXP constants")
arrival, rows = story_path(par)


def biome_par(b):
    ws = S["biome_par"][b]
    return int(round(sum(par[w] for w in ws) / float(len(ws))))


def par_of(e):
    if e["waypoint"]:
        return par[e["waypoint"]]
    p = biome_par(e["biome"])
    return p + (S["lair_par_bonus"] if e.get("par_bonus") else 0)


BAND = [(13, "Ancient "), (10, "Gnarled "), (6, "Thick "), (0, "")]


def foe_id(fid, p, hs):
    return f"{fid}_p{p}" + (f"x{int(round(hs * 10))}" if abs(hs - 1.0) > 1e-9 else "")


def make_foe(fid, p, hs, ds):
    a = ARCH[fid]
    st = B.foe_stats(S, a, p, hs, ds)
    prefix = ""
    if not a.get("hypnotised") and "boss" not in a["tags"]:
        prefix = next(s for lim, s in BAND if p >= lim)
    name = prefix + (a["name"][0].lower() + a["name"][1:] if prefix else a["name"])
    f = {"name": name, "tags": a["tags"]}
    if a.get("hypnotised"):
        f["hypnotised"] = True
    f.update({"look": a["look"], "size": a["size"], "hp": st["hp"], "atb": st["atb"], "atb_angry": st["atb_angry"], "angry_at": a["angry_at"],
              "sleep_resist": a["sleep_resist"], "moves": st["moves"], "rewards": {"exp": st["exp"], "pebbles": st["pebbles"], "drops": a["drops"]}})
    if a.get("freed"):
        f["rewards"]["freed"] = a["freed"]
    if a.get("beaten"):
        f["rewards"]["beaten"] = a["beaten"]
    f["intro"] = a["intro"]
    if a.get("freed_line"):
        f["freed_line"] = a["freed_line"]
    f["blurb"] = a["blurb"]
    f["generated"] = {"archetype": fid, "par": p, "hp_scale": hs, "dmg_scale": ds, "note": "Written by tools/battle_roster_build.py. Change scaling.json or archetypes.json, not this file."}
    return f


made = {}
group_rows = []
for e in ENC:
    p = par_of(e)
    hs, ds = e.get("hp_scale", 1.0), e.get("dmg_scale", 1.0)
    ids = []
    for fid in e["foes"]:
        if fid not in ARCH:
            bad(f"encounters: {e['id']} uses unknown archetype {fid}")
            continue
        i = foe_id(fid, p, hs)
        ids.append(i)
        if i not in made:
            made[i] = make_foe(fid, p, hs, ds)
            out_files[f"foes/{i}.json"] = made[i]
    if not 1 <= len(e["foes"]) <= 3:
        bad(f"encounters: {e['id']} needs 1 to 3 foes")
    g = {"name": e["name"], "foes": ids, "can_run": e["can_run"]}
    if e.get("intro"):
        g["intro"] = e["intro"]
    if e.get("backdrop"):
        g["backdrop"] = e["backdrop"]
    g["par"] = p
    for k in ("kind", "waypoint", "biome", "optional", "proposed", "scenes", "tail", "item", "sets", "next_group", "set_piece", "phase", "wave", "where", "note", "backdrop_painted", "hp_scale", "dmg_scale", "step", "weight"):
        if k in e and e[k] not in (None, []):
            g[k] = e[k]
    if e.get("next_group") and e["next_group"] not in {x["id"] for x in ENC}:
        bad(f"encounters: {e['id']} next_group {e['next_group']} missing")
    if e["kind"] == "set_piece" and e["can_run"]:
        bad(f"encounters: {e['id']} is a set piece and allows Run")
    out_files[f"groups/{e['id']}.json"] = g
    turns = sum(ARCH[f]["hp_k"] * (0.5 if ARCH[f].get("hypnotised") else 1.0) for f in e["foes"] if f in ARCH) * hs
    group_rows.append((e, p, turns))

for fid, a in ARCH.items():
    for d, _ in a["drops"]:
        if d.replace("_", "").isalpha() and d.islower() and d not in ITEMS:   # item ids are lower_snake; other drops are named curios
            bad(f"archetypes: {fid} drops {d}, which is not in items.json")
    for it in a.get("freed", {}).get("items", []):
        if it not in ITEMS:
            bad(f"archetypes: {fid} frees into {it}, which is not in items.json")
    names = {m["name"] for m in a["moves"]}
    for m in a["moves"]:
        if m["kind"] not in ("lunge", "cast", "spit", "swell"):
            bad(f"archetypes: {fid} move {m['name']} kind {m['kind']}")
        if m.get("effect") and m["effect"] not in ("sleepy", "hypno", "stinky", "fp", "murky"):
            bad(f"archetypes: {fid} move {m['name']} effect {m['effect']}")
        if m["kind"] == "swell" and m.get("next") not in names:
            bad(f"archetypes: {fid} swell next {m.get('next')}")

# items.json from scaling.json's treat list, in the keys the battle core's loader reads (battle_scale.item_numbers)
items_out = []
for it in S["items"]:
    wp = it["from"]
    o = {"id": it["id"], "name": it["name"], "count": it.get("lab_count", it["count"])}
    o.update(B.item_numbers(S, it, par[wp]))
    o["help"] = it["help"]
    o["from"] = wp
    if not it.get("find_only") and it.get("price_fights"):
        o["price"] = max(1, int(round(it["price_fights"] * B.normal_fight_pebbles(S, par[wp]))))
    else:
        o["find_only"] = True
    items_out.append(o)
out_files["items.json"] = {"_note": "Written by tools/battle_roster_build.py from the treat list in scaling.json. Names are placeholders. Effect keys are the battle core's loader keys (heal, fp, relight, revive, everything, cure, buff, throw); 'count' is how many the battle lab starts with. 'from' and 'price' are for the roster and shop; the loader ignores them. Don't edit by hand.", "items": items_out}

# zones.json (overworld) from the encounters
zones = {"_note": "Overworld random encounters by biome (THE-151, THE-145), generated from encounters.json. Biome ids and danger are in scaling.json. Each entry is a group id and a weight.",
         "biomes": {}, "lairs": {}}
for b, meta in S["biomes"].items():
    if b == "note":
        continue
    zones["biomes"][b] = {"stretch": meta["stretch"], "danger": meta["danger"], "par": biome_par(b),
                          "encounters": [{"group": e["id"], "weight": e["weight"]} for e in ENC if e.get("biome") == b and e["kind"] == "overworld"]}
for e in ENC:
    if e["kind"] == "lair":
        zones["lairs"][e["id"][-1].upper()] = e["id"]
out_files["zones.json"] = zones
out_files["par.json"] = {"_note": "Derived by tools/battle_roster_build.py: the level a player who only follows the story has on arriving at each waypoint (the par level its fights are scaled to). Don't edit.",
                         "waypoints": par, "biomes": {b: biome_par(b) for b in S["biome_par"] if b != "note"}, "exp_to_reach": B.level_thresholds(S)}

# ---- write or check
def dumps(o):
    return json.dumps(o, indent=1, ensure_ascii=False) + "\n"


stale = []
for rel, obj in sorted(out_files.items()):
    path = os.path.join(ROOT, rel)
    if "--check" in sys.argv:
        if not os.path.exists(path) or open(path, encoding="utf-8").read() != dumps(obj):
            stale.append(rel)
    else:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, "w", encoding="utf-8").write(dumps(obj))
# remove generated files nothing refers to any more
if "--check" not in sys.argv:
    for path in glob.glob(os.path.join(ROOT, "foes", "*.json")):
        rel = "foes/" + os.path.basename(path)
        if rel not in out_files and "generated" in json.load(open(path, encoding="utf-8")):
            os.remove(path)
else:
    for path in glob.glob(os.path.join(ROOT, "foes", "*.json")):
        rel = "foes/" + os.path.basename(path)
        if rel not in out_files and "generated" in json.load(open(path, encoding="utf-8")):
            stale.append(rel + " (no longer used)")

# ---- the report
lo, hi = S["targets"]["normal_pip_turns"]
smin, smax = S["targets"]["set_piece_minutes"]
tmin, tmax = smin * 60 / S["turn_seconds_real"], smax * 60 / S["turn_seconds_real"]
print("PAR LEVELS (the level the story-only path has on arriving):")
print("  " + ", ".join(f"{w} {par[w]}" for w in WP))
print("  biomes: " + ", ".join(f"{b} {biome_par(b)}" for b in S["biome_par"] if b != "note"))
print("\nSTORY-ONLY EXP PATH (non-optional fights in story order, villagers freed, EXP fades when ahead):")
for wp, gid, gain, total, lvl in rows:
    print(f"  {wp:16} {gid:22} +{gain:4} -> {total:5} EXP, level {lvl}")
print(f"  ends at level {rows[-1][4]} of {S['levels']['cap']}")
print("\nFIGHT LENGTH (Pip-turns to clear at par = sum of hp_k x hp_scale; normal target %.1f to %.1f, set pieces %.0f to %.0f Pip-turns in the simulator):" % (lo, hi, tmin, tmax))
sp_total = {}
for e, p, turns in group_rows:
    if e["kind"] in ("overworld", "lair", "tutorial", "monster_tail", "optional_wisp"):
        flag = "" if lo <= turns <= hi else ("  <- short" if turns < lo else "  <- long")
        if e["kind"] == "lair" or all(ARCH[f].get("hypnotised") for f in e["foes"]):
            flag = ""   # lairs run long on purpose; a fight of only hypnotised villagers ends when they are freed
        if e["kind"] != "overworld" or flag:
            print(f"  {e['id']:24} par {p:2}  {turns:4.1f} turns{flag}")
        if flag:
            bad(f"{e['id']}: {turns:.1f} Pip-turns is outside {lo} to {hi}")
    elif e["kind"] == "road":   # tuned by playing them (scratch/battle/balance.tscn), since Firefly fights here and the par sums leave her out
        print(f"  {e['id']:24} par {p:2}  {turns:4.1f} turns   (road: step {e['step']} of the ladder, measured)")
    else:
        sp_total[e["set_piece"]] = sp_total.get(e["set_piece"], 0) + turns
for sp, t in sp_total.items():
    print(f"  set piece {sp:12} {t:5.1f} nominal turns = {t * S['turn_seconds_real'] / 60:.1f} minutes (the simulator's length is the one that counts)")
print(f"\nwrote {len(out_files)} files" if "--check" not in sys.argv else f"\nchecked {len(out_files)} files")
if stale:
    print("OUT OF DATE (run tools/battle_roster_build.py):", *stale, sep="\n  ")
    problems.append("generated files are out of date")
if problems:
    print("\nPROBLEMS")
    for p in problems:
        print(" -", p)
    sys.exit(1)
