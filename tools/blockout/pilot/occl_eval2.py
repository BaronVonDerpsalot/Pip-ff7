import sys, pickle; sys.path.insert(0,'/home/user/pilot/tools')
import numpy as np, cv2
from PIL import Image
from groups import *
name=sys.argv[1]
gv=np.load('ground_v.npy'); gm=np.load('ground_mask.npy')
bd=np.asarray(Image.open('out_pond_fit/sgecbsi/depth.png').convert('L')).astype(float)/255
da=np.asarray(Image.open(f'da/{name}.png').convert('L')).astype(float)/255
G,k=load('out_pond_fit/sgecbsi','pond_fit.spec.json')
sam=pickle.load(open('sam_inst.pkl','rb'))
truth=np.zeros((768,1344),bool)
for kind,ms in sam.items():
    for m in ms: truth|=m
valid=np.isfinite(gv)
# fit da -> blockout scale on blockout ground pixels
A=np.stack([da[gm],np.ones(gm.sum())],1); coef,_,_,_=np.linalg.lstsq(A,bd[gm],rcond=None)
fit=coef[0]*da+coef[1]; print('fit coef',coef,'resid on ground',np.abs(fit[gm]-bd[gm]).mean())
sil=np.zeros_like(truth)
for g in G: sil|=g['mask']
def iou(a,b): u=(a|b).sum(); return (a&b).sum()/u
res={}
for margin in (0.02,0.04,0.06):
    p=(fit>gv+margin)&valid; res[f'DA above ground m={margin}']=p
res['blockout silhouettes']=sil
res['DA above ground (0.04) gated by blockout (dilate 25px)']=res['DA above ground m=0.04']&(cv2.dilate(sil.astype(np.uint8),np.ones((51,51),np.uint8))>0)
res['blockout depth above ground (0.02)']=(bd>gv+0.02)&valid
for n,m in res.items(): print('%-60s IoU vs SAM union %.2f  area %.0f%%'%(n,iou(m,truth),100*m.mean()))
print('truth area %.0f%%'%(100*truth.mean()))
pickle.dump((res,truth,fit),open(f'occl_{name}.pkl','wb'))
