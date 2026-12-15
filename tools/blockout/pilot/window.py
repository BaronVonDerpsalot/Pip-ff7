import numpy as np, cv2, json, pickle
from PIL import Image
NAME='sunR_s101'
spec=json.load(open('pond_fit.spec.json'))['specs'][0]; c=spec['camera']; near,far=c['near'],c['far']
gv=np.load('ground_v.npy'); gm=np.load('ground_mask.npy')
bd=np.asarray(Image.open('out_pond_fit/sgecbsi/depth.png').convert('L')).astype(np.float32)/255
da=np.asarray(Image.open(f'da/{NAME}.png').convert('L')).astype(np.float32)/255
s_b=(1-bd)*(far-near)+near            # blockout view depth in metres
valid=bd>0.02
# robust fit da ~ a/s + b on ground pixels (blockout) via iterated least squares with trimming
x=(1/s_b[gm]);y=da[gm]
keep=np.ones(len(x),bool)
for _ in range(6):
    A=np.stack([x[keep],np.ones(keep.sum())],1); (a,b),*_=np.linalg.lstsq(A,y[keep],rcond=None)
    res=np.abs(y-(a*x+b)); keep=res<np.percentile(res,80)
print('fit da = %.3f/s + %.3f, ground resid mean %.3f'%(a,b,res[keep].mean()))
def to_metric(d): 
    den=np.maximum(d-b,1e-3); return np.clip(a/den,near,200)
s_da=to_metric(da)
def window(s,n=near,f=far): return np.clip(1-(s-n)/(f-n),0,1)
win=window(s_da).astype(np.float32)
print('r raw da vs blockout %.3f | r windowed da vs blockout %.3f'%(np.corrcoef(da[valid],bd[valid])[0,1],np.corrcoef(win[valid],bd[valid])[0,1]))
# object separation: for each silhouette, depth contrast between object and the ring just behind/around it, and edge strength on its outline
G,res_m=pickle.load(open('all_methods.pkl','rb'))
K=lambda n:np.ones((n,n),np.uint8)
def contrast(img,S):
    ring=(cv2.dilate(S.astype(np.uint8),K(25))>0)&(cv2.dilate(S.astype(np.uint8),K(9))==0)
    core=cv2.erode(S.astype(np.uint8),K(9))>0
    if core.sum()<10 or ring.sum()<10: return None
    return float(abs(np.median(img[core])-np.median(img[ring]))*255)
def edge(img,S):
    g=cv2.GaussianBlur(img,(0,0),1); m=np.hypot(cv2.Sobel(g,cv2.CV_32F,1,0),cv2.Sobel(g,cv2.CV_32F,0,1))
    b=cv2.morphologyEx(S.astype(np.uint8),cv2.MORPH_GRADIENT,K(5))>0; return float(m[b].mean()*255/4) if b.sum() else None
rows=[]
for gi,g in enumerate(G):
    rows.append((g['kind'],contrast(da,g['mask']),contrast(win,g['mask']),edge(da,g['mask']),edge(win,g['mask'])))
import collections
agg=collections.defaultdict(list)
for r in rows: agg[r[0]].append(r[1:])
print('kind  contrast raw -> windowed (grey levels of 255) | outline gradient raw -> windowed')
for k,v in agg.items():
    v=np.array([[x if x is not None else np.nan for x in t] for t in v]); m=np.nanmean(v,0); print('%-9s n=%d  %5.1f -> %5.1f | %5.1f -> %5.1f'%(k,len(v),*m))
allv=np.array([[x if x is not None else np.nan for x in r[1:]] for r in rows]); m=np.nanmean(allv,0); print('ALL: contrast %.1f -> %.1f | gradient %.1f -> %.1f'%tuple(m))
# near/far window sweep: tighten the window to the range the scene's objects occupy (as the user did in the editor)
for n,f in ((near,far),(14,50),(18,46),(20,44)):
    w=window(s_da,n,f).astype(np.float32); cs=[contrast(w,g['mask']) for g in G]; es=[edge(w,g['mask']) for g in G]
    print('window near %d far %d: mean contrast %.1f mean gradient %.1f'%(n,f,np.nanmean([x for x in cs if x is not None]),np.nanmean([x for x in es if x is not None])))
Image.fromarray((win*255).astype(np.uint8)).save('da_windowed.png')
Image.fromarray((np.clip((window(s_da,18,46))*255,0,255)).astype(np.uint8)).save('da_windowed_tight.png')
