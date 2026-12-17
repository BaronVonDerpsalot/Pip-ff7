"""Blockout variants whose roads and ground run far past the frame (no visible ends or edges).
xraised = roads 50 cm / kerbs 10 cm as before; xmid25 = roads 25 cm / kerbs 5 cm."""
import json, math, os
END = 120.0
os.makedirs("xw/specs", exist_ok=True)
for sc in ["market_square", "old_willow", "toads_gate"]:
    for tag, ph, kh in (("xraised", None, None), ("xmid25", 0.25, 0.05)):
        sp = json.load(open(f"specs/{sc}_raised.json"))["specs"][0]
        for b in sp["boxes"]:
            u = (math.sin(math.radians(b["yaw"])), math.cos(math.radians(b["yaw"])))
            if b["role"] == "outer":
                b["y"] = 0.0; b["h"] = 0.06            # same top as the ground, no step at its edge
            elif b["role"] == "ground":
                b["w"] *= 8; b["d"] *= 8
            elif b["role"] in ("path", "kerb") and b["shape"] == "box" and b["d"] >= 20:
                c = b["x"] * u[0] + b["z"] * u[1]
                start = 0.0 if b["role"] == "path" else c - b["d"] / 2
                newc = (start + END) / 2
                b["x"] += u[0] * (newc - c); b["z"] += u[1] * (newc - c); b["d"] = END - start
            if ph is not None and b["role"] == "path": b["h"] = ph
            if ph is not None and b["role"] == "kerb": b["h"] = kh; b["y"] = round(0.06 + ph, 3)
        json.dump({"specs": [sp]}, open(f"xw/specs/{sc}_{tag}.json", "w"))
print(sorted(os.listdir("xw/specs")))
