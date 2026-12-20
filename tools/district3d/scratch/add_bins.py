#!/usr/bin/env python3
"""One-off (THE bins): adds rubbish bin placements ("t": "bin") to the hand files. Picks spots on a ring inside each
square's rim, away from street mouths, doors and other placements. Re-running skips squares that already have bins."""
import json, math, zlib
from pathlib import Path
ROOT = Path(__file__).resolve().parents[3]
out = json.load(open(ROOT / "data/districts/wickwater.json"))
sq = {s["id"]: s for s in out["squares"]}

def centre(ref):
    return tuple(sq[ref]["c"]) if isinstance(ref, str) else tuple(ref)

def street_angles(sid):
    a = []
    for st in out["streets"]:
        for me, other in ((st["a"], st["b"]), (st["b"], st["a"])):
            if me == sid:
                c = sq[sid]["c"]; o = centre(other)
                a.append(math.degrees(math.atan2(o[1] - c[1], o[0] - c[0])))
    return a

def spots(sid, n, existing):
    s = sq[sid]; r = s["r"]; ring = r - 3.0
    avoid = street_angles(sid)
    got = []
    # evenly spread start angles, nudged until clear
    for i in range(n):
        base = 360.0 / n * i + 17.0 * (zlib.crc32(sid.encode()) % 7)
        for nudge in range(0, 360, 6):
            ang = base + nudge
            if any(abs((ang - st + 180) % 360 - 180) < 24 for st in avoid):
                continue
            x = ring * math.cos(math.radians(ang)); z = ring * math.sin(math.radians(ang))
            if any(math.hypot(x - ex, z - ez) < 4.5 for ex, ez in existing + got):
                continue
            got.append((round(x, 1), round(z, 1)))
            break
    return got

def bins(sid, n, existing):
    return [{"t": "bin", "at": list(p), "yaw": round(math.degrees(math.atan2(-p[1], -p[0])) + 90) % 360 - 180}
            for p in spots(sid, n, existing)]

def fmt(it):
    return "{" + ", ".join(f'"{k}": {json.dumps(v)}' for k, v in it.items()) + "}"

# Lantern Market: text-insert into the hand file after each square's `"place": [`
p = ROOT / "tools/district3d/lantern_market_hand.json"
text = p.read_text()
d = json.loads(text)
if '"t": "bin"' not in text:
    lines = text.split("\n")
    res = []
    cur = None
    for ln in lines:
        res.append(ln)
        if '{"id": "' in ln and '"name"' in ln:
            cur = ln.split('{"id": "')[1].split('"')[0]
        if ln.strip() == '"place": [' and cur:
            s = next(x for x in d["squares"] if x["id"] == cur)
            ex = [tuple(it["at"]) for it in s["place"] if "at" in it]
            for b in bins(cur, 4, ex):
                res.append("\t\t\t\t" + fmt(b) + ",")
    p.write_text("\n".join(res))

# Wickwater's other district centres: extra placements keyed "<District>:c"
p = ROOT / "tools/district3d/wickwater_hand.json"
w = json.loads(p.read_text())
for key, sid in (("Organ Courtyard:c", "OC.c"), ("Reed Row:c", "RR.c"), ("Bandstand Green:c", "BG.c"),
                 ("Committee Hall:c", "CH.c"), ("Steam Baths:c", "SB.c")):
    ex_ = w["extra"].setdefault(key, {})
    pl = ex_.setdefault("place", [])
    if any(i["t"] == "bin" for i in pl):
        continue
    pl += bins(sid, 3, [tuple(i["at"]) for i in pl if "at" in i])
p.write_text(json.dumps(w, indent="\t", ensure_ascii=False) + "\n")
