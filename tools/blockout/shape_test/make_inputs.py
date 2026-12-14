#!/usr/bin/env python3
"""Turn the board's TEST region (scenes sc_t_*) into layout inputs + a spec file (shape generation test, 2026-12-13).
usage: make_inputs.py board.json out_dir     (board.json = the board's saved doc, the 'json' field of db doc board/main)
Props come from each scene's `bo` box; AUG below replaces the ones that were empty or too thin to test the shape.
Camera: the board's bo.cam.custom (pitch, dist, fov, yaw, ty) is applied to the spec after layout (layout.js's own camera lacks it)."""
import json, math, subprocess, sys, os
board = json.load(open(sys.argv[1])); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
here = os.path.dirname(os.path.abspath(__file__)); layout = os.path.join(here, "..", "layout.js")

def ring(n, r, h, th, skip_front=True):
    s = []
    for i in range(n):
        p = 2 * math.pi * i / n
        x, z = r * math.cos(p), r * math.sin(p)
        if skip_front and z > 3: continue
        y = math.degrees(math.atan2(-math.cos(p), -math.sin(p)))
        L = 2 * r * math.tan(math.pi / n) + 0.4
        s.append(f"block {L:.1f}x{th}x{h} @{x:.1f}:{z:.1f} row 1 step 1 turn {y:.0f}")
    return ", ".join(s)

AUG = {  # props I wrote where the board's were empty or too thin (reported in the verdicts)
 "sc_t_b3": "block 22x0.5x0.8 @0:-9.5, block 22x0.5x0.8 @0:9.5, block 0.8x0.5x19 @-11:0, block 0.8x0.5x19 @11:0, cyl 0.5x2.4 @0:0 grid 6x5 step 3.2, cyl 2.8x2.2 @0:0 ^1.9 grid 6x5 step 3.2, block 0.6x0.15x3.6 @1.9:1.4 ^0",
 "sc_t_b4": "block 24x1x4 @0:-10.5, block 1x18x4 @-11.5:0, block 1x18x4 @11.5:0, block 2.2x2.2x1.8 @0:0 grid 4x3 step 5.5, block 2.2x2.2x1.8 @0:0 ^1.8 row 2 step 5.5, cyl 0.5x7 @0:2.75 grid 6x2 step 4",
 "sc_t_c1": "cyl 7x2 @-8:-4 ^4, cyl 4x2 @-8:-4 ^2.2, cyl 0.4x2.2 @-8:-4 ^6, cyl 2.6x2 @-8:-4 ^7.2, cyl 6x2 @6:-2 ^7, cyl 3.4x2 @6:-2 ^5.2, block 3x3x2.2 @6:-2 ^9, roof 3.6x3.4x1.2 @6:-2 ^11.2, cyl 5x1.6 @0:5 ^1.5, cyl 2.8x1.6 @0:5 ^0, cyl 0.4x2 @0:5 ^3.1, cyl 2.4x1.8 @0:5 ^4.6, block 7x0.6x0.12 @-1:-3 ^6.6, block 6x0.6x0.12 @3:1.5 ^4.4, block 0.6x6x0.12 @-4:0.6 ^3.6",
 "sc_t_c3": ring(10, 10, 16, 0.8) + ", cyl 18x0.3 @0:0 ^0, cyl 16x0.3 @0:0 ^5, cyl 16x0.3 @0:0 ^10, block 1.6x1.4x1.6 @-8:-2 ^0.3, block 1.6x1.4x1.6 @8:-3 ^5.3, block 1.6x1.4x1.6 @-7:3 ^10.3, cyl 0.2x4 @0:0 ^12 row 1 step 1, lamp x6",
 "sc_t_c5": "block 14x14x0.5, block 10x2x0.5 @-2:-4 ^0.5 row 5 step 1 turn 0, block 3x6x0.4 @-5:0 ^1.5, block 3x6x0.4 @5:0 ^3, block 6x3x0.4 @0:5 ^4.5, block 3x6x0.4 @-5:0 ^6, block 1x0.8x1.6 @-5:2 ^1.9, block 1x0.8x1.6 @5:-2 ^3.4, block 1x0.8x1.6 @0:5 ^4.9, block 1x1.2x1.8 @-6.5:-3 ^1.9, lamp x2",
 "sc_t_c6": "block 26x24x0.3 ^0.6, block 0.9x18x6 @0:0 grid 4x1 step 5.5, block 0.5x0.4x0.1 @0:0 ^0.95 grid 5x4 step 4.5",
 "sc_t_c2": "cyl 24x2.5 @0:0, cyl 17x2.5 @0:-1 ^2.5, cyl 10x2.5 @0:-2 ^5, cyl 3x7 @-9:-8 ^2, block 1.5x6x8 @9:-9 ^1, block 0.8x0.8x4 @-3:4 row 4 step 2.5 turn 90, block 0.8x0.8x4 @3:4 row 4 step 2.5 turn 90, block 0.8x6.8x0.8 @0:4 ^4 row 4 step 2.5 turn 90, bush x4, rock x3",
}
NORING = {"sc_t_c4", "sc_t_c5", "sc_t_c6"}   # a yard/plaza ring of buildings would close the interior; use the open 'clearing' kind
inputs = []; meta = []
for it in board["items"]:
    if not it["id"].startswith("sc_t_"): continue
    bo = it["bo"]; props = AUG.get(it["id"], bo["props"])
    kind = "clearing" if it["id"] in NORING else bo["kind"]
    inputs.append({"id": it["id"], "name": it["name"], "kind": kind, "central": it.get("central", False), "props": props, "exits": []})
    meta.append({"id": it["id"], "name": it["name"], "purpose": it["purpose"], "cam": bo["cam"]["custom"], "augmented": it["id"] in AUG})
json.dump(inputs, open(f"{out}/inputs.json", "w"), indent=1)
spec = json.loads(subprocess.check_output(["node", layout, f"{out}/inputs.json"]))
for sp, m in zip(spec["specs"], meta):
    c = m["cam"]; sp["camera"] = {"pitch": c["pitch"], "dist": c["dist"], "fov": c["fov"], "yaw": c["yaw"], "target": [0, c["ty"], 0], "near": 1.0, "far": c["dist"] + 40}
json.dump(spec, open(f"{out}/specs.json", "w"))
json.dump(meta, open(f"{out}/meta.json", "w"), indent=1)
print(len(spec["specs"]), "specs;", sum(len(s["boxes"]) for s in spec["specs"]), "boxes")
