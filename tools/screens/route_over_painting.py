"""Move a painting's route without losing the painting: the init image for a reroll.

Takes the v1 painting, paints out its old route (the walkable SAM masks from its
occlusion zip, filled from the blurred surroundings), then lays the new route,
pools and hummocks from route_layouts.py over it with soft edges. bulk_paint.py
--layout <out> --denoise ~0.9 then repaints only inside <id>_mask.png (old and new
route, widened), keeping v1's reeds, banks and framing everywhere else. Mike picked this over the flat sketch
rerolls (2026-12-10).

    python tools/screens/route_over_painting.py --v1 <dir> --occ <dir> --out <dir> [--only ids]
"""
import argparse
import io
import os
import zipfile

import numpy as np
from PIL import Image, ImageFilter

import route_layouts as rl

WALK = ("dirt_path", "wooden_boardwalk", "footbridge", "stepping_stones", "wooden_deck")
KEEP = [rl.GRASS, rl.SKY, rl.FAR]


def walk_mask(zpath, size):
    m = np.zeros(size[::-1], bool)
    with zipfile.ZipFile(zpath) as z:
        for n in z.namelist():
            if any(f"_sam3_{w}_mask" in n for w in WALK):
                im = Image.open(io.BytesIO(z.read(n))).convert("L").resize(size)
                m |= np.asarray(im) > 127
    return m


def fill(img, hole):
    """Fill the hole from its surroundings: normalised blur, coarse to fine."""
    a = np.asarray(img).astype(np.float32)
    keep = (~hole).astype(np.float32)
    out = a.copy()
    todo = hole.copy()
    for r in (12, 24, 48, 96, 192):
        w = Image.fromarray((keep * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))
        num = np.stack([np.asarray(Image.fromarray((a[..., c] * keep).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) for c in range(3)], -1)
        den = np.asarray(w, np.float32)[..., None] / 255.0
        est = num / np.maximum(den, 1e-3)
        ok = todo & (den[..., 0] > 0.05)
        out[ok] = est[ok]
        todo &= ~ok
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--v1", required=True); ap.add_argument("--occ", required=True)
    ap.add_argument("--out", required=True); ap.add_argument("--only")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    for sid, spec in rl.LAYOUTS.items():
        if a.only and sid not in a.only.split(","):
            continue
        img = Image.open(os.path.join(a.v1, sid + ".png")).convert("RGB")
        size = img.size
        hole = walk_mask(os.path.join(a.occ, sid + "_occ.zip"), size)
        hole = np.asarray(Image.fromarray(hole.astype(np.uint8) * 255).filter(ImageFilter.MaxFilter(15))) > 0
        base = fill(img, hole)
        # only the route itself (path, planks, stones, props): v1 keeps its own pools and banks
        route = [(k, v) for k, v in spec if k in ("path", "plank", "stones")]
        lay = np.asarray(rl.layout(route, with_reeds=False, soften=False).resize(size, Image.NEAREST)).astype(np.float32)
        new = np.ones(lay.shape[:2], bool)
        for c in KEEP:
            new &= ~np.all(np.abs(lay - np.array(c)) < 3, -1)
        alpha = np.asarray(Image.fromarray(new.astype(np.uint8) * 255).filter(ImageFilter.GaussianBlur(10)), np.float32)[..., None] / 255.0
        out = base * (1 - alpha) + lay * alpha
        Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).save(os.path.join(a.out, sid + ".png"))
        # repaint only round the old and new routes; the rest of v1 stays as it was
        m = Image.fromarray(((hole | new) * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(61)).filter(ImageFilter.GaussianBlur(20))
        m.save(os.path.join(a.out, sid + "_mask.png"))
        print(sid)


if __name__ == "__main__":
    main()
