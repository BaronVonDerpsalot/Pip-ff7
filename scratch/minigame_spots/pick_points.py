"""Picks a spot inside each screen's WalkArea for a minigame creature (feet position, painting px).
Usage: python3 pick_points.py <screen_id> <fx> <fy>   (fx, fy: wanted place as a fraction of the walk area's bounds)
Keeps well inside the polygon and clear of the exit polygons and entry markers."""
import re, sys, math

def poly_after(txt, name):
    m = re.search(r'\[node name="%s" type="Polygon2D"[^\]]*\]\s*(?:[^\[]*?)polygon = PackedVector2Array\(([^)]*)\)' % name, txt)
    v = [float(x) for x in m.group(1).split(",")]
    return list(zip(v[0::2], v[1::2]))

def inside(p, poly):
    x, y = p; c = False
    for i in range(len(poly)):
        x1, y1 = poly[i]; x2, y2 = poly[(i + 1) % len(poly)]
        if (y1 > y) != (y2 > y) and x < (x2 - x1) * (y - y1) / (y2 - y1) + x1:
            c = not c
    return c

def edge_dist(p, poly):
    best = 1e9
    for i in range(len(poly)):
        a = poly[i]; b = poly[(i + 1) % len(poly)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        t = max(0, min(1, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy or 1)))
        best = min(best, math.hypot(p[0] - a[0] - t * dx, p[1] - a[1] - t * dy))
    return best

import os
EDGE = float(os.environ.get("EDGE", 45)); CLEAR = float(os.environ.get("CLEAR", 160))
sid, fx, fy = sys.argv[1], float(sys.argv[2]), float(sys.argv[3])
txt = open("scenes/screens/%s.tscn" % sid).read()
walk = poly_after(txt, "WalkArea")
exits = [tuple(map(float, m.group(1).split(","))) for m in re.finditer(r'\[node name="[^"]*" type="Polygon2D" parent="Exits"\][^\[]*?polygon = PackedVector2Array\(([^)]*)\)', txt)]
exit_pts = []
for m in re.finditer(r'\[node name="[^"]*" type="Polygon2D" parent="Exits"\][^\[]*?polygon = PackedVector2Array\(([^)]*)\)', txt):
    v = [float(x) for x in m.group(1).split(",")]
    exit_pts.append(list(zip(v[0::2], v[1::2])))
entries = [(float(a), float(b)) for a, b in re.findall(r'type="Marker2D" parent="Entries"\]\s*position = Vector2\(([-\d.]+), ([-\d.]+)\)', txt)]
xs = [p[0] for p in walk]; ys = [p[1] for p in walk]
tx = min(xs) + fx * (max(xs) - min(xs)); ty = min(ys) + fy * (max(ys) - min(ys))
best = None
for gx in range(int(min(xs)), int(max(xs)), 8):
    for gy in range(int(min(ys)), int(max(ys)), 8):
        p = (gx, gy)
        if not inside(p, walk) or edge_dist(p, walk) < EDGE:
            continue
        if any(inside(p, e) or edge_dist(p, e) < CLEAR for e in exit_pts):
            continue
        if any(math.hypot(p[0] - e[0], p[1] - e[1]) < CLEAR for e in entries):
            continue
        d = math.hypot(gx - tx, gy - ty)
        if best is None or d < best[0]:
            best = (d, gx, gy)
print(sid, best[1], best[2], "walk bounds", min(xs), min(ys), max(xs), max(ys))
