"""Free-walking area for a painted board scene, from the blockout's own 3D layout (THE-161; DECISIONS 2026-12-17: "ideally we can open
his walk path beyond the roads").
Method: the painting holds the blockout layout (check.py's layout score), so the blockout is the scene's real floor plan. Cast a ray
from the spec's camera through every pixel onto the ground plane: the pixel is where Pip's feet would be drawn when he stands at
that world point. The point is walkable when it lies on the scene's ground (its ellipse) or on a road, and outside every obstacle's
footprint grown by Pip's radius. Water is no-go for now (which kinds stay no-go is still open). Pixels where an object is drawn in
front of a walkable point are kept: Pip walks behind it and the occlusion shapes hide him.
  python3 walk.py <wick_specs.json> <renders_dir> <slug>[,<slug>...] <out_dir> [--paint <paint_dir> --seed 101]
Writes <slug>_walk.png (white = walkable feet pixels), <slug>_walk_overlay.jpg and prints:
- proj: IoU of the projected roads with the road pixels in the blockout's own index render (proves the camera maths; expect >= 0.97)
- free/road: walkable area against the road-only area (the old walk area), in screen pixels
- hidden: share of the walk area drawn behind an object (needs occlusion shapes there)
- paint_ok (with --paint): share of the visible walk area the painting shows as floor (SAM 3 road or path, grass green, or pale paving),
  split into the road part and the new off-road part; a house or wall painted where the blockout has floor scores as not floor"""
import json, math, os, re, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import check
W, H = 1344, 768; PIP_R = 0.35
OBST = {"wall", "fence", "lamp", "post", "log", "crate", "block", "rock", "stall", "barrel", "trunk", "stone", "bush", "water", "door", "bank"}
FLOOR = {"ground", "path", "paving", "kerb"}
def slug(s): return re.sub(r"[^a-z0-9]+", "_", s.lower().replace("'", "")).strip("_")
def rays(cam):
    t = np.array(cam["target"], float); p = math.radians(cam["pitch"]); y = math.radians(cam.get("yaw", 0.0))
    pos = t + cam["dist"] * np.array([math.cos(p) * math.sin(y), math.sin(p), math.cos(p) * math.cos(y)])
    f = (t - pos) / np.linalg.norm(t - pos)
    up = np.array([0, 1.0, 0]) if p < math.radians(85) else np.array([-math.sin(y), 0, -math.cos(y)])
    r = np.cross(f, up); r /= np.linalg.norm(r); u = np.cross(r, f)
    th = math.tan(math.radians(cam["fov"]) / 2); xs = (2 * (np.arange(W) + 0.5) / W - 1) * th * W / H; ys = (1 - 2 * (np.arange(H) + 0.5) / H) * th
    d = f[None, None] + xs[None, :, None] * r[None, None] + ys[:, None, None] * u[None, None]
    return pos, d
def hit(pos, d, yplane):
    s = (yplane - pos[1]) / np.where(np.abs(d[..., 1]) < 1e-9, -1e-9, d[..., 1]); ok = s > 0
    return pos[0] + s * d[..., 0], pos[2] + s * d[..., 2], ok
def inside(b, X, Z, grow=0.0):
    a = math.radians(b["yaw"]); dx, dz = X - b["x"], Z - b["z"]
    # Godot rotation_degrees.y = yaw: local = R(-yaw) * world offset
    lx = dx * math.cos(a) - dz * math.sin(a); lz = dx * math.sin(a) + dz * math.cos(a)
    hw, hd = b["w"] / 2 + grow, b["d"] / 2 + grow
    if b["shape"] in ("cyl", "ellipse"): return (lx / hw) ** 2 + (lz / hd) ** 2 <= 1
    return (np.abs(lx) <= hw) & (np.abs(lz) <= hd)
def walk(spec):
    pos, d = rays(spec["camera"]); X, Z, ok = hit(pos, d, 0.1)
    boxes = spec["boxes"]; ground = np.zeros((H, W), bool); road = np.zeros((H, W), bool); obst = np.zeros((H, W), bool)
    for b in boxes:
        if b["role"] == "ground": ground |= inside(b, X, Z)
        elif b["role"] in ("path", "paving"): road |= inside(b, X, Z)
        elif b["role"] in OBST and b.get("y", 0) < 0.5: obst |= inside(b, X, Z, PIP_R)
    free = (ground | road) & ok & ~obst; roadonly = road & ok & ~obst
    return free, roadonly, (X, Z, ok)
if __name__ == "__main__":
    specs_f, rd, names, out = sys.argv[1:5]; os.makedirs(out, exist_ok=True)
    pd = sys.argv[sys.argv.index("--paint") + 1] if "--paint" in sys.argv else None
    seed = sys.argv[sys.argv.index("--seed") + 1] if "--seed" in sys.argv else "101"
    S = {slug(v["name"]): v["spec"] for v in json.load(open(specs_f)).values() if v.get("spec")}
    ext = {s["id"]: s for s in json.load(open(os.path.join(os.path.dirname(rd.rstrip("/")), "ext", "specs.json")))["specs"]} \
        if os.path.exists(os.path.join(os.path.dirname(rd.rstrip("/")), "ext", "specs.json")) else {}
    rows = []
    for n in names.split(","):
        free, roadonly, _ = walk(S[n]); k, role, _ = check.blockout(f"{rd}/{n}")
        floor_px = np.isin(k, [kk for kk, r in role.items() if r in FLOOR | {"outer"}])
        objs_px = (k > 0) & ~floor_px
        # camera check: the extended spec's roads (to 120 m) projected vs the index render's road pixels
        if n in ext:
            pos, dd = rays(ext[n]["camera"]); X, Z, ok = hit(pos, dd, 0.03)
            pf = np.zeros((H, W), bool)
            for b in ext[n]["boxes"]:
                if b["role"] in ("path", "paving"): pf |= inside(b, X, Z)
            pf &= ok; vis = ~objs_px; rp = np.isin(k, [kk for kk, r in role.items() if r in ("path", "paving")])
            proj = float((pf & rp & vis).sum() / max(1, ((pf | rp) & vis).sum()))
        else: proj = float("nan")
        hidden = float((free & objs_px).sum() / max(1, free.sum()))
        r = {"scene": n, "proj": round(proj, 3), "free": round(float(free.mean()), 3), "road": round(float(roadonly.mean()), 3),
             "x_road": round(float(free.sum() / max(1, roadonly.sum())), 1), "hidden": round(hidden, 3)}
        if pd and os.path.exists(f"{pd}/{n}_s{seed}.road.npz"):
            # floor evidence in the painting: SAM 3 road|path, or grass (green), or pale low-saturation paving
            zr = np.load(f"{pd}/{n}_s{seed}.road.npz"); hsv = np.asarray(Image.open(f"{pd}/{n}_s{seed}.png").convert("HSV")).astype(float) / 255
            Hh, Ss, Vv = hsv[..., 0] * 360, hsv[..., 1], hsv[..., 2]
            F = zr["road"] | zr["path"] | ((Hh > 55) & (Hh < 170) & (Ss > 0.25)) | ((Ss < 0.25) & (Vv > 0.55))
            v = free & ~objs_px; r["paint_ok"] = round(float(F[v].mean()), 3) if v.any() else None
            rv = roadonly & ~objs_px; r["paint_ok_road"] = round(float(F[rv].mean()), 3) if rv.any() else None
            ov = free & ~roadonly & ~objs_px; r["paint_ok_offroad"] = round(float(F[ov].mean()), 3) if ov.any() else None
        Image.fromarray(free.astype(np.uint8) * 255).save(f"{out}/{n}_walk.png")
        base = f"{pd}/{n}_s{seed}.png" if pd and os.path.exists(f"{pd}/{n}_s{seed}.png") else f"{rd}/{n}/color.png"
        a = np.asarray(Image.open(base).convert("RGB")).astype(float); o = a.copy()
        o[free & ~roadonly] = a[free & ~roadonly] * .5 + np.array([60, 230, 60]) * .5
        o[roadonly] = a[roadonly] * .5 + np.array([60, 140, 255]) * .5
        o[free & objs_px] = a[free & objs_px] * .5 + np.array([255, 200, 0]) * .5
        Image.fromarray(o.astype(np.uint8)).save(f"{out}/{n}_walk_overlay.jpg", quality=80)
        rows.append(r); print(json.dumps(r))
    json.dump(rows, open(f"{out}/walk_stats.json", "w"), indent=1)
