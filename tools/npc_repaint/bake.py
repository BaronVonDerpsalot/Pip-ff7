#!/usr/bin/env python3
"""Bake the paintings of every side back onto a model's own texture, using the texel map render_views.gd wrote.
usage: bake.py <views_dir> <paint_dir> <original_texture.png> <out.png> [--coverage cov.png] [--power N] [--erode PX]
Each painted pixel goes to the texel it shows, weighted by how squarely that surface faced the camera (so the
side view wins on the flank); a few pixels in from the outline are skipped in case the painting drifted.
Texels no view saw are filled from their painted neighbours (push-pull), so seams and undersides don't show the old texture."""
import sys, glob, os, numpy as np, cv2
vd, pd, tex_f, out = sys.argv[1:5]
POW = float(sys.argv[sys.argv.index("--power") + 1]) if "--power" in sys.argv else 4.0
ER = int(sys.argv[sys.argv.index("--erode") + 1]) if "--erode" in sys.argv else 7
tex = cv2.imread(tex_f)
Ht, Wt = tex.shape[:2]
acc = np.zeros((Ht * Wt, 3)); wsum = np.zeros(Ht * Wt)
for f in sorted(glob.glob(f"{pd}/v*_paint.png")):
    v = os.path.basename(f).split("_")[0]
    p = cv2.imread(f).astype(float)
    a = cv2.imread(f"{vd}/{v}_uva.png").astype(np.int64)[..., ::-1]   # to RGB
    b = cv2.imread(f"{vd}/{v}_uvb.png").astype(np.int64)[..., ::-1]
    m = cv2.erode((b[..., 2] > 128).astype(np.uint8), np.ones((ER, ER), np.uint8)) > 0
    u = (a[..., 0] * 256 + a[..., 1]) / 65535.0; t = (a[..., 2] * 256 + b[..., 0]) / 65535.0
    x = np.clip((u * Wt).astype(int), 0, Wt - 1); y = np.clip((t * Ht).astype(int), 0, Ht - 1)
    w = (b[..., 1] / 255.0) ** POW
    k = m & (w > 0.02)
    idx = (y * Wt + x)[k]
    np.add.at(acc, idx, p[k] * w[k, None]); np.add.at(wsum, idx, w[k])
cov = wsum.reshape(Ht, Wt) > 1e-4
img = np.where(cov[..., None], acc.reshape(Ht, Wt, 3) / np.maximum(wsum.reshape(Ht, Wt, 1), 1e-9), 0)
# push-pull fill of the texels nobody saw
levels = [(img * cov[..., None], cov.astype(float))]
while min(levels[-1][1].shape) > 4:
    c, w = levels[-1]
    levels.append((cv2.resize(c, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA), cv2.resize(w, None, fx=0.5, fy=0.5, interpolation=cv2.INTER_AREA)))
fill_c, fill_w = levels[-1]
for c, w in reversed(levels[:-1]):
    up_c = cv2.resize(fill_c, (w.shape[1], w.shape[0]), interpolation=cv2.INTER_LINEAR)
    up_w = cv2.resize(fill_w, (w.shape[1], w.shape[0]), interpolation=cv2.INTER_LINEAR)
    a_ = np.clip(w, 0, 1)[..., None]
    fill_c = c + up_c * (1 - a_); fill_w = w + up_w * (1 - np.clip(w, 0, 1))
res = fill_c / np.maximum(fill_w[..., None], 1e-6)
res = np.where(cov[..., None], img, res)
cv2.imwrite(out, np.clip(res, 0, 255).astype(np.uint8))
if "--coverage" in sys.argv: cv2.imwrite(sys.argv[sys.argv.index("--coverage") + 1], cov.astype(np.uint8) * 255)
print(out, "covered %.0f%% of the texture" % (100 * cov.mean()))
