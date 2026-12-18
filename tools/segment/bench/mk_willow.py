"""Old Willow blockout with a big lumpy weeping willow instead of the stacked-cylinder oak.
usage: python3 mk_willow.py <wick_specs.json> <out_dir>
wick_specs.json comes from tools/blockout/paint_test/specgen.js (board JSON, region "Wickwater").
Writes <out_dir>/old_willow_<tag>.json for tag in r50 (roads 50 cm, kerbs 10 cm, as the board makes them) and
r25 (roads 25 cm, kerbs 5 cm). Both: roads and kerbs run to 120 m, ground 3 times bigger, outer plane flush (no rim).
The tree (about 8 m tall, 11 m across): a root flare, a leaning trunk that forks into two limbs (jag cylinders,
stacked with offsets so it zigzags), five uneven canopy lumps, and a ring of long hanging fronds."""
import json, math, os, random, sys

END = 120.0
spec_f, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
base = json.load(open(spec_f))["sr1epnq"]["spec"]


def willow(cx: float, cz: float, rng: random.Random) -> list:
    bx = []

    def add(role, x, y, z, w, d, h, jag=0.0, shape="cyl"):
        b = dict(x=round(cx + x, 2), y=round(y, 2), z=round(cz + z, 2), yaw=0, shape=shape, role=role, w=round(w, 2), d=round(d, 2), h=round(h, 2))
        if jag: b["jag"] = jag
        bx.append(b)

    # root flare and a leaning, knobbly trunk that forks
    add("trunk", 0, 0, 0, 2.6, 2.3, 0.7, jag=0.25)
    add("trunk", 0.15, 0.6, 0.1, 1.9, 1.7, 1.2, jag=0.3)
    add("trunk", 0.5, 1.7, 0.2, 1.5, 1.4, 1.2, jag=0.3)
    add("trunk", -0.2, 2.8, 0.4, 1.3, 1.2, 1.0, jag=0.3)
    # two forking limbs
    add("trunk", -1.0, 3.6, 0.2, 0.9, 0.8, 1.6, jag=0.3)
    add("trunk", 1.2, 3.5, 0.8, 0.8, 0.8, 1.8, jag=0.3)
    # uneven canopy: big lumps off to different sides, different heights
    for (x, y, z, w, d, h) in ((-0.6, 4.6, 0.0, 6.0, 5.4, 2.4), (2.4, 4.2, 1.2, 4.6, 4.2, 2.0), (-3.0, 4.0, 1.4, 4.0, 3.6, 2.0),
                               (0.6, 5.8, -1.0, 3.8, 3.4, 1.8), (-2.2, 5.3, -1.6, 3.0, 3.0, 1.6), (3.2, 5.2, -0.8, 2.8, 2.6, 1.5)):
        add("canopy", x, y, z, w, d, h, jag=0.4)
    # hanging fronds: a ring of long narrow curtains from the canopy edge to near the ground
    n = 16
    for i in range(n):
        a = 2 * math.pi * i / n + rng.uniform(-0.15, 0.15)
        if 55 < math.degrees(a) % 360 < 125: continue   # leave a gap on the camera side so the trunk shows
        r = rng.uniform(3.4, 4.9)
        h = rng.uniform(3.2, 4.6)
        add("canopy", math.cos(a) * r - 0.4, 4.4 - h, math.sin(a) * r * 0.85 + 0.3, rng.uniform(0.9, 1.5), rng.uniform(0.7, 1.1), h, jag=0.35)
    return bx


for tag, ph, kh in (("r50", None, None), ("r25", 0.25, 0.05)):
    sp = json.loads(json.dumps(base))
    keep = []
    tree_xz = None
    for b in sp["boxes"]:
        u = (math.sin(math.radians(b["yaw"])), math.cos(math.radians(b["yaw"])))
        if b["role"] in ("trunk", "canopy"):
            tree_xz = (b["x"], b["z"]); continue
        if b["role"] == "outer":
            b["y"] = -0.01; b["h"] = 0.06   # 1 cm lower: no coplanar top, no z-fighting
        elif b["role"] == "ground":
            b["w"] *= 3; b["d"] *= 3
        elif b["role"] in ("path", "kerb") and b["shape"] == "box" and b["d"] >= 20:
            c = b["x"] * u[0] + b["z"] * u[1]
            start = 0.0 if b["role"] == "path" else c - b["d"] / 2
            newc = (start + END) / 2
            b["x"] += u[0] * (newc - c); b["z"] += u[1] * (newc - c); b["d"] = END - start
        if ph is not None and b["role"] == "path": b["h"] = ph
        if ph is not None and b["role"] == "kerb": b["h"] = kh; b["y"] = round(0.06 + ph, 3)
        keep.append(b)
    keep += willow(tree_xz[0], tree_xz[1], random.Random(7))
    sp["boxes"] = keep
    sp["id"] = f"willow_{tag}"
    json.dump({"specs": [sp]}, open(f"{out}/old_willow_{tag}.json", "w"))
    print(tag, len(keep), "boxes, tree at", tree_xz)
