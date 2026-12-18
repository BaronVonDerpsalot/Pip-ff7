import sys, pickle; sys.path.insert(0,'/home/user/pilot/tools')
import numpy as np, cv2
from PIL import Image
from groups import load
NAME='sunR_s101'
G,k=load('out_pond_fit/sgecbsi','pond_fit.spec.json')
img=cv2.imread(f'paint/{NAME}.png'); da=np.asarray(Image.open(f'da/{NAME}.png').convert('L')).astype(np.float32)/255
lab=cv2.cvtColor(img,cv2.COLOR_BGR2LAB).astype(np.float32)
K=lambda n:np.ones((n,n),np.uint8)
def band(S,bb):
    d=int(max(8,min(40,0.12*max(bb[2]-bb[0],bb[3]-bb[1])))); return d
def grabcut(S,bb):
    d=band(S,bb); sure=cv2.erode(S.astype(np.uint8),K(d+1))>0; near=cv2.dilate(S.astype(np.uint8),K(2*d+1))>0
    m=np.full(S.shape,cv2.GC_BGD,np.uint8); m[near]=cv2.GC_PR_BGD; m[S]=cv2.GC_PR_FGD; m[sure]=cv2.GC_FGD
    try: cv2.grabCut(img,m,None,np.zeros((1,65)),np.zeros((1,65)),4,cv2.GC_INIT_WITH_MASK)
    except cv2.error: return S.copy()
    return (m==cv2.GC_FGD)|(m==cv2.GC_PR_FGD)
def flood_colour(S,bb,tol=14):
    d=band(S,bb); seed=cv2.erode(S.astype(np.uint8),K(d+1))>0
    if seed.sum()<20: seed=S
    near=cv2.dilate(S.astype(np.uint8),K(2*d+1))>0
    ref=lab[seed].mean(0); sd=lab[seed].std(0); ok=(np.linalg.norm(lab-ref,axis=2)<tol+0.8*np.linalg.norm(sd))&near
    n,cc=cv2.connectedComponents(ok.astype(np.uint8)); ids=np.unique(cc[seed&ok]); ids=ids[ids>0]; return np.isin(cc,ids)
def depth_grow(S,bb,tol=0.07):
    d=band(S,bb); seed=cv2.erode(S.astype(np.uint8),K(d+1))>0
    if seed.sum()<20: seed=S
    near=cv2.dilate(S.astype(np.uint8),K(2*d+1))>0
    # tolerance in depth, on a lightly smoothed DA depth; also forbid steep local depth gradients (object borders)
    g=cv2.GaussianBlur(da,(0,0),1.2); gm=np.hypot(cv2.Sobel(g,cv2.CV_32F,1,0),cv2.Sobel(g,cv2.CV_32F,0,1))
    med=np.median(g[seed]); ok=(np.abs(g-med)<tol)&(gm<0.06)&near
    n,cc=cv2.connectedComponents(ok.astype(np.uint8)); ids=np.unique(cc[seed&ok]); ids=ids[ids>0]
    r=np.isin(cc,ids); r=cv2.morphologyEx(r.astype(np.uint8),cv2.MORPH_CLOSE,K(5))>0; return r
def watershed(S,bb):
    d=band(S,bb); seed=cv2.erode(S.astype(np.uint8),K(d+1))>0
    if seed.sum()<20: seed=S
    far=cv2.dilate(S.astype(np.uint8),K(2*d+1))==0
    mk=np.zeros(S.shape,np.int32); mk[far]=2; mk[seed]=1
    # other objects' cores stay separate so neighbours don't merge
    for g in G:
        if g['mask'] is S: continue
        o=cv2.erode(g['mask'].astype(np.uint8),K(5))>0; mk[o&(mk==0)]=3
    m=cv2.watershed(img.copy(),mk); return m==1
res={}
for gi,g in enumerate(G):
    S=g['mask']; bb=g['bbox']
    res[gi]={'blockout':S,'grabcut':grabcut(S,bb),'flood_colour':flood_colour(S,bb),'depth_grow':depth_grow(S,bb),'watershed':watershed(S,bb)}
pickle.dump((G,res),open('free_methods.pkl','wb'))
def iou(a,b): u=(a|b).sum(); return (a&b).sum()/u if u else 0
for gi,g in enumerate(G): print(gi,g['kind'],g['area'],{m:round(iou(g['mask'],x),2) for m,x in res[gi].items() if m!='blockout'})
