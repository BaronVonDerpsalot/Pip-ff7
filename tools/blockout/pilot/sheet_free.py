import pickle,cv2,numpy as np,sys
G,res=pickle.load(open(sys.argv[1],'rb')); NAME=sys.argv[2]; out=sys.argv[3]
cols=sys.argv[4].split(','); pick=[int(x) for x in sys.argv[5].split(',')]
img=cv2.imread(f'paint/{NAME}.png'); colors={}
tiles=[]
for gi in pick:
    g=G[gi];x0,y0,x1,y1=g['bbox'];pad=30
    x0=max(0,x0-pad);y0=max(0,y0-pad);x1=min(1344,x1+pad);y1=min(768,y1+pad)
    row=[]
    for c in cols:
        t=img[y0:y1,x0:x1].copy(); m=res[gi].get(c)
        if m is None: cv2.putText(t,'none',(8,24),0,0.8,(0,0,255),2)
        else:
            mm=m[y0:y1,x0:x1]; ov=t.copy(); ov[mm]=(0.55*ov[mm]+0.45*np.array([0,0,255])).astype(np.uint8); t=ov
            cs,_=cv2.findContours(mm.astype(np.uint8),cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE); cv2.drawContours(t,cs,-1,(0,255,255),1)
        s=200/t.shape[0]; t=cv2.resize(t,(max(40,int(t.shape[1]*s)),200)); cv2.putText(t,c,(4,14),0,0.45,(255,255,255),1)
        row.append(cv2.copyMakeBorder(t,0,0,0,3,cv2.BORDER_CONSTANT,value=(255,255,255)))
    tiles.append(row)
W=max(sum(r.shape[1] for r in row) for row in tiles)
rows=[cv2.copyMakeBorder(np.hstack(r),0,3,0,W-sum(x.shape[1] for x in r),cv2.BORDER_CONSTANT,value=(255,255,255)) for r in tiles]
sh=np.vstack(rows); 
if sh.shape[1]>1400: sh=cv2.resize(sh,None,fx=1400/sh.shape[1],fy=1400/sh.shape[1])
cv2.imwrite(out,sh); print(sh.shape)
