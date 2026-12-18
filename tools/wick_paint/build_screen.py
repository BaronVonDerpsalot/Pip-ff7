#!/usr/bin/env python3
"""Build a playable screen from a checked painting of a board scene (THE-161): the probe builder's scene, written into the game.
usage: build_screen.py chk_dir painting.png project_dir slug [--time 0.15]
chk_dir is check.py's output (screen.json, masks/). Writes <project>/assets/screens/wick/<slug>/ (bg.jpg and one RGBA cut-out per accepted
object) and <project>/scenes/screens/wick/<slug>.tscn: Screen root, Background, Pip, one occluder.gd sprite per accepted object (the cut-out's own
lowest pixels are the base line, as in the game), WalkArea from the blockout (ground plus roads, minus every standing object and the base lines
of accepted objects: free walking beyond the roads), ShaderLab set to the golden late afternoon. No exits yet (the board's exits join later).
Also writes <chk_dir>/spots.json for the hiding probe (probe.gd)."""
import sys, os, json, numpy as np, cv2
from PIL import Image
chk, painting, proj, name = sys.argv[1:5]
TIME = float(sys.argv[sys.argv.index('--time') + 1]) if '--time' in sys.argv else 0.15
W, H, GW, GH = 1344, 768, 1920, 1080
S = json.load(open(f"{chk}/screen.json")); sc = S["scale"]
im = np.asarray(Image.open(painting).convert("RGB").resize((GW, GH), Image.LANCZOS))
ad = f"{proj}/assets/screens/wick/{name}"; os.makedirs(ad, exist_ok=True); os.makedirs(f"{proj}/scenes/screens/wick", exist_ok=True)
Image.fromarray(im).save(f"{ad}/bg.jpg", quality=90)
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
    ext.append(f'[ext_resource type="Texture2D" path="res://assets/screens/wick/{name}/{fn}" id="t{i}"]')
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
[ext_resource type="Script" path="res://scripts/screen_fx.gd" id="fx_script"]
[ext_resource type="Texture2D" path="res://assets/screens/wick/{name}/bg.jpg" id="2_bg"]
[ext_resource type="PackedScene" path="res://scenes/pip.tscn" id="4_pip"]
[ext_resource type="Script" path="res://scripts/occluder.gd" id="occ"]
{chr(10).join(ext)}

[node name="{name}" type="Node2D"]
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

[node name="ShaderLab" type="Node2D" parent="."]
script = ExtResource("fx_script")
time_of_day = {TIME}
'''
open(f"{proj}/scenes/screens/wick/{name}.tscn", "w").write(tscn)
json.dump(spots, open(f"{chk}/spots.json", "w"), indent=1)
print(name, "occluders", len(S["occluders"]), "spots", len(spots))
