"""Measure how clear each road is in the depth render: median grey-level step across its edge (road pixel vs ground pixel 3 px away)."""
import sys, numpy as np
sys.path.insert(0, "/home/user/Pip-ff7/tools/blockout/paint_test")
from index_decode import load_index
from PIL import Image
def steps(d):
    idx, meta = load_index(d); dep = np.array(Image.open(d + "/depth.png").convert("L")).astype(float)
    gk = [m["k"] for m in meta if m["role"] in ("ground", "outer")]; out = {}
    for m in meta:
        if m["role"] != "path": continue
        pm = idx == m["k"]
        if pm.sum() < 800: continue
        diffs = []
        for dx, dy in ((3, 0), (-3, 0), (0, 3), (0, -3)):
            sh = np.roll(np.roll(pm, dy, 0), dx, 1); sd = np.roll(np.roll(dep, dy, 0), dx, 1); sg = np.roll(np.roll(np.isin(idx, gk), dy, 0), dx, 1)
            sel = pm & sg & ~sh
            sel[:4] = sel[-4:] = False; sel[:, :4] = sel[:, -4:] = False
            diffs.append(np.abs(dep[sel] - sd[sel]))
        a = np.concatenate(diffs)
        out[m["oid"]] = (float(np.median(a)) if a.size else 0.0, float(np.percentile(a, 25)) if a.size else 0.0, int(a.size))
    return out
if __name__ == "__main__":
    for d in sys.argv[1:]: print(d.split("/")[-2], {k: tuple(round(x, 1) for x in v) for k, v in steps(d).items()})
