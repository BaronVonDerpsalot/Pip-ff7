"""Extended blockouts for the other Wickwater scenes (job 5 of the segmentation hand-over, 2026-12-17).
Same recipe as mk_ext3.py: roads and kerbs run to 120 m, ground bigger, outer plane 1 cm lower, roads 25 cm, kerbs 5 cm.
Scenes are picked by name from wick_specs.json. Ground multiplier x3 where the camera looks over a rim, x8 elsewhere
(Old Willow lost its high camera at x8). Also writes <slug>_kinds.json: the object kinds and counts, for the prompts.
usage: python3 mk_ext4.py <wick_specs.json> <out_dir> [mult_override]    writes <out_dir>/<slug>_r25.json"""
import collections, json, math, os, sys
END = 120.0
SCENES = {  # slug: (scene name on the board, ground multiplier)
    "organ_courtyard": ("Organ Courtyard", 3), "hall_square": ("Hall Square", 3), "lantern_avenue": ("Lantern Avenue", 8),
    "stair_alley": ("Stair Alley", 8), "reed_row_crossing": ("Reed Row Crossing", 8), "dumpling_stand": ("Dumpling Stand", 8),
    "treaty_stone": ("Treaty Stone", 8)}
spec_f, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
D = json.load(open(spec_f)); byname = {v["name"]: v for v in D.values()}
for slug, (name, mult) in SCENES.items():
    if len(sys.argv) > 3: mult = float(sys.argv[3])
    sp = json.loads(json.dumps(byname[name]["spec"]))
    for b in sp["boxes"]:
        u = (math.sin(math.radians(b["yaw"])), math.cos(math.radians(b["yaw"])))
        if b["role"] == "outer": b["y"] = -0.01; b["h"] = 0.06
        elif b["role"] == "ground": b["w"] *= mult; b["d"] *= mult
        elif b["role"] in ("path", "kerb") and b["shape"] == "box" and b["d"] >= 20:
            c = b["x"] * u[0] + b["z"] * u[1]; start = 0.0 if b["role"] == "path" else c - b["d"] / 2
            newc = (start + END) / 2; b["x"] += u[0] * (newc - c); b["z"] += u[1] * (newc - c); b["d"] = END - start
        if b["role"] == "path": b["h"] = 0.25
        if b["role"] == "kerb": b["h"] = 0.05; b["y"] = 0.31
    sp["id"] = f"{slug}_r25"
    json.dump({"specs": [sp]}, open(f"{out}/{slug}_r25.json", "w"))
    kinds = collections.Counter(b["role"] for b in sp["boxes"])
    json.dump({"scene": name, "cam": byname[name]["cam"], "mult": mult, "roles": kinds}, open(f"{out}/{slug}_kinds.json", "w"))
    print(slug, len(sp["boxes"]), dict(kinds))
