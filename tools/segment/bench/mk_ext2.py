"""Old Willow ground-size variants (mid25 roads): z3 = ground x3, outer flush; z4 = x3 with a 4 cm step; z5 = x5 flush."""
import json, math, os
END = 120.0
for tag, mult, step in (("z3", 3, 0.0), ("z4", 3, 0.04), ("z5", 5, 0.0)):
    sp = json.load(open("specs/old_willow_raised.json"))["specs"][0]
    for b in sp["boxes"]:
        u = (math.sin(math.radians(b["yaw"])), math.cos(math.radians(b["yaw"])))
        if b["role"] == "outer": b["y"] = -step; b["h"] = 0.06
        elif b["role"] == "ground": b["w"] *= mult; b["d"] *= mult
        elif b["role"] in ("path", "kerb") and b["shape"] == "box" and b["d"] >= 20:
            c = b["x"] * u[0] + b["z"] * u[1]; start = 0.0 if b["role"] == "path" else c - b["d"] / 2
            newc = (start + END) / 2; b["x"] += u[0] * (newc - c); b["z"] += u[1] * (newc - c); b["d"] = END - start
        if b["role"] == "path": b["h"] = 0.25
        if b["role"] == "kerb": b["h"] = 0.05; b["y"] = 0.31
    os.makedirs("xw2/specs", exist_ok=True)
    json.dump({"specs": [sp]}, open(f"xw2/specs/old_willow_{tag}.json", "w"))
