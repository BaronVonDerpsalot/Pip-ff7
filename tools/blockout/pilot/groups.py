import json, numpy as np
from PIL import Image
OCC = {"wall","roof","stall","awning","post","trunk","canopy","stone","barrel","crate","lamp","fence"}
def load(scene_dir, spec_path):
    spec = json.load(open(spec_path))["specs"][0]
    idx = np.asarray(Image.open(scene_dir + "/index.png").convert("RGB")).astype(int)
    k = idx[..., 0] + 256 * idx[..., 1]
    meta = json.load(open(scene_dir + "/index.json"))
    boxes = spec["boxes"]  # meta k-1 aligned with boxes (no kenney skips)
    assert len(meta) == len(boxes)
    items = [(m["k"], b) for m, b in zip(meta, boxes) if b["role"] in OCC]
    # union by xz distance
    par = list(range(len(items)))
    def f(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for i, (_, a) in enumerate(items):
        for j, (_, b) in enumerate(items):
            if j <= i: continue
            ra, rb = a["role"], b["role"]
            kind = lambda r: {"wall":"house","roof":"house","stall":"stall","awning":"stall","post":"stall","trunk":"tree","canopy":"tree","stone":"fountain","barrel":"barrel","crate":"crate","lamp":"lamp","fence":"fence"}[r]
            if kind(ra) != kind(rb): continue
            if kind(ra) in ("barrel","crate","fence"): continue
            if (a["x"]-b["x"])**2 + (a["z"]-b["z"])**2 < 2.3**2: par[f(i)] = f(j)
    groups = {}
    for i, (kk, b) in enumerate(items): groups.setdefault(f(i), []).append((kk, b))
    out = []
    for g in groups.values():
        kind = {"wall":"house","roof":"house","stall":"stall","awning":"stall","post":"stall","trunk":"tree","canopy":"tree","stone":"fountain","barrel":"barrel","crate":"crate","lamp":"lamp","fence":"fence"}[g[0][1]["role"]]
        ks = [kk for kk, _ in g]
        m = np.isin(k, ks)
        if m.sum() < 150: continue
        ys, xs = np.nonzero(m)
        out.append({"kind": kind, "oids": [b["oid"] for _, b in g], "mask": m, "bbox": [int(xs.min()), int(ys.min()), int(xs.max()), int(ys.max())], "area": int(m.sum()), "xz": [g[0][1]["x"], g[0][1]["z"]]})
    return out, k
