#!/usr/bin/env python3
"""Where should the stalls be, and is something stall-like (red or white striped awning) there?
usage: count_stalls.py specs.json cams.json paint_dir out_dir      (paint_dir/<view>.png)
Projects each stall awning of the spec through the view's camera (same maths as render.gd), then tests a window
around it for striped red-white pixels. Also writes <view>_marked.png with circles (green = found, red = nothing there).
A colour test, not SAM (see sam_count.py): dark awnings and red roofs fool it; check the marked images by eye.
`proj` is imported by sam_count.py."""
import json, sys, math, os
import numpy as np
from PIL import Image, ImageDraw

W, H = 1344, 768


def proj(c, P):
    """Project a world point through a view camera {pitch, yaw, dist, fov, ty, tz} as render.gd builds it."""
    p, y = math.radians(c["pitch"]), math.radians(c["yaw"])
    t = np.array([0, c["ty"], c.get("tz", 0)], float)
    pos = t + c["dist"] * np.array([math.cos(p) * math.sin(y), math.sin(p), math.cos(p) * math.cos(y)])
    f = t - pos; f /= np.linalg.norm(f)
    r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r)
    u = np.cross(r, f)
    d = np.array(P, float) - pos
    xc, yc, zc = d @ r, d @ u, d @ f
    ty = math.tan(math.radians(c["fov"]) / 2); tx = ty * W / H
    return W / 2 + xc / zc / tx * W / 2, H / 2 - yc / zc / ty * H / 2, zc


def main():
    spec = json.load(open(sys.argv[1]))["specs"]; cams = json.load(open(sys.argv[2])); pd, out = sys.argv[3:5]
    os.makedirs(out, exist_ok=True)
    for sp in spec:
        k = sp["id"]; im = Image.open(f"{pd}/{k}.png").convert("RGB"); a = np.asarray(im).astype(int)
        R, G, B = a[..., 0], a[..., 1], a[..., 2]
        red = (R > 140) & (G < 90) & (B < 90); white = (R > 190) & (G > 190) & (B > 180)
        d = ImageDraw.Draw(im); res = []
        for b in [b for b in sp["boxes"] if b["role"] == "stall"]:
            x, y, z = proj(cams[k], [b["x"], 2.1, b["z"]])
            if not (0 <= x < W and 0 <= y < H):
                res.append("off-frame"); continue
            rad = int(max(30, 2400 / z)); x0, x1, y0, y1 = int(max(0, x - rad)), int(min(W, x + rad)), int(max(0, y - rad)), int(min(H, y + rad))
            ok = red[y0:y1, x0:x1].sum() > 25 and white[y0:y1, x0:x1].sum() > 25
            res.append("found" if ok else "nothing")
            d.ellipse([x - rad, y - rad, x + rad, y + rad], outline=(0, 255, 0) if ok else (255, 0, 0), width=3)
        im.save(f"{out}/{k}_marked.png")
        print(k, "stalls in frame:", sum(r != "off-frame" for r in res), "| found:", res.count("found"), "| nothing:", res.count("nothing"))


if __name__ == "__main__":
    main()
