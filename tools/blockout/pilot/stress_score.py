"""Score the stress probe sheet. Truth = what the BLOCKOUT says: a Pip pixel is hidden if the blockout depth there is nearer than Pip.
(The painter drifts from the blockout, so absolute numbers are pessimistic; compare methods against each other.)
usage: stress_score.py probe.png spots.json blockout_depth.png bg.jpg cases.json out_prefix [methods,comma,separated]"""
import sys, json, numpy as np, cv2
probe, spots_f, depth_f, bg_f, cases_f, outp = sys.argv[1:7]
methods = (sys.argv[7] if len(sys.argv) > 7 else "none,blockout depth,raw painting depth,windowed 8-62,windowed 8-46 + ground pick,windowed + SAM shapes").split(",")
P = cv2.imread(probe); spots = json.load(open(spots_f)); cases = json.load(open(cases_f)); CW = CH = 360
bg = cv2.imread(bg_f); bd = cv2.resize(cv2.imread(depth_f, 0), (1920, 1080), interpolation=cv2.INTER_LINEAR).astype(np.float32) / 255
s_px = 8 + (1 - bd) * 54
def crop(img, p):
    x = int(np.clip(p[0] - CW // 2, 0, 1920 - CW)); y = int(np.clip(p[1] - CH + 60, 0, 1080 - CH)); return img[y:y + CH, x:x + CW], (x, y)
def mask(a, b): return cv2.medianBlur((np.abs(a.astype(int) - b.astype(int)).max(2) > 30).astype(np.uint8), 5) > 0
rows = []
for i, sp in enumerate(spots):
    bgc, (x0, y0) = crop(bg, sp["pos"]); cols = [P[i * CH:(i + 1) * CH, c * CW:(c + 1) * CW] for c in range(len(methods))]
    m0 = mask(cols[0], bgc); n = int(m0.sum())
    if n < 200: rows.append(dict(sp, n=n, truth=None)); continue
    truth = m0 & (s_px[y0:y0 + CH, x0:x0 + CW] < sp["depth_m"] - 0.15)
    r = dict(sp, n=n, truth=float(truth.sum() / n), methods={})
    for c in range(1, len(methods)):
        hid = m0 & ~mask(cols[c], bgc)
        r["methods"][methods[c]] = dict(hidden=float(hid.sum() / n), false_hide=float((hid & ~truth).sum() / n), missed=float((truth & ~hid).sum() / n))
    rows.append(r)
json.dump(rows, open(outp + "_scores.json", "w"), indent=1)
bad = {k for k, v in cases.items() if v.get("invalid")}
ok = [r for r in rows if r["truth"] is not None and r["case"] not in bad]
print("%-30s %s" % ("method", "mean |hidden-truth|  false-hide  missed  (over %d spots, cases flagged invalid left out: %s)" % (len(ok), sorted(bad))))
for m in methods[1:]:
    e = np.mean([abs(r["methods"][m]["hidden"] - r["truth"]) for r in ok]); f = np.mean([r["methods"][m]["false_hide"] for r in ok]); ms = np.mean([r["methods"][m]["missed"] for r in ok])
    print("%-30s %5.1f%%   %5.1f%%   %5.1f%%" % (m, 100 * e, 100 * f, 100 * ms))
print("\ncase kind   truth% | " + " | ".join(m[:14] for m in methods[1:]))
for r in rows:
    if r["truth"] is None: print(r["case"], r["kind"], "Pip off frame or too small"); continue
    print("%s %-6s %5.0f | " % (r["case"], r["kind"], 100 * r["truth"]) + " | ".join("%5.0f" % (100 * r["methods"][m]["hidden"]) for m in methods[1:]))
# contact sheets of the 'behind' spots, 6 cases a sheet
beh = [i for i, s in enumerate(spots) if s["kind"] == "behind"]
for part in range(2):
    ids = beh[part * 6:(part + 1) * 6]
    sheet = np.vstack([np.hstack([P[i * CH:(i + 1) * CH, c * CW:(c + 1) * CW][40:340, 40:320] for c in range(len(methods))]) for i in ids])
    cv2.imwrite("%s_behind_%d.png" % (outp, part + 1), cv2.resize(sheet, None, fx=0.55, fy=0.55, interpolation=cv2.INTER_AREA))
