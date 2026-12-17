"""Read render.gd's index.png into an array of piece numbers k (0 = nothing). New renders list each piece's exact colour in index.json
("color"); older ones used (k & 255, k >> 8, 0), which lost pieces 1-12 (see render.gd)."""
import json, numpy as np
from PIL import Image
def load_index(render_dir):
    img = np.asarray(Image.open(render_dir.rstrip("/") + "/index.png").convert("RGB")).astype(int)
    meta = json.load(open(render_dir.rstrip("/") + "/index.json"))
    if not meta or "color" not in meta[0]: return img[..., 0] + 256 * img[..., 1], meta
    cols = np.array([m["color"] for m in meta]); ks = np.array([m["k"] for m in meta])
    flat = img.reshape(-1, 3); uniq, inv = np.unique(flat, axis=0, return_inverse=True)
    d = np.abs(uniq[:, None, :] - cols[None, :, :]).max(2)
    best = d.argmin(1); out = np.where(d.min(1) <= 2, ks[best], 0)
    return out[inv.reshape(img.shape[:2])], meta
