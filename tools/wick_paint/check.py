"""Automatic check of blockout paintings (THE-161): reject a painting when the layout is lost, a road is missing, the ground paints
red (or as a field of roofs), or the roads turn to asphalt. Needs paint_all.py's analyse outputs and the blockout renders.
  python3 check.py <renders_dir> <paint_dir> [out.json]       prints one line per painting, writes out.json
Measures (all against the blockout's own renders: depth.png, index.png + index.json):
- layout: Spearman rank correlation of Depth Anything's depth with the blockout depth, both at 96x55. Low = the painter moved things.
- roads: every road piece of the blockout (role path) that covers >= 0.3 % of the frame counts as lost when SAM 3's road|path masks
  (grown 8 px) cover under 30 % of it AND the painting put grass (over 40 % green) or roof tiles on it. SAM alone misses big paved
  courtyards, so it is never the only witness. roads_held / roads = the road count check (also catches a spoke painted in the wrong place).
- extra (warning only): SAM road pixels on blockout ground more than 30 px from any blockout road, as a share of the frame.
- red: share of ground, road and kerb pixels that are tile red (hue <= 22 or >= 340 degrees, saturation > 0.45, value > 0.25); over 0.25 rejects.
- asphalt: the road pixels' median saturation under 0.08 and median value under 0.65 (grey and dark; pale grey stone passes).
Thresholds come from the 21 ext4 paintings of 2026-12-17 (docs/recipes/painting-from-blockout.md, "One seed and an automatic check")."""
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
LAYOUT_MIN, ROAD_COV, ROAD_GREEN, RED_MAX, EXTRA_WARN, ASPH_S, ASPH_V = 0.80, 0.30, 0.40, 0.25, 0.06, 0.08, 0.65
def ranks(a):
    r = np.empty(a.size); r[np.argsort(a, kind="stable")] = np.arange(a.size); return r
def blockout(rd):
    idx = np.asarray(Image.open(rd + "/index.png").convert("RGB")).astype(int)
    meta = json.load(open(rd + "/index.json")); key = idx[..., 0] * 65536 + idx[..., 1] * 256 + idx[..., 2]
    k = np.zeros(key.shape, int); role = {}
    for o in meta:
        c = o["color"]; k[key == c[0] * 65536 + c[1] * 256 + c[2]] = o["k"]; role[o["k"]] = o["role"]
    dep = np.asarray(Image.open(rd + "/depth.png").convert("L")).astype(float)
    return k, role, dep
def check(rd, pp):
    k, role, bdep = blockout(rd); base = pp[:-4]
    pim = np.asarray(Image.open(pp).convert("HSV")).astype(float) / 255.0
    H, S, V = pim[..., 0] * 360, pim[..., 1], pim[..., 2]
    da = np.asarray(Image.open(base + ".da.png").convert("L").resize((1344, 768))).astype(float)
    small = lambda a: np.asarray(Image.fromarray(a.astype(np.uint8)).resize((96, 55), Image.BILINEAR)).astype(float).ravel()
    layout = float(np.corrcoef(ranks(small(bdep)), ranks(small(da)))[0, 1])
    z = np.load(base + ".road.npz"); P = z["road"] | z["path"] | (z["street"] if "street" in z else False); Pg = ndi.binary_dilation(P, iterations=8)
    green = (H > 55) & (H < 170) & (S > 0.25); red = ((H <= 22) | (H >= 340)) & (S > 0.45) & (V > 0.25)
    road_ks = [kk for kk, r in role.items() if r == "path"]; held = []; cov = {}
    for kk in road_ks:
        R = k == kk
        if R.mean() < 0.003: continue
        # lost = SAM sees no road there AND the painting put grass (or roof tiles) on it; SAM alone misses big paved courtyards
        c = float(Pg[R].mean()); g = float(green[R].mean()); rr = float(red[R].mean()); cov[kk] = (round(c, 2), round(g, 2))
        held.append(not (c < ROAD_COV and (g > ROAD_GREEN or rr > 0.3)))
    roadB = np.isin(k, [kk for kk, r in role.items() if r in ("path", "paving")])
    groundB = np.isin(k, [kk for kk, r in role.items() if r in ("ground", "outer")])
    far = ~ndi.binary_dilation(roadB, iterations=30)
    extra = float((P & groundB & far).mean())
    G = np.isin(k, [kk for kk, r in role.items() if r in ("ground", "outer", "path", "paving", "kerb")])
    redf = float(red[G].mean()) if G.any() else 0.0
    medS, medV = (float(np.median(S[roadB])), float(np.median(V[roadB]))) if roadB.any() else (1.0, 1.0)
    asph = medS < ASPH_S and medV < ASPH_V
    why = []
    if layout < LAYOUT_MIN: why.append("layout")
    if held and not all(held): why.append(f"roads {sum(held)}/{len(held)}")
    warn = ["extra paving"] if extra > EXTRA_WARN else []
    if redf > RED_MAX: why.append("red ground")
    if asph: why.append("asphalt")
    return {"layout": round(layout, 3), "roads": len(held), "roads_held": int(sum(held)), "road_cov": cov, "extra": round(extra, 3),
            "red": round(redf, 3), "road_s_v": [round(medS, 2), round(medV, 2)], "pass": not why, "why": why, "warn": warn}
if __name__ == "__main__":
    rd, pd = sys.argv[1], sys.argv[2]; res = {}
    for f in sorted(os.listdir(pd)):
        if not f.endswith(".png") or f.endswith(".da.png") or not os.path.exists(f"{pd}/{f[:-4]}.road.npz"): continue
        slug = f[:-4].rsplit("_s", 1)[0]
        r = check(f"{rd}/{slug}", f"{pd}/{f}"); res[f[:-4]] = r
        print(f"{f[:-4]:34s} {'PASS' if r['pass'] else 'REJECT':6s} layout {r['layout']:.2f} roads {r['roads_held']}/{r['roads']} extra {r['extra']:.3f} red {r['red']:.2f} roadSV {r['road_s_v']} {' '.join(r['why'])} {' '.join(r['warn'])}")
    if len(sys.argv) > 3: json.dump(res, open(sys.argv[3], "w"), indent=1)
