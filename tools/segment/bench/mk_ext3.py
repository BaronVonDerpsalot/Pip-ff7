"""Extended blockouts (roads and kerbs to 120 m, bigger ground, outer plane 1 cm lower, no rim) with roads 25 cm / kerbs 5 cm
for Market Square and Toads' Gate (ground x8) and, for comparison, any scene id. The Old Willow comes from mk_willow.py (its tree is new).
usage: python3 mk_ext3.py <wick_specs.json> <out_dir>     writes <out_dir>/<scene>_r25.json"""
import json, math, os, sys
END = 120.0
spec_f, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
D = json.load(open(spec_f))
for slug, sid, mult in (("market_square", "sd56f9v", 8), ("toads_gate", "s15wp4k", 8)):
    sp = json.loads(json.dumps(D[sid]["spec"]))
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
    json.dump({"specs": [sp]}, open(f"{out}/{slug}_r25.json", "w")); print(slug, len(sp["boxes"]))
