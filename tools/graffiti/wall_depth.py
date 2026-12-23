"""How far a house model's wall is from its middle, for "out" in data/graffiti.json, and how flat it is there.

python3 -I tools/graffiti/wall_depth.py assets/town3d/shop.glb --width 6.8 --side 3
Prints a grid of depths in metres: heights down the side, metres along the wall across the top. A smooth patch of equal
numbers is bare wall; jumps are timber, windows and plants. Needs `pip install trimesh rtree`.
"""
import argparse
import numpy as np
import trimesh

a = argparse.ArgumentParser()
a.add_argument("model")
a.add_argument("--width", type=float, required=True, help="the house's width in the game")
a.add_argument("--side", type=int, required=True)
a.add_argument("--step", type=float, default=0.3)
a.add_argument("--top", type=float, default=4.2)
o = a.parse_args()

m = trimesh.load(o.model, force="mesh")
lo, hi = m.bounds
s = o.width / max(hi[0] - lo[0], hi[2] - lo[2])
m.apply_translation(-np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]))
m.apply_scale(s)
t = o.side * np.pi / 2
right = np.array([np.cos(t), 0, -np.sin(t)])   # the same turn as Graffiti.wall_spot
out = np.array([np.sin(t), 0, np.cos(t)])
al = np.arange(-o.width / 2, o.width / 2 + 0.01, o.step)
up = np.arange(o.top, 0.2, -o.step)
org = np.array([right * x + np.array([0, y, 0]) + out * o.width for y in up for x in al])
loc, ray, _ = m.ray.intersects_location(org, np.tile(-out, (len(org), 1)), multiple_hits=False)
d = np.full(len(org), np.nan)
d[ray] = loc @ out
d = d.reshape(len(up), len(al))
print("  up |" + "".join("%6.1f" % x for x in al))
for y, row in zip(up, d):
    print("%4.1f |" % y + "".join("     ." if np.isnan(v) else "%6.2f" % v for v in row))
