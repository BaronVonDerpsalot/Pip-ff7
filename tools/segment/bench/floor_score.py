import json, numpy as np, glob, os
from PIL import Image
R="/home/user/rt"
FLOOR={"outer","ground","path"}
def gt(sc):
    d=f"{R}/renders/{sc}_raised/"+{"market_square":"sd56f9v","old_willow":"sr1epnq","toads_gate":"s15wp4k"}[sc]
    idx=json.load(open(d+"/index.json")); im=np.array(Image.open(d+"/index.png").convert("RGB")).astype(int)
    fl=np.zeros(im.shape[:2],bool); ig=np.zeros(im.shape[:2],bool)
    for e in idx:
        m=(np.abs(im-np.array(e["color"])).sum(2)<=2)
        if e["role"] in FLOOR: fl|=m
        elif e["role"]=="kerb": ig|=m
    return fl,ig
def load(f,n,thr,H,W):
    z=np.load(f); 
    if n+"_s" not in z: return np.zeros((H,W),bool)
    out=np.zeros((H,W),bool)
    for s,m in zip(z[n+"_s"],z[n+"_m"]):
        if s>=thr: out|=np.unpackbits(m)[:H*W].reshape(H,W).astype(bool)
    return out
res={}
for sc in ["market_square","old_willow","toads_gate"]:
  fl,ig=gt(sc)
  for v in ["A_raised_d70","E_raised_d70_end60"]:
    f=f"{R}/floor/{sc}__{v}.npz"
    if not os.path.exists(f): continue
    H,W=1344//1,0
    img=Image.open(f"{R}/paint/{sc}__{v}.png"); W,H=img.size
    g=np.array(Image.fromarray(fl.astype(np.uint8)*255).resize((W,H),Image.NEAREST))>0
    i=np.array(Image.fromarray(ig.astype(np.uint8)*255).resize((W,H),Image.NEAREST))>0
    for thr in (0.3,0.4,0.5):
      for combo in (("ground",),("grass","path","paving"),("ground","grass","path","paving")):
        p=np.zeros((H,W),bool)
        for n in combo: p|=load(f,n,thr,H,W)
        keep=~i
        inter=(p&g&keep).sum(); uni=((p|g)&keep).sum()
        res[(sc,v,thr,"+".join(combo))]=(inter/uni, inter/max(g[keep].sum(),1), inter/max(p[keep].sum(),1))
import collections
agg=collections.defaultdict(list)
for (sc,v,thr,c),x in res.items(): agg[(thr,c)].append(x)
for k,v in sorted(agg.items()): 
    a=np.mean(v,0); print(k,len(v),"IoU %.2f recall %.2f precision %.2f"%tuple(a))
print("GT floor share", {sc:round(float(gt(sc)[0].mean()),2) for sc in ["market_square","old_willow","toads_gate"]})
