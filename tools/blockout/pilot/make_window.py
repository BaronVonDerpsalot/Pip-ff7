"""Writes the painting's depth (fitted to the blockout ground, then windowed) for one near/far window, as a 1920x1080 PNG.
Usage (from the pilot scratch dir): python3 make_window.py NEAR FAR OUTDIR TAG"""
import sys, json, numpy as np
from PIL import Image
wn, wf, out, tag = float(sys.argv[1]), float(sys.argv[2]), sys.argv[3], sys.argv[4]
c = json.load(open('pond_fit.spec.json'))['specs'][0]['camera']; near, far = c['near'], c['far']
gm = np.load('ground_mask.npy')
bd = np.asarray(Image.open('out_pond_fit/sgecbsi/depth.png').convert('L')).astype(np.float32) / 255
da = np.asarray(Image.open('da/sunR_s101.png').convert('L')).astype(np.float32) / 255
s_b = (1 - bd) * (far - near) + near
x = 1 / s_b[gm]; y = da[gm]; keep = np.ones(len(x), bool)
for _ in range(6):
    A = np.stack([x[keep], np.ones(keep.sum())], 1); (a, b), *_ = np.linalg.lstsq(A, y[keep], rcond=None)
    res = np.abs(y - (a * x + b)); keep = res < np.percentile(res, 80)
s_da = np.clip(a / np.maximum(da - b, 1e-3), near, 200)
w = np.clip(1 - (s_da - wn) / (wf - wn), 0, 1)
Image.fromarray((w * 255).astype(np.uint8)).resize((1920, 1080), Image.BILINEAR).save(f'{out}/pond_square_depth_da_{tag}.png')
