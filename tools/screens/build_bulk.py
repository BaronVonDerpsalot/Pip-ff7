"""Build walkable screens from the bulk RunPod paintings (recipe: docs/recipes/screens-bulk-wiring.md).

  python tools/screens/build_bulk.py <bulk dir> [<id> ...] [--links-only]

<bulk dir> is the painting thread's output (project files `screens-bulk/`): paintings in v1/, wide/, tall/ and new/,
and occlusion zips in occ/<id>_occ.zip. A wide or tall painting of a screen that also has a normal one is built as
<id>_wide / <id>_tall, from occ/<id>_wide_occ.zip (or _tall), and leads out where <id> does. With no ids, every
playable screen that has a painting and a zip is built.

For each screen: the zip goes through tools/depth/comfy_import.py (depth map into assets/, masks into
tools/depth/comfy/<id>/), the painting is saved as assets/screens/<id>/<id>_bg.jpg at the depth map's size, the
scene scenes/screens/<id>.tscn is written fresh (so don't run this on a screen someone has adjusted by hand: take
it out of the bulk list instead), the walk area comes from the walkable masks (tools/depth/walk_guess.py), every
other mask becomes Auto_ hide-Pip shapes (tools/depth/mask_shapes.py, --banks for banks), and the depth numbers
and time of day are set from the walk area and the Story Room spec.

Then, for every built bulk screen (whatever ids were named), exits and entries are rewritten from
tools/screens/links.txt, and scenes/screens/index.tscn (a list of every bulk screen, F6 to run) is remade.
--links-only skips straight to that. Import afterwards (godot --headless --path . --import).
"""
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

import cv2
import numpy as np
from PIL import Image

PY = sys.executable
WALK = ["dirt_path", "wooden_boardwalk", "footbridge", "stepping_stones", "wooden_deck", "floor", "muddy_path",
        "plank_path", "paved_lane", "stone_path", "flagstones", "jetty", "wooden_jetty", "boardwalk"]
# Masks that never become hide-Pip shapes: flat things, and "unchanged" (a spec's note taken for a SAM word).
# Hanging foliage is left to the depth map: by the bottom-edge rule it would go behind Pip under it.
NOT_SHAPES = {"pool", "unchanged", "hanging_foliage"}
# Walk words to ignore on one screen, where SAM read a word too widely (quiet signs: "stepping stones" took the
# stones in the pond as well as the flagstone ring, so Pip could cross the water).
SKIP_WALK = {"h1_quiet_signs_day_01": {"stepping_stones"}}
TIME = {"morning": 0.0, "day": 0.0, "midday": 0.0, "afternoon": 0.15, "dawn": 0.35, "dusk": 0.5, "night": 1.0}
BAND = 55      # px: how deep an exit zone reaches into the walk area from its edge
ENTRY_IN = 110  # px: how far inside the exit zone the entry marker sits
KINDS = ("reroll", "v1", "new", "wide", "tall")  # a reroll Mike picked wins over the first painting of the same id;
# it brings its own masks in occ-reroll/ (the painting thread's screens-bulk/occ-reroll4/ for the marsh paths)
MAX_SHARE = 0.06  # mask pieces bigger than this share of the picture aren't made into shapes
PER_NEAR = 1.15  # Pip's height in px per unit of 8-bit nearness (see heights())
MIN_PIECE = 0.01  # walkable pieces smaller than this share of the picture are left out
BRIDGE = 70  # px: width of the strip that joins a broken path
MIN_ACROSS = 100  # px: the narrowest exit zone along its edge
MARK = "metadata/bulk = true"  # on every scene this tool writes, so it never touches a hand-made one


def specs() -> dict:
    d = json.load(open("docs/story/data.json", encoding="utf-8"))
    return {s["id"]: s for s in d["specs"] if s.get("kind") == "screen"}


def scene_ids(bulk: str) -> dict:
    """{scene id: (painting, kind, story id)}. A wide or tall painting of a screen that also has a normal one is a
    proposal Mike hasn't signed off (docs/story/wide-and-branching.md), so it becomes its own scene, <id>_wide or
    <id>_tall, beside the normal one; a wide or tall painting with no normal one keeps the plain id."""
    out = {}
    for k in KINDS:
        d = os.path.join(bulk, k)
        if not os.path.isdir(d):
            continue
        for f in sorted(os.listdir(d)):
            if not f.endswith(".png"):
                continue
            story = f[:-4]
            normal = os.path.exists(os.path.join(bulk, "v1", f))
            sid = f"{story}_{k}" if k in ("wide", "tall") and normal else story
            out.setdefault(sid, (os.path.join(d, f), k, story))
    return out


def find_zip(bulk: str, sid: str, story: str, kind: str = ""):
    for name in (sid, story) if sid != story else (sid,):
        p = os.path.join(bulk, "occ-reroll" if kind == "reroll" else "occ", f"{name}_occ.zip")
        if os.path.exists(p):
            return p
    return None


def run(*args) -> None:
    r = subprocess.run([PY, "-I", *args], capture_output=True, text=True)
    if r.returncode:
        raise RuntimeError(f"{' '.join(args)}\n{r.stdout}{r.stderr}")
    print("  " + (r.stdout.strip().splitlines() or [""])[-1])


SKELETON = """[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/screen.gd" id="1_screen"]
[ext_resource type="Texture2D" path="res://assets/screens/{id}/{id}_depth.png" id="depth_map"]
[ext_resource type="Texture2D" path="res://assets/screens/{id}/{id}_bg.jpg" id="2_bg"]
[ext_resource type="PackedScene" path="res://scenes/pip.tscn" id="4_pip"]
[ext_resource type="Script" path="res://scripts/depth_occluder.gd" id="depth_occ"]
[ext_resource type="Script" path="res://scripts/occluder.gd" id="occ_script"]
[ext_resource type="Script" path="res://scripts/screen_exit.gd" id="8_exit"]
[ext_resource type="Script" path="res://scripts/screen_entry.gd" id="9_entry"]
[ext_resource type="Script" path="res://scripts/screen_fx.gd" id="fx_script"]

[node name="{node}" type="Node2D"]
script = ExtResource("1_screen")
depth_map = ExtResource("depth_map")
far_y = {far_y}
far_height = {far_h}
near_y = 1075.0
near_height = {near_h}
{mark}
metadata/story_id = "{story}"
metadata/proposal = {proposal}

[node name="Background" type="Sprite2D" parent="."]
texture = ExtResource("2_bg")
centered = false

[node name="World" type="Node2D" parent="."]
y_sort_enabled = true

[node name="Pip" parent="World" instance=ExtResource("4_pip")]
position = Vector2({pip_x}, {pip_y})

[node name="Overhead" type="Node2D" parent="."]
metadata/layered = true

[node name="DepthOcc" type="Sprite2D" parent="Overhead"]
centered = false
script = ExtResource("depth_occ")

[node name="WalkArea" type="Polygon2D" parent="."]
color = Color(1, 0.2, 0.2, 0.3)
polygon = PackedVector2Array({walk})

[node name="Exits" type="Node2D" parent="."]

[node name="Entries" type="Node2D" parent="."]

[node name="ShaderLab" type="Node2D" parent="."]
script = ExtResource("fx_script")
time_of_day = {tod}
"""


def heights(sid: str, wm: np.ndarray, far_y: float, h: int) -> tuple:
    """Pip's height at far_y and at the bottom, from the depth map. On a ground plane, nearness (Depth Anything's
    relative inverse depth) grows in a straight line down the picture, and so does a standing figure's height; on
    the three slice screens, height came out at PER_NEAR times the walk area's nearness (1.12 to 1.16)."""
    d = np.asarray(Image.open(f"assets/screens/{sid}/{sid}_depth.png").convert("RGB"), float)[:, :, 0]
    rows = [(y, np.median(d[y][wm[y]])) for y in range(0, h, 4) if wm[y].sum() > 20]
    ys, ds = np.array(rows).T
    a, b = np.polyfit(ys, ds, 1)
    if a <= 0:  # not a ground plane after all: fall back on the marsh's line
        return round(max(30.0, 50 + (far_y - 265) * 0.26), 1), 260.0
    return (round(max(30.0, PER_NEAR * (a * far_y + b)), 1), round(max(60.0, PER_NEAR * (a * 1075 + b)), 1))


def walk_mask(tscn: str, size: tuple) -> np.ndarray:
    m = re.search(r'\[node name="WalkArea"[^\]]*\]\n(?:[^\[]*?\n)?polygon = PackedVector2Array\(([^)]*)\)', tscn)
    pts = np.array([float(v) for v in m.group(1).split(",")]).reshape(-1, 2).round().astype(np.int32)
    a = np.zeros((size[1], size[0]), np.uint8)
    cv2.fillPoly(a, [pts], 1)
    return a.astype(bool)


def big_pieces_out(path: str, sid: str, kind: str):
    """The mask without pieces bigger than MAX_SHARE of the picture, as a temp file, or None if nothing's left.
    SAM 3 often takes "reeds" or "grass" to mean every bit of ground cover; as a bottom-edge shape that would hide
    Pip across half the screen, so those are left to the depth map."""
    m = (np.array(Image.open(path).convert("L")) >= 128).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    big = [i for i in range(1, n) if st[i, 4] > MAX_SHARE * m.size]
    for i in big:
        m[lab == i] = 0
    if big:
        print(f"  {kind}: left {len(big)} piece(s) over {MAX_SHARE:.0%} of the picture to the depth map")
    if m.sum() < 64:
        return None
    out = os.path.join(tempfile.gettempdir(), f"{sid}_{kind}_kept.png")
    Image.fromarray(m * 255).save(out)
    return out


def joined_walk(paths: list, sid: str) -> str:
    """The walkable masks as one, with every sizeable piece joined to the biggest by a strip of BRIDGE px over
    the nearest gap, as a temp file. Paintings often break the path (a clearing beside a track that never meets
    it, as on the frog log), and walk_guess.py keeps only the biggest piece."""
    m = np.zeros(Image.open(paths[0]).size[::-1], np.uint8)
    for p in paths:
        m |= (np.array(Image.open(p).convert("L")) >= 128).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(m)
    pieces = sorted((i for i in range(1, n) if st[i, 4] >= MIN_PIECE * m.size), key=lambda i: -st[i, 4])
    if not pieces and n > 1:  # only small pieces (a festival crowd over the lanes): join them all
        pieces = sorted((i for i in range(1, n) if st[i, 4] >= 200), key=lambda i: -st[i, 4])
    if len(pieces) > 1:
        main = lab == pieces[0]
        for i in pieces[1:]:
            a = np.argwhere(main)[::97]
            b = np.argwhere(lab == i)[::97]
            d = ((a[:, None, :] - b[None, :, :]) ** 2).sum(-1)
            j, k = np.unravel_index(np.argmin(d), d.shape)
            (y0, x0), (y1, x1) = a[j], b[k]
            cv2.line(m, (int(x0), int(y0)), (int(x1), int(y1)), 1, BRIDGE)
            main |= lab == i
        print(f"  joined {len(pieces)} walkable pieces")
    for i in range(1, n):  # walk_guess.py drops pieces under 0.2% of the picture; keep the ones joined here
        if i in pieces:
            m[lab == i] = 1
    out = os.path.join(tempfile.gettempdir(), f"{sid}_walk_joined.png")
    Image.fromarray(m * 255).save(out)
    return out


def build(bulk: str, sid: str, spec: dict, painting: str, kind: str, story: str) -> bool:
    zpath = find_zip(bulk, sid, story, kind)
    if sid != story and zpath and zpath.endswith(f"/{story}_occ.zip"):
        zpath = None  # that zip is the normal painting's; the wide or tall one needs its own
    if not zpath:
        print(f"{sid}: skipped (no occ zip yet)")
        return False
    print(f"{sid} ({kind})")
    tmp = tempfile.mkdtemp()
    z = zipfile.ZipFile(zpath)
    for n in z.namelist():  # files inside may carry the story id; the tools want the scene id
        base = os.path.basename(n)
        if base.startswith(story + "_") and not base.startswith(sid + "_"):
            base = sid + base[len(story):]
        if base:
            open(os.path.join(tmp, base), "wb").write(z.read(n))
    auto = f"assets/screens/{sid}/auto"  # shapes from an earlier build go; their .import files keep their uids
    for f in os.listdir(auto) if os.path.isdir(auto) else []:
        if f.endswith(".png"):
            os.remove(os.path.join(auto, f))
    os.makedirs(f"assets/screens/{sid}", exist_ok=True)
    run("tools/depth/comfy_import.py", tmp, sid)
    shutil.rmtree(tmp)
    comfy = f"tools/depth/comfy/{sid}"
    os.remove(f"{comfy}/{sid}_depth_dav2l.png")  # the same picture as assets/screens/<id>/<id>_depth.png
    depth = Image.open(f"assets/screens/{sid}/{sid}_depth.png")
    Image.open(painting).convert("RGB").resize(depth.size, Image.LANCZOS).save(
        f"assets/screens/{sid}/{sid}_bg.jpg", quality=90)

    masks = {f[len(sid) + 6:-9]: os.path.join(comfy, f) for f in os.listdir(comfy)
             if f.startswith(f"{sid}_sam3_") and f.endswith("_mask.png")}
    for p in masks.values():  # wide masks can come back a pixel off the depth map's size
        m = Image.open(p)
        if m.size != depth.size:
            m.resize(depth.size, Image.NEAREST).save(p)
    nonempty = {k: p for k, p in masks.items() if (np.array(Image.open(p).convert("L")) >= 128).sum() > 500}
    for k, p in masks.items():  # the painting thread asks for every walkable word; most come back empty
        if k not in nonempty:
            os.remove(p)
    walks = [nonempty[k] for k in WALK if k in nonempty and k not in SKIP_WALK.get(sid, ())]
    if not walks:
        print(f"{sid}: no walkable surface in the masks ({', '.join(masks)}); skipped")
        return False

    tall = kind == "tall"
    scene = f"scenes/screens/{sid}.tscn"
    w, h = depth.size
    fill = {"id": sid, "story": story, "node": "".join(p.title() for p in sid.split("_")), "far_y": 265.0, "far_h": 50.0,
            "near_h": 260.0, "mark": MARK, "proposal": "true" if kind == "new" or sid != story else "false",
            "pip_x": w // 2, "pip_y": h - 200, "walk": f"0, 0, {w}, 0, {w}, {h}, 0, {h}",
            "tod": TIME.get(spec.get("time", "day"), 0.0)}
    open(scene, "w", encoding="utf-8", newline="\n").write(SKELETON.format(**fill))
    run("tools/depth/walk_guess.py", sid, "--write", "--from=" + joined_walk(walks, sid))

    for k, p in sorted(nonempty.items()):
        if k in WALK or k in NOT_SHAPES:  # a skipped walk word is no hide-Pip shape either
            continue
        kept = big_pieces_out(p, sid, k)
        if kept:
            run("tools/depth/mask_shapes.py", sid, k, kept, *(["--banks"] if "bank" in k else []))

    tscn = open(scene, encoding="utf-8").read()
    wm = walk_mask(tscn, (w, h))
    ys, xs = np.where(wm)
    far_y = float(ys.min()) + 20
    near_h = 260.0
    if tall:  # orthographic block-out depth (tools/screens/tall_depth.py): Pip keeps one size
        far_h = 260.0
    else:
        far_h, near_h = heights(sid, wm, far_y, h)
    tscn = re.sub(r"near_height = [\d.]+", f"near_height = {near_h}", tscn, count=1)
    # Pip starts on the walk area, near its middle and low down, but above the bottom exit strip (y 1024 up),
    # or he walks straight out when the screen is opened on its own (tests/test_screens.gd checks this).
    above = ys[ys < h - 76]
    row = int(np.percentile(above if above.size else ys, 75))
    cols = np.where(wm[row])[0]
    pip = (int(np.median(cols)), row)
    tscn = re.sub(r"far_y = [\d.]+", f"far_y = {far_y}", tscn, count=1)
    tscn = re.sub(r"far_height = [\d.]+", f"far_height = {far_h}", tscn, count=1)
    tscn = re.sub(r'(\[node name="Pip"[^\n]*\n)position = Vector2\([^)]*\)', rf"\1position = Vector2{pip}", tscn)
    open(scene, "w", encoding="utf-8", newline="\n").write(tscn)
    return True


# ---- exits ----

def read_links() -> tuple:
    links, variants = [], {}
    for ln in open("tools/screens/links.txt", encoding="utf-8"):
        ln = ln.split("#")[0].split()
        if not ln:
            continue
        if ln[0] == "variant":
            variants[ln[1]] = ln[2]
            continue
        links.append((ln[0], ln[1], "guess" in ln[2:], "oneway" in ln[2:]))
    return links, variants


def parse_end(s: str) -> tuple:
    p = s.split(":")
    return p[0], p[1], (float(p[2]) if len(p) > 2 else None)


INWARD = {"top": (0, 1), "bottom": (0, -1), "left": (1, 0), "right": (-1, 0)}


def zone(wm: np.ndarray, edge: str, frac, used=()) -> tuple:
    """(polygon points, entry point) for the walk area's end in that direction. A side exit leaves out the
    rows a top or bottom exit on the same screen takes, so two exits never overlap:
    on a painting whose path never reaches a side, the side exit would otherwise sit inside the bottom one."""
    h, w = wm.shape
    wm = wm.copy()
    ys0, xs0 = np.where(wm)
    pad = BAND + ENTRY_IN + 20
    if edge in ("left", "right"):
        if "bottom" in used:
            wm[max(0, ys0.max() - pad):] = False
        if "top" in used:
            wm[:ys0.min() + pad] = False
    if not wm.any():
        wm = np.zeros_like(wm)
        wm[ys0, xs0] = True
    ys, xs = np.where(wm)
    along, across = (ys, xs) if edge in ("top", "bottom") else (xs, ys)
    size = w if edge in ("top", "bottom") else h
    sign = -1 if edge in ("top", "left") else 1
    # Look for the extreme near the wanted fraction, within a window of a third of the edge.
    sel = np.ones_like(along, bool) if frac is None else np.abs(across - frac * size) < size / 6
    if not sel.any():
        sel = np.ones_like(along, bool)
    ext = (along[sel].max() if sign > 0 else along[sel].min())
    band = sel & (np.abs(along - ext) <= BAND)
    # Of the pieces in the band, keep the one nearest the fraction (or the biggest).
    lab_img = np.zeros_like(wm, np.uint8)
    lab_img[ys[band], xs[band]] = 1
    n, lab, st, cen = cv2.connectedComponentsWithStats(lab_img)
    if frac is None:
        pick = 1 + int(np.argmax(st[1:, 4]))
    else:
        c = cen[1:, 0] if edge in ("top", "bottom") else cen[1:, 1]
        pick = 1 + int(np.argmin(np.abs(c - frac * size)))
    x0, y0, bw, bh = st[pick, :4]
    x1, y1 = x0 + bw, y0 + bh
    # A walk area that narrows to a sliver at its end gave zones as small as 16 x 3 px, which Pip can walk
    # past; widen a thin zone to MIN_ACROSS along the edge, centred, inside the picture.
    if edge in ("top", "bottom") and bw < MIN_ACROSS:
        x0 = max(0, int(x0 + bw / 2 - MIN_ACROSS / 2)); x1 = min(w, x0 + MIN_ACROSS)
    if edge in ("left", "right") and bh < MIN_ACROSS:
        y0 = max(0, int(y0 + bh / 2 - MIN_ACROSS / 2)); y1 = min(h, y0 + MIN_ACROSS)
    if edge in ("top", "bottom") and bh < BAND:
        if edge == "top": y1 = y0 + BAND
        else: y0 = y1 - BAND
    if edge in ("left", "right") and bw < BAND:
        if edge == "left": x1 = x0 + BAND
        else: x0 = x1 - BAND
    bw, bh = x1 - x0, y1 - y0
    # Stretch the zone to the picture's edge when the walk area reaches it, so Pip can't slip past.
    if edge == "bottom" and y1 >= h - 8: y1 = h
    if edge == "top" and y0 <= 8: y0 = 0
    if edge == "left" and x0 <= 8: x0 = 0
    if edge == "right" and x1 >= w - 8: x1 = w
    poly = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    dx, dy = INWARD[edge]
    depth = (bh if edge in ("top", "bottom") else bw)
    ex, ey = cx + dx * (depth / 2 + ENTRY_IN), cy + dy * (depth / 2 + ENTRY_IN)
    # Nudge the entry onto the walk area if it fell off it.
    if not wm[int(min(max(ey, 0), h - 1)), int(min(max(ex, 0), w - 1))]:
        cand = np.argwhere(wm)
        far = ((cand[:, 0] - cy) * dy + (cand[:, 1] - cx) * dx) >= depth / 2 + 40
        cand = cand[far] if far.any() else cand
        k = np.argmin((cand[:, 0] - ey) ** 2 + (cand[:, 1] - ex) ** 2)
        ey, ex = cand[k]
    return poly, (int(ex), int(ey)), (dx, dy)


def write_exits(sid: str, outs: list) -> None:
    """outs: [(edge, frac, to_screen, to_entry, guess, variant)]"""
    scene = f"scenes/screens/{sid}.tscn"
    tscn = open(scene, encoding="utf-8").read()
    size = Image.open(f"assets/screens/{sid}/{sid}_depth.png").size
    wm = walk_mask(tscn, size)
    head, _, _ = tscn.partition('[node name="Exits"')
    tail = tscn[tscn.index('[node name="ShaderLab"'):]
    exits, entries = ['[node name="Exits" type="Node2D" parent="."]', ""], \
        ['[node name="Entries" type="Node2D" parent="."]', ""]
    seen = set()
    for edge, frac, to, to_edge, guess, out_only in outs:
        name = edge + (f"_{int(frac * 100)}" if frac is not None else "")
        poly, entry, (dx, dy) = zone(wm, edge, frac, {o[0] for o in outs if o[2]} - {edge})
        if to is None:  # only an arrival point, for a variant that leads here
            if name not in seen:
                seen.add(name)
                entries += [f'[node name="{name}" type="Marker2D" parent="Entries"]', f"position = Vector2{entry}",
                            'script = ExtResource("9_entry")', f"facing = Vector2({dx}, {dy})", ""]
            continue
        flat = ", ".join(f"{x}, {y}" for x, y in poly)
        exits += [f'[node name="{name}" type="Polygon2D" parent="Exits"]', "color = Color(0.2, 0.5, 1, 0.4)",
                  f"polygon = PackedVector2Array({flat})", 'script = ExtResource("8_exit")',
                  f'to_screen = "res://scenes/screens/{to}.tscn"', f'to_entry = &"{to_edge}"']
        if guess:
            exits.append("metadata/guess = true")
        exits.append("")
        if name not in seen:
            seen.add(name)
            entries += [f'[node name="{name}" type="Marker2D" parent="Entries"]', f"position = Vector2{entry}",
                        'script = ExtResource("9_entry")', f"facing = Vector2({dx}, {dy})", ""]
    open(scene, "w", encoding="utf-8", newline="\n").write(head + "\n".join(exits + entries) + "\n" + tail)


def link_all() -> list:
    built = sorted(f[:-5] for f in os.listdir("scenes/screens") if f.endswith(".tscn")
                   and MARK in open(f"scenes/screens/{f}", encoding="utf-8").read())
    links, variants = read_links()
    for s in built:  # <id>_wide and <id>_tall lead out where <id> does
        for suffix in ("_wide", "_tall"):
            if s.endswith(suffix):
                variants.setdefault(s, s[:-len(suffix)])
    outs = {s: [] for s in built}
    for a, b, guess, oneway in links:
        (sa, ea, fa), (sb, eb, fb) = parse_end(a), parse_end(b)
        name_a = ea + (f"_{int(fa * 100)}" if fa is not None else "")
        name_b = eb + (f"_{int(fb * 100)}" if fb is not None else "")
        if sa in outs and sb in outs:
            outs[sa].append((ea, fa, sb, name_b, guess, False))
            if not oneway:
                outs[sb].append((eb, fb, sa, name_a, guess, False))
            else:  # a one-way link still needs its arrival point on the target, even where it has no exit there
                outs[sb].append((eb, fb, None, None, False, True))
        for v, base in variants.items():  # a variant leads out where its base does
            if v in outs:
                if sa == base and sb in outs:
                    outs[v].append((ea, fa, sb, name_b, guess, True))
                    outs[sb].append((eb, fb, None, None, False, True))  # its arrival point, even with no base yet
                if sb == base and sa in outs and not oneway:
                    outs[v].append((eb, fb, sa, name_a, guess, True))
                    outs[sa].append((ea, fa, None, None, False, True))
    for s in built:
        write_exits(s, outs[s])
        print(f"{s}: exits {[(o[0], o[2]) for o in outs[s] if o[2]] or 'none yet'}")
    return built


INDEX = """[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/screen_index.gd" id="1_index"]

[node name="ScreenIndex" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_index")
screens = PackedStringArray({screens})
"""


def write_index(built: list) -> None:
    sp = specs()
    built = sorted(built, key=lambda s: sp.get(s, {}).get("order", 1e9))
    open("scenes/screens/index.tscn", "w", encoding="utf-8", newline="\n").write(
        INDEX.format(screens=", ".join(f'"{s}"' for s in built)))


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    bulk, ids = args[0], args[1:]
    if "--links-only" not in sys.argv:
        sp = specs()
        all_ids = scene_ids(bulk)
        for sid in ids or sorted(all_ids):
            if sid not in all_ids:
                print(f"{sid}: no painting")
                continue
            painting, kind, story = all_ids[sid]
            if story in sp and sp[story].get("shot") not in (None, "playable"):
                continue  # reveal, insert, establishing and layout stills aren't walked
            try:
                build(bulk, sid, sp.get(story, {}), painting, kind, story)
            except Exception as e:  # one bad screen shouldn't stop the batch, or be left half-built in the index
                print(f"{sid}: FAILED {e}")
                if os.path.exists(f"scenes/screens/{sid}.tscn") and not os.popen(
                        f"git ls-files scenes/screens/{sid}.tscn").read().strip():
                    os.remove(f"scenes/screens/{sid}.tscn")
    write_index(link_all())


if __name__ == "__main__":
    main()
