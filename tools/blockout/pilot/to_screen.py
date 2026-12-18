#!/usr/bin/env python3
"""Blockout -> Godot screen (pilot 2026-12-15, Pond Square). From a spec, its render folder (render.gd output with index.png)
and a painting, writes everything a game screen needs that the blockout can know exactly:
  walk area  : ground plane pixels (world-space test: ground ellipse + paths, minus water, minus every standing object's footprint)
  Pip scale  : far_y/far_height, near_y/near_height from the camera and Pip's real height (--pip-height metres)
  depth map  : the blockout depth at game size (and optionally another depth, e.g. Depth Anything on the painting)
  camera_elevation = the shot camera's pitch
usage: to_screen.py spec.json render_dir painting.png out_assets_dir out.tscn --name pond_square [--da da.png] [--pip-height 1.2]
Coordinates: the render is W x H (1344x768); the game is 1920x1080, so x*1920/W, y*1080/H (the painting is stretched the same way)."""
import sys, json, math, argparse, os
import numpy as np, cv2
from PIL import Image
ap = argparse.ArgumentParser()
ap.add_argument("spec"); ap.add_argument("render_dir"); ap.add_argument("painting"); ap.add_argument("assets"); ap.add_argument("tscn")
ap.add_argument("--name", default="pond_square"); ap.add_argument("--da", default=""); ap.add_argument("--pip-height", type=float, default=1.2)
ap.add_argument("--pip-radius", type=float, default=0.35); ap.add_argument("--shadow", default="-0.35,0.3")
ap.add_argument("--res-dir", default="res://assets/screens/pond_square_pilot")
a = ap.parse_args()
spec = json.load(open(a.spec))["specs"][0]; c = spec["camera"]
W, H = 1344, 768; GW, GH = 1920, 1080; sx, sy = GW / W, GH / H
p = math.radians(c["pitch"]); yw = math.radians(c.get("yaw", 0)); t = np.array(c["target"], float); d = c["dist"]
off = np.array([math.cos(p) * math.sin(yw), math.sin(p), math.cos(p) * math.cos(yw)]) * d
pos = t + off; fwd = -off / d; right = np.cross(fwd, [0, 1, 0]); right /= np.linalg.norm(right); up = np.cross(right, fwd)
tanv = math.tan(math.radians(c["fov"]) / 2); tanh = tanv * W / H
def project(P):
    v = np.array(P, float) - pos; z = v @ fwd
    return ((v @ right) / (z * tanh) * 0.5 + 0.5) * W, (0.5 - (v @ up) / (z * tanv) * 0.5) * H, z
uu, vv = np.meshgrid((np.arange(W) + 0.5) / W * 2 - 1, 1 - (np.arange(H) + 0.5) / H * 2)
dirs = fwd + uu[..., None] * tanh * right + vv[..., None] * tanv * up
with np.errstate(all="ignore"):
    s = -pos[1] / dirs[..., 1]
ok = (dirs[..., 1] < -1e-4) & (s > 0)
X = np.where(ok, pos[0] + s * dirs[..., 0], np.nan); Z = np.where(ok, pos[2] + s * dirs[..., 2], np.nan)
def local(b, X, Z):
    th = math.radians(b["yaw"]); dx, dz = X - b["x"], Z - b["z"]
    return dx * math.cos(th) - dz * math.sin(th), dx * math.sin(th) + dz * math.cos(th)   # inverse of Godot's rotation_degrees.y
def inside(b, X, Z, grow=0.0):
    lx, lz = local(b, X, Z)
    if b["shape"] in ("cyl", "ellipse"):
        return (lx / (b["w"] / 2 + grow)) ** 2 + (lz / (b["d"] / 2 + grow)) ** 2 <= 1
    return (np.abs(lx) <= b["w"] / 2 + grow) & (np.abs(lz) <= b["d"] / 2 + grow)
walk = np.zeros((H, W), bool)
for b in spec["boxes"]:
    if b["role"] in ("ground", "path"): walk |= inside(b, X, Z)
# ground is an ellipse by spec ground{rx,rz}; boxes['ground'] already covers it
stand = {"stall", "post", "trunk", "barrel", "crate", "lamp", "fence", "wall", "stone", "water"}
blocked = np.zeros_like(walk)
for b in spec["boxes"]:
    if b["role"] in stand and b["h"] > 0.3 or b["role"] == "water" and b["w"] > 5:
        blocked |= inside(b, X, Z, a.pip_radius)
walk &= ok & ~blocked
walk = cv2.morphologyEx(walk.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
n, lab, st, _ = cv2.connectedComponentsWithStats(walk)
big = 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA])); walk = (lab == big).astype(np.uint8)
cnts, hier = cv2.findContours(walk, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_SIMPLE)
outer = max([ci for ci, h in zip(cnts, hier[0]) if h[3] < 0], key=cv2.contourArea)
poly = [tuple(q[0]) for q in cv2.approxPolyDP(outer, 2.0, True)]
for ci, h in zip(cnts, hier[0]):
    if h[3] >= 0 and cv2.contourArea(ci) > 1500:   # a hole (the pond, a stall): cut a slit from the outer edge so one polygon holds it
        hole = [tuple(q[0]) for q in cv2.approxPolyDP(ci, 2.0, True)]
        best = min(((i, j) for i in range(len(poly)) for j in range(len(hole))), key=lambda ij: (poly[ij[0]][0] - hole[ij[1]][0]) ** 2 + (poly[ij[0]][1] - hole[ij[1]][1]) ** 2)
        i, j = best; hr = hole[j:] + hole[:j + 1]
        poly = poly[:i + 1] + hr[::-1] + [poly[i]] + poly[i + 1:] if False else poly[:i + 1] + hr + [poly[i]] + poly[i + 1:]
walk_game = [(round(x * sx), round(y * sy)) for x, y in poly]
# Pip scale from the camera: feet on the ground at a row, head pip_height above
ys, xs = np.nonzero(walk)
def pip_px(row, col):
    Pf = np.array([X[row, col], 0, Z[row, col]]); fx, fy, _ = project(Pf); hx, hy, _ = project(Pf + [0, a.pip_height, 0]); return fy, fy - hy
cols = int(np.median(xs))
far_row = int(np.percentile(ys, 2)); near_row = int(np.percentile(ys, 99))
def row_pt(row):
    cs = xs[ys == row]; return cs[len(cs) // 2] if len(cs) else cols
fy0, fh0 = pip_px(far_row, row_pt(far_row)); fy1, fh1 = pip_px(near_row, row_pt(near_row))
fy_mid, fh_mid = pip_px((far_row + near_row) // 2, row_pt((far_row + near_row) // 2))
lin_mid = fh0 + (fh1 - fh0) * ((fy_mid - fy0) / (fy1 - fy0))
scale = dict(far_y=fy0 * sy, far_height=fh0 * sy, near_y=fy1 * sy, near_height=fh1 * sy, linear_error_mid_px=(lin_mid - fh_mid) * sy)
print("pip scale", {k: round(v, 1) for k, v in scale.items()})
# depth maps and painting at game size
os.makedirs(a.assets, exist_ok=True); N = a.name
Image.open(a.painting).convert("RGB").resize((GW, GH), Image.LANCZOS).save(f"{a.assets}/{N}_bg.jpg", quality=92)
bd = Image.open(a.render_dir + "/depth.png").convert("L").resize((GW, GH), Image.BILINEAR); bd.save(f"{a.assets}/{N}_depth_blockout.png")
if a.da: Image.open(a.da).convert("L").resize((GW, GH), Image.BILINEAR).save(f"{a.assets}/{N}_depth_da.png")
# exits: the path centre lines leaving the ground, where they cross the frame
exits = []
for e in spec.get("exits", []):
    ang = math.radians(e["angle"]); P = [14 * math.sin(ang), 0, -14 * math.cos(ang)]; px, py, z = project(P)
    exits.append({"to": e["to"], "name": e["toName"], "screen": [round(px * sx), round(py * sy)], "in_frame": bool(0 <= px < W and 0 <= py < H and z > 0)})
json.dump({"walk_area": walk_game, "scale": scale, "exits": exits, "camera_elevation": c["pitch"]}, open(f"{a.assets}/{N}_pilot.json", "w"), indent=1)
print("walk polygon points", len(walk_game), "| walk area %.0f%% of frame" % (100 * walk.mean()))
print("exits in frame:", [(e["name"], e["screen"]) for e in exits if e["in_frame"]], "| out of frame:", [e["name"] for e in exits if not e["in_frame"]])
sd = [float(v) for v in a.shadow.split(",")]
def tscn(depth_file):
    pts = ", ".join(f"{x}, {y}" for x, y in walk_game)
    start = (int(np.mean(xs) * sx), int(np.percentile(ys, 85) * sy))
    return f'''[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/screen.gd" id="1_screen"]
[ext_resource type="Texture2D" path="{a.res_dir}/{N}_{depth_file}.png" id="depth_map"]
[ext_resource type="Texture2D" path="{a.res_dir}/{N}_bg.jpg" id="2_bg"]
[ext_resource type="PackedScene" path="res://scenes/pip.tscn" id="4_pip"]
[ext_resource type="Script" path="res://scripts/depth_occluder.gd" id="depth_occ"]
[ext_resource type="Script" path="res://scripts/screen_fx.gd" id="fx_script"]

[node name="PondSquarePilot" type="Node2D"]
script = ExtResource("1_screen")
depth_map = ExtResource("depth_map")
far_y = {scale["far_y"]:.1f}
far_height = {scale["far_height"]:.1f}
near_y = {scale["near_y"]:.1f}
near_height = {scale["near_height"]:.1f}
shadow_dir = Vector2({sd[0]}, {sd[1]})
camera_elevation = {c["pitch"]}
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

[node name="DepthOcc" type="Sprite2D" parent="Overhead"]
script = ExtResource("depth_occ")

[node name="WalkArea" type="Polygon2D" parent="."]
color = Color(1, 0.2, 0.2, 0.3)
polygon = PackedVector2Array({pts})

[node name="Exits" type="Node2D" parent="."]

[node name="Entries" type="Node2D" parent="."]

[node name="ShaderLab" type="Node2D" parent="."]
script = ExtResource("fx_script")
time_of_day = 0.0
'''
os.makedirs(os.path.dirname(a.tscn), exist_ok=True)
base = a.tscn[:-5]
open(base + "_blockout_depth.tscn", "w").write(tscn("depth_blockout"))
if a.da: open(base + "_da_depth.tscn", "w").write(tscn("depth_da"))
# overlay for the eye
im = cv2.imread(a.painting); im = cv2.resize(im, (W, H)); ov = im.copy(); cv2.fillPoly(ov, [np.array(poly, np.int32)], (0, 0, 255)); cv2.imwrite(a.assets + "/walk_overlay_preview.png", cv2.addWeighted(ov, 0.4, im, 0.6, 0))
