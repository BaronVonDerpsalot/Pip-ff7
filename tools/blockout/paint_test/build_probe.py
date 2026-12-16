#!/usr/bin/env python3
"""Build a Godot probe scene from a checked painting and pick Pip spots at its accepted objects.
usage: build_probe.py chk_dir painting.png project_dir name
Writes <project>/assets/probe/<name>/ (background and one RGBA cut-out per accepted object), <project>/scenes/probe/<name>.tscn
(Overhead holds one occluder.gd sprite per accepted object, using the cut-out's own lowest pixels as base line, which is
the rule the game uses; the screen.json `edge` is not passed because occluder.gd reads only its two end points),
and <chk_dir>/spots.json: per accepted object a 'behind' spot (feet in the carved walk area above the object's base line,
body overlapping the mask most) and a 'front' control spot (just below the base line, should not hide)."""
import sys, os, json, numpy as np, cv2
from PIL import Image
chk, painting, proj, name = sys.argv[1:5]
W, H, GW, GH = 1344, 768, 1920, 1080
S = json.load(open(f"{chk}/screen.json")); sc = S["scale"]
im = np.asarray(Image.open(painting).convert("RGB").resize((GW, GH), Image.LANCZOS))
ad = f"{proj}/assets/probe/{name}"; os.makedirs(ad, exist_ok=True); os.makedirs(f"{proj}/scenes/probe", exist_ok=True)
Image.fromarray(im).save(f"{ad}/bg.png")
walk = np.zeros((GH, GW), np.uint8); cv2.fillPoly(walk, [np.array(S["walk_area"], np.int32)], 1)
def hgt(y): return sc["far_height"] + (sc["near_height"] - sc["far_height"]) * (y - sc["far_y"]) / (sc["near_y"] - sc["far_y"])
ext, nodes, spots = [], [], []
for i, o in enumerate(S["occluders"]):
    m = np.asarray(Image.open(f"{chk}/{o['mask']}").convert("L").resize((GW, GH), Image.BILINEAR)) > 127
    ys, xs = np.where(m)
    if len(xs) < 50: continue
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    rgba = np.dstack([im, (m * 255).astype(np.uint8)])[y0:y1, x0:x1]
    fn = f"occ_{o['object']}.png"; Image.fromarray(rgba).save(f"{ad}/{fn}")
    ext.append(f'[ext_resource type="Texture2D" path="res://assets/probe/{name}/{fn}" id="t{i}"]')
    nodes += [f'[node name="Occ_{o["object"]}" type="Sprite2D" parent="Overhead"]', f"position = Vector2({x0}, {y0})", f'texture = ExtResource("t{i}")', "centered = false", 'script = ExtResource("occ")', ""]
    base = np.full(GW, -1)
    for x in range(x0, x1):
        c = np.where(m[:, x])[0]
        if len(c): base[x] = c.max()
    best = None
    for y in range(max(0, y0 - 5), min(GH, y1), 6):
        for x in range(max(0, x0 - 60), min(GW, x1 + 60), 6):
            if not walk[y, x]: continue
            h = hgt(y); rx0, rx1, ry0 = int(x - 0.22 * h), int(x + 0.22 * h), int(y - h)
            if rx0 < 0 or rx1 >= GW or ry0 < 0: continue
            bx = base[x] if base[x] >= 0 else -1
            if bx >= 0 and y > bx - 6: continue          # feet must be above the base line at his x
            ov = m[ry0:y, rx0:rx1].mean()
            if best is None or ov > best[0]: best = (ov, x, y)
    if best and best[0] > 0.02:
        spots.append({"object": o["object"], "kind": o["kind"], "type": "behind", "pos": [int(best[1]), int(best[2])], "overlap": round(float(best[0]), 2)})
    cx = int((x0 + x1) / 2); by = int(np.median(base[x0:x1][base[x0:x1] >= 0])) if (base[x0:x1] >= 0).any() else y1
    fr = None
    for y in range(by + 10, min(GH - 2, by + 160), 4):
        for dx in (0, 30, -30, 60, -60, 100, -100):
            x = cx + dx
            if 0 <= x < GW and walk[y, x]: fr = (x, y); break
        if fr: break
    if fr: spots.append({"object": o["object"], "kind": o["kind"], "type": "front", "pos": [int(fr[0]), int(fr[1])]})
start = spots[0]["pos"] if spots else [960, 800]
pts = ", ".join(f"{x}, {y}" for x, y in S["walk_area"])
tscn = f'''[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/screen.gd" id="1_screen"]
[ext_resource type="Texture2D" path="res://assets/probe/{name}/bg.png" id="2_bg"]
[ext_resource type="PackedScene" path="res://scenes/pip.tscn" id="4_pip"]
[ext_resource type="Script" path="res://scripts/occluder.gd" id="occ"]
{chr(10).join(ext)}

[node name="Probe" type="Node2D"]
script = ExtResource("1_screen")
far_y = {sc["far_y"]:.1f}
far_height = {sc["far_height"]:.1f}
near_y = {sc["near_y"]:.1f}
near_height = {sc["near_height"]:.1f}
camera_elevation = {S["camera_elevation"]}
metadata/proposal = true

[node name="Background" type="Sprite2D" parent="."]
texture = ExtResource("2_bg")
centered = false

[node name="World" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Pip" parent="World" instance=ExtResource("4_pip")]
position = Vector2({start[0]}, {start[1]})

[node name="Overhead" type="Node2D" parent="."]
metadata/layered = true

{chr(10).join(nodes)}
[node name="WalkArea" type="Polygon2D" parent="."]
visible = false
polygon = PackedVector2Array({pts})

[node name="Exits" type="Node2D" parent="."]

[node name="Entries" type="Node2D" parent="."]
'''
open(f"{proj}/scenes/probe/{name}.tscn", "w").write(tscn)
json.dump(spots, open(f"{chk}/spots.json", "w"), indent=1)
print(name, "occluders", len(S["occluders"]), "spots", len(spots))
