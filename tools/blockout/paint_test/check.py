#!/usr/bin/env python3
"""Accept-or-flag check on one painting of a board scene, plus the walk area with the accepted objects' base lines carved out.
Same rule as tools/blockout/pilot/objects_pipeline.py (blockout-to-screen.md, "Confidence-gated occluder masks"), generalised to board scenes whose
spec boxes carry `obj` (the object a piece belongs to) and `case` (its kind). Accepts a SAM 3 text mask only when two independent signals back it:
  SAM and depth agree (IoU >= agree) and SAM sits on the silhouette (IoU >= keep), or SAM on the silhouette >= 0.55 and SAM/depth >= 0.35, and the area is 0.4..2.5x the silhouette.
Everything else is flagged with a reason and a cut-out for a hand mask (queue entry, wand tool).
Walk area: ground plane pixels inside the ground ellipse or a path, outside every standing object's footprint (as to_screen.py); then, for each accepted object,
its mask and a strip of Pip's foot radius below its base line (the mask's lowest pixel in each column) are removed, so Pip never stands on the line that decides behind or in front.
usage: check.py spec.json render_dir painting.png da.png sam.npz out_dir [--agree 0.6] [--keep 0.35]
Writes: report.json, masks/<obj>.png (1344x768 grey, accepted only), overlay.png, walk.png (blockout walk area, carved area), flagged/<obj>_cutout.png, base_lines.json."""
import sys, os, json, math, argparse
import numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from index_decode import load_index

ap = argparse.ArgumentParser()
for n in ("spec", "render_dir", "painting", "da", "sam", "out"): ap.add_argument(n)
ap.add_argument("--agree", type=float, default=0.6); ap.add_argument("--keep", type=float, default=0.35)
ap.add_argument("--sil", action="store_true", help="use the blockout silhouette as the shape of objects SAM/depth could not confirm (THE-161: the user judged those outlines correct)")
ap.add_argument("--drift", action="store_true", help="accept SAM's own mask for an object the painter drifted off its outline (plausible size, depth agrees)")
ap.add_argument("--samfirst", action="store_true", help="trust SAM: every SAM component of a blockout kind that stands off the ground by depth and is not on the road becomes an occluder, whatever the blockout says (THE-161)")
ap.add_argument("--extra", help="sam_extra.py output (generic props SAM 3 found that the blockout may lack): added as occluders where no blockout object stands")
ap.add_argument("--road", help="analyse output (road, path masks): extras lying on the road are dropped")
ap.add_argument("--pip-height", type=float, default=1.2); ap.add_argument("--pip-radius", type=float, default=0.35)
a = ap.parse_args()
os.makedirs(a.out + "/masks", exist_ok=True); os.makedirs(a.out + "/flagged", exist_ok=True)
spec = json.load(open(a.spec))["specs"][0]; cam = spec["camera"]; near, far = cam["near"], cam["far"]
R = a.render_dir.rstrip("/") + "/"
K, ij = load_index(R); H, W = K.shape
oid_of = {e["k"]: e["oid"] for e in ij}; role_of = {e["k"]: e["role"] for e in ij}
boxes = {b["oid"]: b for b in spec["boxes"]}
bd = np.asarray(Image.open(R + "depth.png").convert("L")).astype(np.float32) / 255; s_b = (1 - bd) * (far - near) + near
img = cv2.resize(cv2.imread(a.painting), (W, H))
da = cv2.resize(np.asarray(Image.open(a.da).convert("L")).astype(np.float32) / 255, (W, H))
SAM = np.load(a.sam)

# ---- camera maths (as to_screen.py) ----
p = math.radians(cam["pitch"]); yw = math.radians(cam.get("yaw", 0)); t = np.array(cam["target"], float); d = cam["dist"]
off = np.array([math.cos(p) * math.sin(yw), math.sin(p), math.cos(p) * math.cos(yw)]) * d
pos = t + off; fwd = -off / d; right = np.cross(fwd, [0, 1, 0]); right /= np.linalg.norm(right); up = np.cross(right, fwd)
tanv = math.tan(math.radians(cam["fov"]) / 2); tanh = tanv * W / H
def project(P):
    v = np.array(P, float) - pos; z = v @ fwd
    return ((v @ right) / (z * tanh) * 0.5 + 0.5) * W, (0.5 - (v @ up) / (z * tanv) * 0.5) * H, z
uu, vv = np.meshgrid((np.arange(W) + 0.5) / W * 2 - 1, 1 - (np.arange(H) + 0.5) / H * 2)
dirs = fwd + uu[..., None] * tanh * right + vv[..., None] * tanv * up
with np.errstate(all="ignore"): sg = -pos[1] / dirs[..., 1]
okg = (dirs[..., 1] < -1e-4) & (sg > 0)
X = np.where(okg, pos[0] + sg * dirs[..., 0], np.nan); Z = np.where(okg, pos[2] + sg * dirs[..., 2], np.nan)
def local(b, X, Z):
    th = math.radians(b["yaw"]); dx, dz = X - b["x"], Z - b["z"]
    return dx * math.cos(th) - dz * math.sin(th), dx * math.sin(th) + dz * math.cos(th)
def inside(b, X, Z, grow=0.0):
    lx, lz = local(b, X, Z)
    if b["shape"] in ("cyl", "ellipse"): return (lx / (b["w"] / 2 + grow)) ** 2 + (lz / (b["d"] / 2 + grow)) ** 2 <= 1
    return (np.abs(lx) <= b["w"] / 2 + grow) & (np.abs(lz) <= b["d"] / 2 + grow)

# ---- ground plane in 1/s, and Depth Anything fitted to the blockout ground ----
gk = [e["k"] for e in ij if e["role"] in ("ground", "outer")]
gm = np.isin(K, gk) & (bd > 0.02)
if gm.sum() < 4000: gm |= np.isin(K, [e["k"] for e in ij if e["role"] in ("path", "paving")]) & (bd > 0.02)
n_, lab, st, _ = cv2.connectedComponentsWithStats(gm.astype(np.uint8)); gm = lab == (1 + np.argmax(st[1:, 4]))
ys, xs = np.mgrid[0:H, 0:W]; Xm = np.stack([xs[gm] / W, ys[gm] / H, np.ones(gm.sum())], 1); y = 1 / s_b[gm]
pp, *_ = np.linalg.lstsq(Xm, y, rcond=None); inv = pp[0] * xs / W + pp[1] * ys / H + pp[2]; s_g = np.where(inv > 1e-4, 1 / np.maximum(inv, 1e-4), 1e4)
x = 1 / s_b[gm]; yy = da[gm]; keep = np.ones(len(x), bool)
for _ in range(6):
    A = np.stack([x[keep], np.ones(keep.sum())], 1); (ca, cb), *_ = np.linalg.lstsq(A, yy[keep], rcond=None); res = np.abs(yy - (ca * x + cb)); keep = res < np.percentile(res, 80)
s_da = np.clip(ca / np.maximum(da - cb, 1e-3), near, 200)
fit_r = float(np.corrcoef(1 / s_b[gm], da[gm])[0, 1])

# ---- objects ----
objs = []
for ob in sorted({b.get("obj") for b in boxes.values() if b.get("obj")}):
    ks = [k for k, o in oid_of.items() if boxes[o].get("obj") == ob]
    S = np.isin(K, ks)
    if S.sum() < 150: continue
    objs.append(dict(kind=boxes[oid_of[ks[0]]]["case"], S=S, name=ob))
def iou(m1, m2):
    u = (m1 | m2).sum(); return float((m1 & m2).sum() / u) if u else 0.0
# Rows of joined houses come back from SAM 3 as one mask. Give every pixel to the nearest object of the same kind (a distance transform
# per object), so each object only keeps its own share of a merged mask (THE-161, 2026-12-18).
owner = {}
for kind in {o["kind"] for o in objs}:
    group = [o for o in objs if o["kind"] == kind]
    dist = np.stack([cv2.distanceTransform((~o["S"]).astype(np.uint8), cv2.DIST_L2, 3) for o in group])
    nearest = dist.argmin(0)
    for i, o in enumerate(group): owner[o["name"]] = nearest == i
# ---- cross-reference: is each blockout object really where the painting drew it? (THE-161, the user's ask) ----
# Edge strength of the painting (colour and Depth Anything) is sampled along each silhouette contour, shifted over a +-48 px grid. An object the painter
# drew where the blockout put it has strong edges at shift 0; a drifted one peaks at another shift; one the painter left out has no edge peak anywhere.
gl = cv2.GaussianBlur(cv2.cvtColor(img, cv2.COLOR_BGR2LAB).astype(np.float32), (0, 0), 1.5)
gcol = np.hypot(sum(cv2.Sobel(gl[..., c], cv2.CV_32F, 1, 0) for c in range(3)), sum(cv2.Sobel(gl[..., c], cv2.CV_32F, 0, 1) for c in range(3)))
dg = cv2.GaussianBlur(da, (0, 0), 1.5); gdep = np.hypot(cv2.Sobel(dg, cv2.CV_32F, 1, 0), cv2.Sobel(dg, cv2.CV_32F, 0, 1))
edge = gcol / np.percentile(gcol, 95) + gdep / np.percentile(gdep, 95)
XR = {}
SH = np.arange(-48, 49, 4)
for o in objs:
    cs = cv2.findContours(o["S"].astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0]
    pts = np.concatenate([c[:, 0, :] for c in cs]); pts = pts[::max(1, len(pts) // 600)]
    G = np.zeros((len(SH), len(SH)))
    for iy, dy in enumerate(SH):
        for ix, dx in enumerate(SH):
            G[iy, ix] = edge[np.clip(pts[:, 1] + dy, 0, H - 1), np.clip(pts[:, 0] + dx, 0, W - 1)].mean()
    far = np.hypot(*np.meshgrid(SH, SH)) >= 28
    base = float(np.median(G[far])); s0 = float(G[len(SH) // 2, len(SH) // 2]); iy, ix = np.unravel_index(G.argmax(), G.shape)
    XR[o["name"]] = dict(kind=o["kind"], s0=round(s0, 2), best=round(float(G.max()), 2), base=round(base, 2), r0=round(s0 / max(base, 1e-3), 2),
                         rbest=round(float(G.max()) / max(base, 1e-3), 2), shift=[int(SH[ix]), int(SH[iy])], contour_px=len(pts),
                         bbox=[int(o["S"].any(0).argmax()), int(o["S"].any(1).argmax()), int(W - o["S"].any(0)[::-1].argmax()), int(H - o["S"].any(1)[::-1].argmax())])
json.dump(XR, open(a.out + "/xref.json", "w"), indent=1)
report = []; flagged = []; sheet = img.copy(); accepted = {}
for o in objs:
    S = o["S"]; ring = cv2.dilate(S.astype(np.uint8), np.ones((41, 41), np.uint8)) > 0
    ssz = int(S.sum()); sam = np.zeros_like(S)
    for key in SAM.files:
        if key.split("__")[0] != o["kind"]: continue
        km = SAM[key]
        if km.sum() == 0: continue
        nn, lab = cv2.connectedComponents(km.astype(np.uint8))
        for i in range(1, nn):
            c = lab == i
            # a component over 15% of the frame is a failed prompt (it grabbed the floor), unless it sits on this object's own silhouette
            # (a big near house can fill 20% of the frame: THE-161)
            if c.sum() >= 0.15 * H * W and (c & S).sum() / max(1, S.sum()) < 0.6: continue
            if c.sum() > 120 and (c & ring).sum() / min(c.sum(), ring.sum()) > 0.5: sam |= c
    gap = 0.8 + 0.04 * s_g
    dep = (s_da < s_g - gap) & ring
    dep = cv2.morphologyEx(dep.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0
    sam_in = sam & ring & owner[o["name"]]
    r = dict(object=o["name"], kind=o["kind"], silhouette_px=ssz, sam_px=int(sam_in.sum()), depth_px=int(dep.sum()),
             iou_sam_depth=round(iou(sam_in, dep), 2), iou_sam_sil=round(iou(sam_in, S), 2), area_ratio=round(float(sam_in.sum() / max(ssz, 1)), 2))
    if ((r["iou_sam_depth"] >= a.agree and r["iou_sam_sil"] >= a.keep or r["iou_sam_sil"] >= 0.55 and r["iou_sam_depth"] >= 0.35) and 0.4 <= r["area_ratio"] <= 2.5):
        r["status"] = "accepted"; accepted[o["name"]] = (sam_in, S)
        Image.fromarray((cv2.GaussianBlur(sam_in.astype(np.uint8) * 255, (0, 0), 1.0))).save("%s/masks/%s.png" % (a.out, o["name"]))
        sheet[sam_in] = (sheet[sam_in] * 0.45 + np.array((0, 200, 0)[::-1]) * 0.55).astype(np.uint8)
    elif a.drift and r["sam_px"] > 300 and 0.3 <= r["area_ratio"] <= 3.0 and r["iou_sam_depth"] >= 0.35:
        # the painter drifted the object off its outline but SAM found it, and depth agrees: SAM's own mask is the shape
        r["status"] = "accepted"; r["shape"] = "sam-drift"; accepted[o["name"]] = (sam_in, S)
        Image.fromarray((cv2.GaussianBlur(sam_in.astype(np.uint8) * 255, (0, 0), 1.0))).save("%s/masks/%s.png" % (a.out, o["name"]))
        sheet[sam_in] = (sheet[sam_in] * 0.45 + np.array((255, 0, 200)[::-1]) * 0.55).astype(np.uint8)
    elif a.sil and ssz > 150 and XR[o["name"]]["r0"] >= 1.5 and XR[o["name"]]["r0"] >= 0.7 * XR[o["name"]]["rbest"]:
        # the painting passed the layout check, so the blockout silhouette is the object; slightly closed and feathered
        sm = cv2.morphologyEx(S.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)) > 0
        r["status"] = "accepted"; r["shape"] = "silhouette"; accepted[o["name"]] = (sm, S)
        Image.fromarray((cv2.GaussianBlur(sm.astype(np.uint8) * 255, (0, 0), 1.0))).save("%s/masks/%s.png" % (a.out, o["name"]))
        sheet[sm] = (sheet[sm] * 0.45 + np.array((200, 120, 0)[::-1]) * 0.55).astype(np.uint8)
    else:
        r["status"] = "flagged"; why = []
        if r["sam_px"] == 0: why.append("SAM found nothing")
        elif r["iou_sam_sil"] < a.keep: why.append("SAM mask is not where the blockout put the object")
        if not 0.4 <= r["area_ratio"] <= 2.5 and r["sam_px"]: why.append("SAM mask size is off")
        if r["iou_sam_depth"] < a.agree: why.append("SAM and depth disagree")
        if a.sil and XR[o["name"]]["r0"] < 1.5 or a.sil and XR[o["name"]]["r0"] < 0.7 * XR[o["name"]]["rbest"]: why.append("painting has no edge along the blockout outline (drifted or left out)")
        r["why"] = "; ".join(why)
        ys_, xs_ = np.where(ring); x0, x1, y0, y1 = xs_.min(), xs_.max() + 1, ys_.min(), ys_.max() + 1
        cut = img[y0:y1, x0:x1].copy(); cv2.drawContours(cut, cv2.findContours(S[y0:y1, x0:x1].astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0], -1, (0, 0, 255), 1)
        cv2.imwrite("%s/flagged/%s_cutout.png" % (a.out, o["name"]), cut)
        flagged.append(dict(object=o["name"], kind=o["kind"], bbox=[int(x0), int(y0), int(x1), int(y1)], why=r["why"]))
        cv2.drawContours(sheet, cv2.findContours(S.astype(np.uint8), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)[0], -1, (0, 0, 255), 2)
    cx, cy = [int(v.mean()) for v in np.where(S)[::-1]]
    cv2.putText(sheet, o["name"], (cx - 10, cy), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 2); cv2.putText(sheet, o["name"], (cx - 10, cy), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 0, 0), 1)
    report.append(r)

# ---- SAM first: any SAM component of a blockout kind that stands up by depth and is off the road is an occluder, blockout or not ----
resolved = set()
if a.samfirst:
    RD0 = np.load(a.road) if a.road else None
    road0 = (RD0["road"] | RD0["path"]) if RD0 is not None else np.zeros((H, W), bool)
    gap_all = 0.8 + 0.04 * s_g; dep_all = s_da < s_g - gap_all
    have = np.zeros((H, W), bool)
    for m_, _ in accepted.values(): have |= m_
    kinds = {o["kind"] for o in objs}; sf = np.zeros((H, W), bool); n_sf = 0
    # the blockout's kinds, then the shared noun list (sam_extra.py output, tools/wick_paint/sam_nouns.json): nouns the model paints that the blockout never asked for
    src = [(key.split("__")[0], SAM[key]) for key in SAM.files if key.split("__")[0] in kinds]
    if a.extra: EXN = np.load(a.extra); src += [("n_" + k, EXN[k]) for k in EXN.files]
    for kd, km_ in src:
        if km_.sum() == 0: continue
        nn, lab = cv2.connectedComponents(km_.astype(np.uint8))
        for i in range(1, nn):
            c = lab == i; ar = int(c.sum())
            if ar < 400 or ar > 0.25 * H * W: continue
            if (c & have).sum() / ar > 0.4 or (c & road0).sum() / ar > 0.35 or dep_all[c].mean() < 0.4: continue
            n_sf += 1; nm = "sam_%s_%d" % (kd, n_sf); c = cv2.morphologyEx(c.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)) > 0
            report.append(dict(object=nm, kind=kd, silhouette_px=ar, sam_px=ar, depth_px=int(dep_all[c].sum()), iou_sam_depth=round(float(dep_all[c].mean()), 2), iou_sam_sil=1.0, area_ratio=1.0, status="accepted", shape="sam-first"))
            accepted[nm] = (c, c); have |= c; sf |= c
            Image.fromarray((cv2.GaussianBlur(c.astype(np.uint8) * 255, (0, 0), 1.0))).save("%s/masks/%s.png" % (a.out, nm))
            sheet[c] = (sheet[c] * 0.45 + np.array((255, 200, 0)[::-1]) * 0.55).astype(np.uint8)
    # a flagged blockout object that SAM-first masks cover (over 25% of its silhouette) is resolved: no walk cut for it
    for o in objs:
        if o["name"] not in accepted and (sf & cv2.dilate(o["S"].astype(np.uint8), np.ones((41, 41), np.uint8)).astype(bool)).sum() >= 0.25 * o["S"].sum(): resolved.add(o["name"])

# ---- generic props SAM found that no blockout object explains (bench, signboard, statue, ...): extra occluders (THE-161, from the segmentation survey) ----
if a.extra and not a.samfirst:
    EX = np.load(a.extra); RD = np.load(a.road) if a.road else None
    road = (RD["road"] | RD["path"]) if RD is not None else np.zeros((H, W), bool)
    allS = np.zeros((H, W), bool)
    for o in objs: allS |= cv2.dilate(o["S"].astype(np.uint8), np.ones((21, 21), np.uint8)) > 0
    cand = []
    for noun in EX.files:
        nn, lab, st, _ = cv2.connectedComponentsWithStats(EX[noun].astype(np.uint8))
        for i in range(1, nn):
            c = lab == i; ar = int(c.sum())
            if ar < 500 or ar > 0.08 * H * W: continue
            if (c & allS).sum() / ar > 0.3 or (c & road).sum() / ar > 0.35: continue
            cand.append((ar, noun, c))
    cand.sort(key=lambda t: -t[0]); kept = []
    for ar, noun, c in cand:
        if any((c & k[2]).sum() / min(ar, k[0]) > 0.4 for k in kept): continue
        kept.append((ar, noun, c))
    for i, (ar, noun, c) in enumerate(kept):
        nm = "extra_%s_%d" % (noun, i + 1); c = cv2.morphologyEx(c.astype(np.uint8), cv2.MORPH_CLOSE, np.ones((5, 5), np.uint8)) > 0
        report.append(dict(object=nm, kind="extra", silhouette_px=ar, sam_px=ar, depth_px=0, iou_sam_depth=1.0, iou_sam_sil=1.0, area_ratio=1.0, status="accepted", shape="extra"))
        accepted[nm] = (c, c)
        Image.fromarray((cv2.GaussianBlur(c.astype(np.uint8) * 255, (0, 0), 1.0))).save("%s/masks/%s.png" % (a.out, nm))
        sheet[c] = (sheet[c] * 0.45 + np.array((255, 0, 200)[::-1]) * 0.55).astype(np.uint8)
        cv2.putText(sheet, nm, (int(np.where(c)[1].mean()) - 10, int(np.where(c)[0].mean())), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (255, 255, 255), 1)

# ---- walk area from the blockout (as to_screen.py), then the base lines of accepted objects ----
walk = np.zeros((H, W), bool)
for b in spec.get("walk_boxes", spec["boxes"]):   # walk_boxes: the board's own ground and roads, when the blockout was extended for painting (wick_paint/mk_all.py)
    if b["role"] in ("ground", "path"): walk |= inside(b, X, Z)
blocked = np.zeros_like(walk)
for b in spec["boxes"]:
    if b["role"] in ("outer", "ground", "paving", "path", "kerb", "bank", "door", "log", "roof", "awning", "canopy", "deck"): continue
    if b["h"] > 0.3 or (b["role"] == "water" and b["w"] > 5): blocked |= inside(b, X, Z, a.pip_radius)
walk &= okg & ~blocked
walk = cv2.morphologyEx(walk.astype(np.uint8), cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
n_, lab, st, _ = cv2.connectedComponentsWithStats(walk)
walk = (lab == (1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA])))) if n_ > 1 else walk.astype(bool)
walk0 = walk.copy()
# A walkable pixel drawn behind an object we have no accepted shape for would show Pip in front of it: cut those out (THE-161).
# Floor pixels the object's silhouette covers in screen space are exactly "behind it", so its silhouette, grown a little for painting drift, goes.
for o in objs:
    if o["name"] not in accepted and o["name"] not in resolved: walk &= ~(cv2.dilate(o["S"].astype(np.uint8), np.ones((9, 9), np.uint8)) > 0)
walk = walk.astype(bool); n_, lab, st, _ = cv2.connectedComponentsWithStats(walk.astype(np.uint8))
if n_ > 1: walk = lab == (1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA])))
walk_safe = walk.copy()
# Pip's foot radius in pixels, at a row
def foot_px(row, col):
    Pf = np.array([X[row, col], 0, Z[row, col]])
    if not np.isfinite(Pf).all(): return 6
    fx, fy, _ = project(Pf); hx, hy, _ = project(Pf + [0, a.pip_height, 0]); hpx = fy - hy
    return max(3, int(round(a.pip_radius / a.pip_height * hpx * math.sin(p))) + 2)
carve = np.zeros((H, W), bool); base_lines = {}; stood_on = 0
for name, (m, S) in accepted.items():
    cols = np.where(m.any(0))[0]
    base = {int(c): int(np.where(m[:, c])[0].max()) for c in cols}
    rows = np.array(list(base.values())); ground_y = int(np.median(rows))
    strip = np.zeros((H, W), bool)
    for c, rb in base.items():
        rr = foot_px(min(rb, H - 1), c); strip[max(rb - 1, 0):min(rb + rr, H), c] = True
    c_obj = m | strip
    carve |= c_obj
    sy = np.where(S)[0]; foot_rows = np.where(S)[0] >= np.percentile(sy, 90)
    base_lines[name] = dict(groundY=ground_y, base_row_range=[int(rows.min()), int(rows.max())], columns=[int(cols.min()), int(cols.max())],
                            depth=round(float(np.median(s_b[S][foot_rows])), 1), area_px=int(m.sum()), polyline=[[c, base[c]] for c in sorted(base)[::6]])
stood_on = int((walk0 & carve).sum())
walk = walk_safe & ~carve
walk = cv2.morphologyEx(walk.astype(np.uint8), cv2.MORPH_OPEN, np.ones((3, 3), np.uint8)) > 0
for r in report:
    if r["status"] == "accepted": r.update(base_lines[r["object"]]); r.pop("polyline", None)
vis = img.copy(); vis[walk0 & ~walk] = (vis[walk0 & ~walk] * 0.4 + np.array([0, 0, 255]) * 0.6).astype(np.uint8)
vis[walk] = (vis[walk] * 0.6 + np.array([255, 180, 0]) * 0.4).astype(np.uint8)
for name, bl in base_lines.items():
    pts = np.array(bl["polyline"], np.int32).reshape(-1, 1, 2); cv2.polylines(vis, [pts], False, (0, 255, 0), 2)
cv2.imwrite(a.out + "/walk.png", vis); cv2.imwrite(a.out + "/overlay.png", sheet)
json.dump(report, open(a.out + "/report.json", "w"), indent=1); json.dump(flagged, open(a.out + "/flagged.json", "w"), indent=1); json.dump(base_lines, open(a.out + "/base_lines.json", "w"))
Image.fromarray((walk * 255).astype(np.uint8)).save(a.out + "/walk_carved.png"); Image.fromarray((walk0 * 255).astype(np.uint8)).save(a.out + "/walk_blockout.png")

# ---- game-ready data (1920x1080): the carved walk polygon, Pip's scale, and each accepted object's base line as an Occluder `edge` ----
GW, GH = 1920, 1080; sx, sy = GW / W, GH / H
def to_poly(m):
    m = m.astype(np.uint8); n_, lab, st, _ = cv2.connectedComponentsWithStats(m)
    if n_ < 2: return []
    m = (lab == 1 + int(np.argmax(st[1:, cv2.CC_STAT_AREA]))).astype(np.uint8)
    cnts, hier = cv2.findContours(m, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_SIMPLE)
    outer = max([ci for ci, h in zip(cnts, hier[0]) if h[3] < 0], key=cv2.contourArea)
    poly = [tuple(int(v) for v in q[0]) for q in cv2.approxPolyDP(outer, 2.0, True)]
    for ci, h in zip(cnts, hier[0]):
        if h[3] >= 0 and cv2.contourArea(ci) > 1500:   # a hole: cut a slit from the outer edge so one polygon holds it
            hole = [tuple(int(v) for v in q[0]) for q in cv2.approxPolyDP(ci, 2.0, True)]
            i, j = min(((i, j) for i in range(len(poly)) for j in range(len(hole))), key=lambda ij: (poly[ij[0]][0] - hole[ij[1]][0]) ** 2 + (poly[ij[0]][1] - hole[ij[1]][1]) ** 2)
            hr = hole[j:] + hole[:j + 1]; poly = poly[:i + 1] + hr + [poly[i]] + poly[i + 1:]
    return poly
ys_w, xs_w = np.nonzero(walk)
def pip_px(row, col):
    Pf = np.array([X[row, col], 0, Z[row, col]]); fx, fy, _ = project(Pf); hx, hy, _ = project(Pf + [0, a.pip_height, 0]); return fy, fy - hy
def row_pt(row):
    cs = xs_w[ys_w == row]; return cs[len(cs) // 2] if len(cs) else int(np.median(xs_w))
scale = {}
if len(ys_w):
    far_row, near_row = int(np.percentile(ys_w, 2)), int(np.percentile(ys_w, 99))
    try:
        fy0, fh0 = pip_px(far_row, row_pt(far_row)); fy1, fh1 = pip_px(near_row, row_pt(near_row))
        scale = dict(far_y=round(fy0 * sy, 1), far_height=round(fh0 * sy, 1), near_y=round(fy1 * sy, 1), near_height=round(fh1 * sy, 1))
    except Exception: pass
screen = dict(walk_area=[(round(x * sx), round(y * sy)) for x, y in to_poly(walk)], walk_area_blockout_only=[(round(x * sx), round(y * sy)) for x, y in to_poly(walk0)], scale=scale, camera_elevation=cam["pitch"],
              occluders=[dict(object=nm, kind=next(r["kind"] for r in report if r["object"] == nm), mask=f"masks/{nm}.png", ground_y=round(bl["groundY"] * sy), depth_m=bl["depth"],
                              edge=[(round(c * sx), round(r_ * sy)) for c, r_ in bl["polyline"]]) for nm, bl in base_lines.items()])
json.dump(screen, open(a.out + "/screen.json", "w"))
summ = dict(objects=len(objs), accepted=len(accepted), flagged=len(flagged), walk_blockout_pct=round(100 * walk0.mean(), 1), walk_carved_pct=round(100 * walk.mean(), 1),
            walk_px_on_accepted_objects=stood_on, walk_removed_pct=round(100 * (1 - walk.sum() / max(walk0.sum(), 1)), 1), da_fit_r=round(fit_r, 2))
json.dump(summ, open(a.out + "/summary.json", "w"))
print(json.dumps(summ))
for r in report: print("%-12s %-9s sam/depth %.2f sam/sil %.2f area x%.2f  %s" % (r["object"], r["status"], r["iou_sam_depth"], r["iou_sam_sil"], r["area_ratio"], r.get("why", "")))
