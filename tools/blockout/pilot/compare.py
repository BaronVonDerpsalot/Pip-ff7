import sys, pickle, json; sys.path.insert(0,'/home/user/pilot/tools')
from groups import *
import cv2, numpy as np
PAINT=sys.argv[1]; 
G,k=load('out_pond_fit/sgecbsi','pond_fit.spec.json')
img=cv2.imread(PAINT); sam=pickle.load(open('sam_inst.pkl','rb'))
lab=cv2.cvtColor(img,cv2.COLOR_BGR2LAB).astype(np.float32)
gray=cv2.cvtColor(img,cv2.COLOR_BGR2GRAY); gx=cv2.Sobel(gray,cv2.CV_32F,1,0); gy=cv2.Sobel(gray,cv2.CV_32F,0,1); grad=np.hypot(gx,gy)
K=np.ones((3,3),np.uint8)
def iou(a,b): u=(a|b).sum(); return (a&b).sum()/u if u else 0
def edge_score(m):
    m8=m.astype(np.uint8); b=cv2.morphologyEx(m8,cv2.MORPH_GRADIENT,K)>0
    # ignore boundary on image frame
    b[:2]=b[-2:]=False; b[:,:2]=b[:,-2:]=False
    return float(grad[b].mean()) if b.sum() else 0
def grabcut(S,r):
    d=int(max(8,min(40,0.12*max(r[2]-r[0],r[3]-r[1]))))
    sure=cv2.erode(S.astype(np.uint8),np.ones((2*d//2+1,2*d//2+1),np.uint8))>0
    near=cv2.dilate(S.astype(np.uint8),np.ones((2*d+1,2*d+1),np.uint8))>0
    m=np.full(S.shape,cv2.GC_BGD,np.uint8); m[near]=cv2.GC_PR_BGD; m[S]=cv2.GC_PR_FGD; m[sure]=cv2.GC_FGD
    bg=np.zeros((1,65),np.float64); fg=np.zeros((1,65),np.float64)
    try: cv2.grabCut(img,m,None,bg,fg,4,cv2.GC_INIT_WITH_MASK)
    except cv2.error: return S.copy()
    return (m==cv2.GC_FGD)|(m==cv2.GC_PR_FGD)
def flood(S,r,tol=14):
    d=int(max(8,min(40,0.12*max(r[2]-r[0],r[3]-r[1]))))
    seed=cv2.erode(S.astype(np.uint8),np.ones((d+1,d+1),np.uint8))>0
    if seed.sum()<20: seed=S
    near=cv2.dilate(S.astype(np.uint8),np.ones((2*d+1,2*d+1),np.uint8))>0
    # mean colour of the seed region; keep pixels within tol (LAB distance), connected to the seed, inside the allowed zone
    ref=lab[seed].mean(0); sd=lab[seed].std(0)
    dist=np.linalg.norm(lab-ref,axis=2)
    ok=(dist<tol+0.8*np.linalg.norm(sd))&near
    n,cc=cv2.connectedComponents(ok.astype(np.uint8))
    ids=np.unique(cc[seed&ok]); ids=ids[ids>0]
    return np.isin(cc,ids)
rows=[]; res={}
for gi,g in enumerate(G):
    S=g['mask']; bb=g['bbox']
    m={'blockout':S}
    best=None;bi=0
    for c in sam.get(g['kind'],[]):
        v=iou(S,c)
        if v>bi: bi=v;best=c
    m['sam_text']=best if bi>0.2 else None
    m['grabcut']=grabcut(S,bb); m['flood']=flood(S,bb)
    res[gi]=m
    rows.append((gi,g['kind'],g['area'],{n:(None if x is None else (round(iou(S,x),2),round(edge_score(x),1))) for n,x in m.items()}))
for r in rows: print(r)
pickle.dump((G,res),open('methods.pkl','wb'))
# per-kind averages
from collections import defaultdict
agg=defaultdict(lambda: defaultdict(list))
for gi,kind,a,mm in rows:
    for n,v in mm.items():
        if v: agg[kind][n].append(v[1])
print({k:{n:round(float(np.mean(v)),1) for n,v in d.items()} for k,d in agg.items()})
