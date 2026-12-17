#!/usr/bin/env python3
"""Compare the roads in a painting with the roads in its blockout.
usage: roads.py render_dir/<scene> road.npz out_prefix
Blockout road = pixels of index.png whose role is path or paving. Painting road = SAM 3 'road' | 'path' | 'street'.
Reports components (area >= 0.4 percent of the frame), exits (runs of road along the frame edge) and
overlap (IoU after a 15 px grow). Output: <out_prefix>.png (blockout | painting masks side by side), JSON on stdout."""
import sys, json, numpy as np
from PIL import Image
from scipy import ndimage as ndi
rd, rz, outp = sys.argv[1:4]
idx = np.asarray(Image.open(rd + "/index.png").convert("RGB")).astype(int)
k = ((idx[..., 0] - 128) // 3) + 40 * ((idx[..., 1] - 128) // 3)
roles = {o["k"]: o["role"] for o in json.load(open(rd + "/index.json"))}
road_k = [kk for kk, r in roles.items() if r in ("path", "paving")]
B = np.isin(k, road_k)
z = np.load(rz); P = z["road"] | z["path"] | z["street"]
def clean(m):
    m = ndi.binary_opening(m, iterations=2)
    lab, n = ndi.label(m); a = ndi.sum(m, lab, range(1, n + 1))
    return np.isin(lab, [i + 1 for i, v in enumerate(a) if v >= 0.004 * m.size])
B, P = clean(B), clean(P)
def comps(m): return int(ndi.label(m)[1])
def exits(m):
    n = 0
    for edge in (m[0, :], m[-1, :], m[:, 0], m[:, -1]):
        e = np.concatenate([[0], edge.astype(int), [0]]); n += int(((e[1:] - e[:-1]) == 1).sum())
    return n
Bg, Pg = ndi.binary_dilation(B, iterations=15), ndi.binary_dilation(P, iterations=15)
iou = float((Bg & Pg).sum() / max(1, (Bg | Pg).sum()))
res = {"blockout": {"components": comps(B), "exits": exits(B), "area": round(float(B.mean()), 3)},
       "painting": {"components": comps(P), "exits": exits(P), "area": round(float(P.mean()), 3)}, "iou_grown": round(iou, 2)}
img = np.zeros((768, 1344 * 2, 3), np.uint8)
img[:, :1344][B] = (80, 200, 255); img[:, 1344:][P] = (255, 190, 60)
Image.fromarray(img).resize((1344, 384)).save(outp + ".png")
print(json.dumps(res))
