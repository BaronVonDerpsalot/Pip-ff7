#!/usr/bin/env python3
"""Pan test + battle shot of ONE locked spec. usage: views_pan.py locked_spec.json out_dir
pan_0..3: camera 4 m from the plaza centre, beside the fountain (1.7 m up; at the exact centre it sits inside the fountain), yaws 0/90/180/270, 110 deg horizontal each (about 20% overlap). battle: low camera at the plaza edge, aimed at a fight spot."""
import json, sys, os, copy, math
sp = json.load(open(sys.argv[1])); out = sys.argv[2]; os.makedirs(out, exist_ok=True)
specs = []
PX, PZ = -3.0, -3.0
def add(k, cam):
    s = copy.deepcopy(sp); s["id"] = k; s["camera"] = cam; specs.append(s)
vf = round(math.degrees(2 * math.atan(math.tan(math.radians(55)) / (1344 / 768))), 1)
for i, yaw in enumerate((0, 90, 180, 270)):
    d = (math.sin(math.radians(yaw)), math.cos(math.radians(yaw)))
    add(f"pan_{i}", {"pitch": 0, "dist": 1, "fov": vf, "yaw": yaw, "target": [PX - d[0], 1.7, PZ - d[1]], "near": 0.3, "far": 70})
# battle: camera low, 12 m from the fight spot, looking at it; empty ground in front
cam = (-10.0, 1.3, -3.0); tg = (3.0, 1.0, 1.0)
dx, dy, dz = cam[0] - tg[0], cam[1] - tg[1], cam[2] - tg[2]; dist = math.sqrt(dx*dx + dy*dy + dz*dz)
add("battle", {"pitch": round(math.degrees(math.asin(dy / dist)), 2), "dist": round(dist, 2), "fov": 50, "yaw": round(math.degrees(math.atan2(dx, dz)), 2), "target": list(tg), "near": 0.3, "far": 70})
near = [(b["role"], round(math.hypot(b["x"] - cam[0], b["z"] - cam[2]), 1)) for b in sp["boxes"] if math.hypot(b["x"] - cam[0], b["z"] - cam[2]) < 4 and b["role"] not in ("ground", "outer", "paving", "path")]
print("vertical fov", vf, "| boxes within 4 m of battle camera:", near)
json.dump({"specs": specs}, open(out + "/specs.json", "w"))
