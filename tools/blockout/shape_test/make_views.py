#!/usr/bin/env python3
"""Specs for the multi-angle and street-shot tests (2026-12-13).
usage: make_views.py out_dir
 - ms_a / ms_b / ms_c: the market square sample (6 exits) from three cameras (front, 55 deg right, 55 deg left and lower)
 - street: a plaza with exits at 45/135/225/315 and a street built from row shapes out of the 45 degree exit;
   the camera stands in the street at eye height (2 m) and looks back into the plaza (yaw 135 puts the camera north-east)."""
import json, math, subprocess, os, sys
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
here = os.path.dirname(os.path.abspath(__file__)); root = os.path.join(here, "..")
ms = json.load(open(os.path.join(root, "market_square.input.json")))
ins = []
ins.append(dict(ms, id="ms_a"))   # ONE layout (the layout is seeded from the id); the other views copy its boxes below, only the camera differs
u = (math.sin(math.radians(45)), -math.cos(math.radians(45))); pp = (u[1] * -1, u[0])   # along the street, across it
def at(t, s): return f"@{t*u[0]+s*pp[0]:.1f}:{t*u[1]+s*pp[1]:.1f}"
street = []
for side in (-1, 1):
    street.append(f"block 5x7x7 {at(31, side*5.6)} row 4 step 7 turn 45")
    street.append(f"roof 5.4x7.4x2.2 {at(38, side*6.2)} ^7 row 5 step 7 turn 45")
    street.append(f"cyl 0.2x3.6 {at(26, side*3.4)} row 4 step 9 turn 45")
street.append(f"cyl 0.55x1.4 {at(26, 0)}"); street.append(f"cyl 0.45x0.45 {at(26, 0)} ^1.4")   # Pip stand-in walking toward the camera
street.append(f"block 3x2.4x2 {at(45, 0)} ")
props = "fountain, stall x4, tree x2, barrel x4, crate x3, lamp x2, " + ", ".join(street)
ins.append({"id": "street", "name": "Plaza and side street", "kind": "plaza", "central": True, "props": props,
            "exits": [{"to": f"x{a}", "toName": f"Exit {a}", "angle": a} for a in (45, 135, 225, 315)]})
json.dump(ins, open(f"{out}/inputs.json", "w"), indent=1)
spec = json.loads(subprocess.check_output(["node", os.path.join(root, "layout.js"), f"{out}/inputs.json"]))
cams = {"ms_a": dict(pitch=38, dist=44, fov=32, yaw=0, ty=0.4), "ms_b": dict(pitch=30, dist=44, fov=36, yaw=55, ty=0.4),
        "ms_c": dict(pitch=22, dist=40, fov=40, yaw=-55, ty=0.4), "street": dict(pitch=0.5, dist=34, fov=62, yaw=135, ty=1.3)}
for k in "bc":
    sp = json.loads(json.dumps(spec["specs"][0])); sp["id"] = "ms_" + k; spec["specs"].insert(1 if k == "b" else 2, sp)
for sp in spec["specs"]:
    c = cams[sp["id"]]
    sp["camera"] = {"pitch": c["pitch"], "dist": c["dist"], "fov": c["fov"], "yaw": c["yaw"], "target": [0, c["ty"], 0 if sp["id"] != "ms_a" else -1], "near": 2.0 if sp["id"] == "street" else 1.0, "far": c["dist"] + (30 if sp["id"] == "street" else 70)}
json.dump(spec, open(f"{out}/specs.json", "w"))
print([(s["id"], len(s["boxes"])) for s in spec["specs"]])
