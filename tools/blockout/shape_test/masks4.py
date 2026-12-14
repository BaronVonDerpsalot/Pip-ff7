#!/usr/bin/env python3
"""Exact object masks from the blockout id.png: project each target box centre, take the id colour there, mask every pixel of that colour.
usage: masks4.py spec.json cams.json render_dir out_dir view roles(comma)   -> out_dir/<view>_<role>.png (white = object, grown 6 px)"""
import json, sys, os
import numpy as np
from PIL import Image, ImageFilter
from count_stalls import proj
spec = json.load(open(sys.argv[1])); cams = json.load(open(sys.argv[2])); rd, out, view, roles = sys.argv[3:7]
os.makedirs(out, exist_ok=True)
idim = np.array(Image.open(f"{rd}/{view}/id.png").convert("RGB"))
H, W = idim.shape[:2]
spec = spec.get("specs", [spec])[0] if "boxes" not in spec else spec
for role in roles.split(","):
    m = np.zeros((H, W), bool)
    for b in spec["boxes"]:
        if b["role"] != role: continue
        x, y, z = proj(cams[view], [b["x"], b["y"] + b.get("h", 1) / 2, b["z"]])[:3]
        px, py = int(round(x)), int(round(y))
        if 0 <= px < W and 0 <= py < H and z > 0:
            c = idim[py, px]
            mm = (idim == c).all(axis=2)
            if c.any() and mm.sum() < (60000 if role == 'canopy' else 20000): m |= mm   # a huge area = the projected point hit the ground or a wall, not the object
    img = Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.MaxFilter(13))
    img.save(f"{out}/{view}_{role}.png"); print(view, role, int(m.sum()), "px")
