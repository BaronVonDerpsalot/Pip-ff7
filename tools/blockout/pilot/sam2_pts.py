import sys, pickle, json; sys.path.insert(0,'/home/user/pilot/tools')
from podlib import *
import numpy as np, cv2
NAME='sunR_s101'
G,res=pickle.load(open('free_methods.pkl','rb'))
img=cv2.imread(f'paint/{NAME}.png')
n=upload(f'paint/{NAME}.png','s2_in.png')
K=lambda k:np.ones((k,k),np.uint8)
def prompts(S,bb,npos=3,nneg=4):
    d=int(max(8,min(40,0.12*max(bb[2]-bb[0],bb[3]-bb[1]))))
    core=cv2.erode(S.astype(np.uint8),K(d+1))
    if core.sum()<10: core=S.astype(np.uint8)
    dt=cv2.distanceTransform(core,cv2.DIST_L2,3); pos=[]
    dd=dt.copy()
    for _ in range(npos):
        y,x=np.unravel_index(np.argmax(dd),dd.shape)
        if dd[y,x]<=0: break
        pos.append((int(x),int(y))); cv2.circle(dd,(x,y),max(6,int(dt[y,x]*1.2)),0,-1)
    ring=(cv2.dilate(S.astype(np.uint8),K(2*d+9))>0)&(cv2.dilate(S.astype(np.uint8),K(2*d+1))==0)
    ys,xs=np.nonzero(ring); neg=[]
    if len(xs):
        for t in np.linspace(0,2*np.pi,nneg,endpoint=False):
            cx,cy=(bb[0]+bb[2])/2,(bb[1]+bb[3])/2; a=np.arctan2(ys-cy,xs-cx); j=np.argmin(np.abs(np.angle(np.exp(1j*(a-t)))))
            neg.append((int(xs[j]),int(ys[j])))
    return pos,neg
def one(gi,use_neg=True,use_mask=False):
    S=G[gi]['mask']; pos,neg=prompts(S,G[gi]['bbox'])
    w={"1":{"class_type":"LoadImage","inputs":{"image":n}},
     "2":{"class_type":"DownloadAndLoadSAM2Model","inputs":{"model":"sam2.1_hiera_large.safetensors","segmentor":"single_image","device":"cuda","precision":"fp16"}},
     "3":{"class_type":"Sam2Segmentation","inputs":{"sam2_model":["2",0],"image":["1",0],"keep_model_loaded":True,"individual_objects":False,
          "coordinates_positive":json.dumps([{"x":x,"y":y} for x,y in pos])}},
     "4":{"class_type":"MaskToImage","inputs":{"mask":["3",0]}},
     "8":{"class_type":"SaveImage","inputs":{"images":["4",0],"filename_prefix":"pip/pilot/s2p"}}}
    if use_neg: w["3"]["inputs"]["coordinates_negative"]=json.dumps([{"x":x,"y":y} for x,y in neg])
    o=run(w,600); return np.asarray(o[0].convert('L'))>127
if __name__=='__main__':
    out={}
    for gi in range(len(G)):
        try: a=one(gi)
        except SystemExit as e: print(gi,str(e)[:300]); continue
        out[gi]=a; s=G[gi]['mask']; print(gi,G[gi]['kind'],'sil',s.sum(),'sam2',a.sum(),'IoU %.2f'%((a&s).sum()/max(1,(a|s).sum())),flush=True)
        pickle.dump(out,open('sam2_pts.pkl','wb'))
