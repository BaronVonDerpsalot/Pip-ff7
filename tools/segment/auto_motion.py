"""Shader motion for a screen in one command: work out what should move, mask it, fill a clean plate under it,
pick each part's shader, and wire it into the screen's scene. Mike's only step is to look at the capture.
How it fits in, and what to check: docs/recipes/screens-shader-motion.md ("Fully automatic").

  python tools/segment/auto_motion.py <screen> [--scene <scene>] [--godot <godot binary>] [--depth <depth.png>]

<screen> names assets/screens/<screen>/: its painting is the one .jpg/.png there that isn't a depth map
(or <screen>_bg.jpg). Steps:
  1. Depth: <screen>_depth.png from /occlusion if the screen has one, else a rough one from MiDaS small on the
     CPU (depth_cpu.py). Only used to keep the far distance and the sky still and to find what stands up.
  2. Labels, by colour, depth and where things sit, with no vision model (so it runs anywhere, cloud CPU too):
       hang   foliage that comes in from the top or the sides above the horizon (tree canopies): pinned at
              its top, and its leaves glint as they turn (the sway shader's "glint")
       sway   foliage, flowers and grass in the lower part of the screen: pinned at its roots
       water  open water below the horizon (blue, smooth, a sizeable patch): ripples in place
       still  everything else, including anything far off (distant trees) and creepers on walls
     The thresholds are in LABELS below; a screen can override any of them in
     tools/segment/specs/<screen>_auto.json ({"hang": {"min_sat": 0.35}, ...}), which is also where hand
     boxes go when a label is wrong ("minus_boxes": [[x0, y0, x1, y1]] on that label).
  3. segment.py cuts the pieces and fills the plate (LaMa if installed, else OpenCV), from a spec this writes
     next to its masks in ../segment-env/out/<screen>_auto/ (spec.json; nothing generated lands in the repo
     except step 4's files and the scene).
  4. Copies what the manifest names (nothing else) to assets/screens/<screen>/motion/.
  5. With --godot: imports, and runs MotionToGame.build into scenes/screens/<scene>.tscn (default <screen>).
     Without it, it prints the Godot command to run.
Writes labels.jpg in that folder (blue water, green sway, yellow hang, grey = left still), the picture to
check before anything else.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys

import cv2
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

# Every threshold the labeller uses. Hue in degrees, saturation and value 0..1, depth 0..1 (near = 1), rows
# as a share of the painting's height from the top.
LABELS = {
    "far": {"depth_below": 0.38},              # this far off (or further), nothing moves: distant trees, sky
    "foliage": {"hue": [55, 165], "min_sat": 0.28, "min_val": 0.12,
                "shade_hue": [165, 222], "shade_max_val": 0.4},  # leaves in shadow go blue-green and dark
    "flowers": {"min_sat": 0.55, "min_val": 0.45, "near_foliage": 25},  # bright blooms among plants sway too
    # Thin stems and creepers are cut (opened by "split" px) so a canopy or bush comes apart from the ivy on a
    # wall next to it; then only whole clumps that sit in their band move, so no piece ends in a cut edge.
    "hang": {"split": 7, "top_within": 0.05, "touch_edge": 6, "min_area": 4000, "max_bottom": 0.6},
    # A clump taller than max_height (share of the screen) is a creeper up a post or wall: it is split again,
    # harder, until its bushes come apart from it, and whatever is still too tall stays still.
    "sway": {"split": 12, "top_below": 0.64, "share_below": 0.8, "min_area": 900, "max_height": 0.3},
    "water": {"hue": [180, 240], "min_sat": 0.2, "min_val": 0.3, "below_row": 0.45, "max_texture": 14,
              "min_area": 6000},
    "pad": 44,
    "keep_edge": 2,  # segment.py keeps the painting under each piece's outer 2 px, so leaves don't get a halo
}


def _disc(r):
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def _boxes(shape, boxes):
    m = np.zeros(shape, dtype=bool)
    for x0, y0, x1, y1 in boxes:
        m[y0:y1, x0:x1] = True
    return m


def _merge(base, over):
    out = json.loads(json.dumps(base))
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k].update(v)
        else:
            out[k] = v
    return out


def _clumps(mask, split):
    """Each clump of a mask with stems and creepers thinner than 2 x split px cut away (so a bush comes apart
    from the ivy beside it), as (its pixels, its stats). Growing them back by split + 1 afterwards restores
    the clump's own leaves without reaching back up the creeper."""
    cores = cv2.morphologyEx(mask.astype(np.uint8), cv2.MORPH_OPEN, _disc(split))
    n, labels, stats, _ = cv2.connectedComponentsWithStats(cores, connectivity=8)
    for i in range(1, n):
        yield labels == i, stats[i]


def find_painting(screen):
    d = os.path.join(REPO, "assets", "screens", screen)
    named = os.path.join(d, f"{screen}_bg.jpg")
    if os.path.exists(named):
        return named
    for f in sorted(os.listdir(d)):
        if f.lower().endswith((".jpg", ".png")) and "depth" not in f and "occ" not in f:
            return os.path.join(d, f)
    raise SystemExit(f"no painting in {d}")


def label(rgb, depth, cfg):
    """Masks for water, sway and hang, and the whole foliage mask (for the picture)."""
    H, W = depth.shape
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV).astype(np.float32)
    hue, sat, val = hsv[..., 0] * 2, hsv[..., 1] / 255, hsv[..., 2] / 255
    rows = np.repeat(np.arange(H)[:, None] / H, W, 1)
    near = depth > cfg["far"]["depth_below"]
    grey = cv2.cvtColor(rgb, cv2.COLOR_RGB2GRAY).astype(np.float32)
    # Local texture: how busy each spot is. Leaves are busy; water and walls are smooth.
    texture = np.sqrt(np.maximum(cv2.blur(grey * grey, (9, 9)) - cv2.blur(grey, (9, 9)) ** 2, 0))

    f = cfg["foliage"]
    foliage = (hue >= f["hue"][0]) & (hue <= f["hue"][1]) & (sat >= f["min_sat"]) & (val >= f["min_val"])
    foliage |= ((hue >= f["shade_hue"][0]) & (hue <= f["shade_hue"][1]) & (sat >= f["min_sat"])
                & (val >= f["min_val"]) & (val <= f["shade_max_val"]))
    fl = cfg["flowers"]
    blooms = (sat >= fl["min_sat"]) & (val >= fl["min_val"]) & ~foliage & (rows >= cfg["sway"]["top_below"])
    blooms &= cv2.dilate(foliage.astype(np.uint8), _disc(fl["near_foliage"])).astype(bool)
    plants = (foliage | blooms) & near
    plants = cv2.morphologyEx(plants.astype(np.uint8), cv2.MORPH_CLOSE, _disc(3)).astype(bool)
    plants = cv2.morphologyEx(plants.astype(np.uint8), cv2.MORPH_OPEN, _disc(1)).astype(bool)
    hc, sc = cfg["hang"], cfg["sway"]
    e = hc["touch_edge"]
    hang = np.zeros((H, W), bool)
    for i, (x, y, w, h, area) in _clumps(plants, hc["split"]):
        bottom = (y + h) / H
        if area >= hc["min_area"] and y / H <= hc["top_within"] and bottom <= hc["max_bottom"] \
                and (y <= e or x <= e or x + w >= W - e):
            hang |= i  # a canopy coming in from the top
    hang = cv2.dilate(hang.astype(np.uint8), _disc(hc["split"] + 1)).astype(bool) & plants
    sway = np.zeros((H, W), bool)

    def ground_clumps(mask, split):
        for i, (x, y, w, h, area) in _clumps(mask, split):
            grown = cv2.dilate(i.astype(np.uint8), _disc(split + 1)).astype(bool) & mask
            if h > sc["max_height"] * H:
                if split < 40:
                    yield from ground_clumps(grown, int(split * 1.6))
                continue
            # A clump on the ground: (nearly) all of it in the lower part of the screen.
            if area >= sc["min_area"] and (i & (rows >= sc["top_below"])).sum() >= sc["share_below"] * area:
                yield grown

    for clump in ground_clumps(plants & ~hang, sc["split"]):
        sway |= clump
    wc = cfg["water"]
    water = ((hue >= wc["hue"][0]) & (hue <= wc["hue"][1]) & (sat >= wc["min_sat"]) & (val >= wc["min_val"])
             & (rows >= wc["below_row"]) & (texture <= wc["max_texture"]) & near)
    water = cv2.morphologyEx(water.astype(np.uint8), cv2.MORPH_CLOSE, _disc(4))
    n, labels, stats, _ = cv2.connectedComponentsWithStats(water, connectivity=8)
    water = np.isin(labels, [i for i in range(1, n) if stats[i][4] >= wc["min_area"]])

    out = {"water": water, "sway": sway & ~water, "hang": hang & ~water}
    for name, m in out.items():
        g = cfg.get(name, {})
        if g.get("minus_boxes"):
            out[name] = m & ~_boxes(m.shape, g["minus_boxes"])
        if g.get("boxes"):
            out[name] = out[name] | (_boxes(m.shape, g["boxes"]) & plants)
    return out


def picture(rgb, masks, path):
    img = rgb.astype(np.float32) * 0.45 + 255 * 0.25
    tints = {"water": (60, 140, 255), "sway": (60, 220, 90), "hang": (240, 200, 40)}
    for name, m in masks.items():
        img[m] = rgb[m] * 0.45 + np.array(tints[name], np.float32) * 0.55
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(path, quality=88)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("screen")
    ap.add_argument("--scene", help="scene under scenes/screens/ to wire into (default: the screen's own)")
    ap.add_argument("--godot", help="Godot binary: also import and build the scene")
    ap.add_argument("--depth", help="depth map to use instead of the screen's own or MiDaS's")
    ap.add_argument("--out", help="working folder (default ../segment-env/out/<screen>_auto)")
    a = ap.parse_args()
    screen = a.screen
    cfg = LABELS
    over = os.path.join(HERE, "specs", f"{screen}_auto.json")
    if os.path.exists(over):
        cfg = _merge(cfg, json.load(open(over)))
        print(f"overrides from {os.path.relpath(over, REPO)}")
    out_dir = a.out or os.path.join(os.path.dirname(REPO), "segment-env", "out", f"{screen}_auto")
    os.makedirs(out_dir, exist_ok=True)

    painting = find_painting(screen)
    rgb = np.asarray(Image.open(painting).convert("RGB"))
    own_depth = os.path.join(REPO, "assets", "screens", screen, f"{screen}_depth.png")
    if a.depth or os.path.exists(own_depth):
        src = a.depth or own_depth
        print(f"depth: {os.path.relpath(src, REPO)}")
        dimg = Image.open(src)
        if dimg.mode == "RGBA":  # Godot depth maps may pack 16 bits as R (high) and G (low)
            r, g = np.asarray(dimg)[..., 0].astype(np.float32), np.asarray(dimg)[..., 1].astype(np.float32)
            depth = (r * 256 + g) / 65535.0
        else:
            depth = np.asarray(dimg.convert("L")).astype(np.float32) / 255.0
        depth = cv2.resize(depth, (rgb.shape[1], rgb.shape[0]))
    else:
        import depth_cpu

        print("depth: none for this screen, making a rough one with MiDaS small on the CPU")
        depth = depth_cpu.depth(rgb)
        Image.fromarray((depth * 255).astype(np.uint8)).save(os.path.join(out_dir, "depth_midas.png"))

    masks = label(rgb, depth, cfg)
    picture(rgb, masks, os.path.join(out_dir, "labels.jpg"))
    groups = {}
    for name, m in masks.items():
        share = m.mean() * 100
        print(f"{name}: {share:.1f}% of the screen")
        if share < 0.05:
            continue
        Image.fromarray(m.astype(np.uint8) * 255).save(os.path.join(out_dir, f"auto_{name}.png"))
        g = {"kind": name, "mask": os.path.abspath(os.path.join(out_dir, f"auto_{name}.png"))}
        if name == "water":
            g["flow"] = False
        groups[name] = g
    spec = {"painting": os.path.relpath(painting, REPO), "pad": cfg["pad"], "keep_edge": cfg["keep_edge"],
            "groups": groups}
    spec_path = os.path.join(out_dir, "spec.json")
    json.dump(spec, open(spec_path, "w"), indent=1)

    pieces_dir = os.path.join(out_dir, "pieces")
    subprocess.run([sys.executable, os.path.join(HERE, "segment.py"), spec_path, pieces_dir], check=True)

    manifest = json.load(open(os.path.join(pieces_dir, "manifest.json")))
    for p in manifest["pieces"]:
        if p["group"] == "hang":
            p["glint"] = True
    json.dump(manifest, open(os.path.join(pieces_dir, "manifest.json"), "w"), indent=1)
    dest = os.path.join(REPO, "assets", "screens", screen, "motion")
    os.makedirs(dest, exist_ok=True)
    files = ["manifest.json", "plate.png"] + [p["file"] for p in manifest["pieces"]]
    for w in manifest["water_masks"]:
        files += [w["file"]] + ([w["flow_map"]] if w.get("flow_map") else [])
    for f in files:
        if os.path.exists(os.path.join(pieces_dir, f)):
            shutil.copy(os.path.join(pieces_dir, f), os.path.join(dest, f))
    print(f"copied {len(files)} files to {os.path.relpath(dest, REPO)}")

    scene = a.scene or screen
    build = f'MotionToGame.build("{screen}", true, "{scene}")'
    if a.godot:
        subprocess.run([a.godot, "--headless", "--path", REPO, "--import"], check=False,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        runner = os.path.join(out_dir, "build_motion.gd")
        with open(runner, "w") as fh:
            fh.write("extends SceneTree\nfunc _initialize() -> void:\n\tprint(%s)\n\tquit()\n" % build)
        subprocess.run([a.godot, "--headless", "--path", REPO, "-s", runner], check=True)
    else:
        print(f"next: import, then run {build} (Ziva's execute_script, or a -s script headless)")
    print(f"check {os.path.join(out_dir, 'labels.jpg')} and a capture of the scene")


if __name__ == "__main__":
    main()
