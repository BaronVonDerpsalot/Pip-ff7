#!/usr/bin/env python3
"""Make the FLUX guides for each view render_views.gd wrote: depth stretched to the model's own range, and edges from colour plus depth.
usage: guides.py <views_dir>   writes v<i>_g_depth.png and v<i>_g_edges.png beside the renders."""
import sys, glob, os, numpy as np, cv2
d = sys.argv[1]
for f in sorted(glob.glob(f"{d}/v*_depth.png")):
    v = os.path.basename(f).split("_")[0]
    dep = cv2.imread(f, cv2.IMREAD_GRAYSCALE).astype(float)
    m = cv2.imread(f"{d}/{v}_uvb.png")[..., 0] > 128   # cv2 is BGR: channel 0 is the "on the model" flag
    lo, hi = dep[m].min(), dep[m].max()
    g = np.where(m, 40 + 215 * (dep - lo) / max(hi - lo, 1), 0).astype(np.uint8)
    cv2.imwrite(f"{d}/{v}_g_depth.png", cv2.cvtColor(g, cv2.COLOR_GRAY2BGR))
    col = cv2.imread(f"{d}/{v}_color.png", cv2.IMREAD_GRAYSCALE)
    e = cv2.Canny(cv2.GaussianBlur(col, (3, 3), 0), 40, 110) | cv2.Canny(g, 8, 24)
    cv2.imwrite(f"{d}/{v}_g_edges.png", cv2.cvtColor(e, cv2.COLOR_GRAY2BGR))
