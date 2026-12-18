"""Pip spots for the stress scene: feet in game pixels (1920x1080) for every case's 'behind' and 'front' spot, plus Pip's view depth there.
usage: stress_spots.py spec.json cases.json out_spots.json"""
import sys, json, math, numpy as np
spec = json.load(open(sys.argv[1]))["specs"][0]; cases = json.load(open(sys.argv[2])); c = spec["camera"]
p = math.radians(c["pitch"]); yw = math.radians(c.get("yaw", 0)); t = np.array(c["target"], float); d = c["dist"]
off = np.array([math.cos(p) * math.sin(yw), math.sin(p), math.cos(p) * math.cos(yw)]) * d
pos = t + off; fwd = -off / d; right = np.cross(fwd, [0, 1, 0]); right /= np.linalg.norm(right); up = np.cross(right, fwd)
tanv = math.tan(math.radians(c["fov"]) / 2); tanh = tanv * 1920 / 1080
def project(P):
    v = np.array(P, float) - pos; z = v @ fwd
    return ((v @ right) / (z * tanh) * 0.5 + 0.5) * 1920, (0.5 - (v @ up) / (z * tanv) * 0.5) * 1080, z
out = []
for cid, cs in cases.items():
    for kind in ("behind", "front"):
        x, z = cs[kind]; px, py, s = project((x, 0, z))
        out.append({"case": cid, "kind": kind, "pos": [round(px), round(py)], "depth_m": round(float(s), 2), "world": [x, z]})
json.dump(out, open(sys.argv[3], "w"), indent=1); print(len(out), "spots")
for o in out: print(o["case"], o["kind"], o["pos"], o["depth_m"])
