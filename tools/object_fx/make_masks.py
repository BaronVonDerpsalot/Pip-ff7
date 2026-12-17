#!/usr/bin/env python3
"""Stand-in object masks for the per-object motion effects test (docs/plans/object-effects.md).

These masks come from colour rules on the Pond Square painting, NOT from SAM 3 (the cloud can't reach the model;
the real masks come from tools/segment/bench). They are only here so the shaders have something to chew on.
Each effect gets a PNG: R = mask (soft edge), G = 0 at the object's top edge to 1 at its bottom edge (per connected
object), B = a random per-object phase. The lantern PNG also carries a blurred halo in the alpha-free second file.

  python3 tools/object_fx/make_masks.py <painting.png> <out_dir>
"""
import sys
import numpy as np, cv2
from PIL import Image
SRC, OUT = sys.argv[1], sys.argv[2]
im=cv2.cvtColor(np.array(Image.open(SRC).convert('RGB')),cv2.COLOR_RGB2BGR)
h,w=im.shape[:2]; H=cv2.cvtColor(im,cv2.COLOR_BGR2HSV); hh,ss,vv=[H[...,i].astype(int) for i in range(3)]
yy,xx=np.mgrid[:h,:w]; S=1344/896
def clean(m,k=3,minarea=60,close=5):
    m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((k,k),np.uint8))
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((close,close),np.uint8))
    n,l,st,_=cv2.connectedComponentsWithStats(m); o=np.zeros_like(m)
    for i in range(1,n):
        if st[i,4]>=minarea:o[l==i]=255
    return o
# water: blue inside the pond ellipse
pond=((hh>85)&(hh<115)&(ss>70)&(vv>70)&(xx>230*S)&(xx<730*S)&(yy>185*S)&(yy<325*S)).astype(np.uint8)*255
pond=clean(pond,3,400,7)
# trees: round canopies in the distance (green, upper band)
tree=((hh>30)&(hh<75)&(ss>60)&(vv<175)&(yy<93*S)&(yy>25*S)&(((xx>480*S)&(xx<535*S))|((xx>580*S)&(xx<650*S))|((xx>685*S)&(xx<755*S))|((xx>770*S)&(xx<860*S)))).astype(np.uint8)*255
tree=clean(tree,3,300,9)
# lanterns: bright warm boxes on poles
lan=((hh>5)&(hh<35)&(ss>45)&(vv>135)&(((xx>560*S)&(xx<590*S)&(yy>55*S)&(yy<95*S))|((xx>740*S)&(xx<770*S)&(yy>60*S)&(yy<100*S))|((xx>832*S)&(xx<860*S)&(yy>62*S)&(yy<100*S))|((xx>210*S)&(xx<255*S)&(yy>160*S)&(yy<205*S)))).astype(np.uint8)*255
lan=clean(lan,3,40,5)
# awnings: teal/green stripes
awn=((hh>60)&(hh<100)&(ss>60)&(vv>80)&(((xx>300*S)&(xx<480*S)&(yy>195*S)&(yy<245*S))|((xx>360*S)&(xx<450*S)&(yy>95*S)&(yy<115*S)))).astype(np.uint8)*255
awn=clean(awn,3,150,7)
# grass/bushes foreground: green lower band
gr=((hh>30)&(hh<75)&(ss>70)&(yy>330*S)&((yy>400*S)|(xx<290*S)|(xx>650*S))).astype(np.uint8)*255
gr=clean(gr,3,800,9)
pond[awn>0]=0
M=dict(water=pond,tree=tree,lantern=lan,awning=awn,grass=gr)

rng = np.random.default_rng(7)
def pack(m):
    n, lab, st, _ = cv2.connectedComponentsWithStats((m > 0).astype(np.uint8))
    g = np.zeros_like(m, np.float32); b = np.zeros_like(m, np.float32)
    for i in range(1, n):
        x, y, bw, bh, _a = st[i]
        sel = lab == i
        g[sel] = ((np.mgrid[:m.shape[0], :m.shape[1]][0][sel] - y) / max(bh, 1)).clip(0, 1)
        b[sel] = rng.random()
    soft = cv2.GaussianBlur(m, (0, 0), 1.2)
    return cv2.merge([(b * 255).astype(np.uint8), (g * 255).astype(np.uint8), soft])  # BGR: R=soft mask
import os
os.makedirs(OUT, exist_ok=True)
for k, m in M.items():
    cv2.imwrite(os.path.join(OUT, f"mask_{k}.png"), pack(m))
cv2.imwrite(os.path.join(OUT, "halo_lantern.png"), cv2.GaussianBlur(M["lantern"], (0, 0), 14))
cv2.imwrite(os.path.join(OUT, "painting.jpg"), im, [cv2.IMWRITE_JPEG_QUALITY, 90])
