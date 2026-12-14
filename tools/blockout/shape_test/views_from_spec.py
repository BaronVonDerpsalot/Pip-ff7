#!/usr/bin/env python3
"""Three camera views of ONE locked spec (the board's bo.lock). usage: views_from_spec.py locked_spec.json out_dir
Writes out_dir/specs.json (ms_a front, ms_b 55 deg right, ms_c 55 deg left and low), boxes identical in all."""
import json, sys, os, copy
sp = json.load(open(sys.argv[1])); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
cams = {"ms_a": dict(pitch=38, dist=44, fov=32, yaw=0, ty=0.4, tz=-1), "ms_b": dict(pitch=30, dist=44, fov=36, yaw=55, ty=0.4, tz=0), "ms_c": dict(pitch=22, dist=40, fov=40, yaw=-55, ty=0.4, tz=0)}
specs = []
for k, c in cams.items():
    s = copy.deepcopy(sp); s["id"] = k
    s["camera"] = {"pitch": c["pitch"], "dist": c["dist"], "fov": c["fov"], "yaw": c["yaw"], "target": [0, c["ty"], c["tz"]], "near": 1.0, "far": c["dist"] + 70}
    specs.append(s)
json.dump({"specs": specs}, open(out + "/specs.json", "w")); json.dump(cams, open(out + "/cams.json", "w"))
print(len(specs), "views,", len(sp["boxes"]), "boxes each")
