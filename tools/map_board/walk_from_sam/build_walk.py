import json,base64,io,numpy as np,cv2
from PIL import Image
A=json.load(open('noon_all.json'));recs=json.load(open('/tmp/t/recs.json'))
S='dumpling_stand hall_square lantern_avenue market_square old_willow organ_courtyard reed_row_crossing stair_alley toads_gate treaty_stone'.split()
W,H=1344,768
def ld(p): return np.array(Image.open(p).convert('L'))>127
def roads(s,i):
    if s=='market_square':
        return ld('/tmp/roads2/market_square__paving.png')|ld('/tmp/roads2/market_square__paved_road.png'),'paving + paved road'
    m=ld(f'/tmp/roads/road_{s}_noon_00002_.png')|ld(f'/tmp/roads/road_{s}_noon_00001_.png')
    if s=='treaty_stone': m|=ld('/tmp/roads2/treaty_stone__dirt_trail.png')
    return m,'path'+(' + road' if s=='stair_alley' else '')
def rings(mask):
    cs,h=cv2.findContours(mask.astype('uint8'),cv2.RETR_CCOMP,cv2.CHAIN_APPROX_SIMPLE)
    areas,holes=[],[]
    for i,c in enumerate(cs):
        if cv2.contourArea(c)<250: continue
        a=cv2.approxPolyDP(c,2.5,True)[:,0,:].tolist()
        if len(a)<3: continue
        (holes if h[0][i][3]>=0 else areas).append(a)
    return areas,holes
out={}
for i,s in enumerate(S):
    q=A['noon'][i];m,src=roads(s,i)
    k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(9,9))
    m=cv2.morphologyEx(m.astype('uint8'),cv2.MORPH_CLOSE,k);m=cv2.morphologyEx(m,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(3,3)))
    n,lab,st,_=cv2.connectedComponentsWithStats(m,connectivity=8)
    keep=np.zeros_like(m);ncomp=0
    for j in range(1,n):
        if st[j,cv2.CC_STAT_AREA]>=0.004*W*H: keep[lab==j]=1;ncomp+=1
    m=keep
    # fill small holes
    inv=(1-m).astype('uint8');n2,l2,s2,_=cv2.connectedComponentsWithStats(inv,connectivity=4)
    for j in range(1,n2):
        x,y,w,h,a=s2[j]
        if a<700 and x>0 and y>0 and x+w<W and y+h<H: m[l2==j]=1
    road=m.copy()
    # carve the bases of accepted objects
    carve=np.zeros((H,W),np.uint8);ncarve=0
    for oid,mk in q['masks'].items():
        if not str(mk.get('url','')).startswith('data:'): continue
        png=base64.b64decode(mk['url'].split(',',1)[1]);om=np.array(Image.open(io.BytesIO(png)).convert('L'))>127
        if om.shape!=(H,W): continue
        gy=int(mk['groundY'] or 0);ys,xs=np.nonzero(om)
        if not len(ys): continue
        band=np.zeros_like(om);band[max(0,gy-22):min(H,gy+4),:]=True
        foot=(om&band).astype('uint8')
        if foot.sum()==0: continue
        foot=cv2.dilate(foot,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(11,11)))
        if (foot&m).sum()>0: ncarve+=1
        carve|=foot
    m=(m&(1-carve)).astype('uint8')
    areas,holes=rings(m)
    cover=float(m.sum())/(W*H)
    bl=np.zeros((H,W),np.uint8)
    for r in recs[i]['areas']: cv2.fillPoly(bl,[np.array(r,np.int32)],1)
    for r in recs[i]['holes']: cv2.fillPoly(bl,[np.array(r,np.int32)],0)
    contain=float((road&bl).sum())/max(1,road.sum());iou=float((road&bl).sum())/max(1,(road|bl).sum())
    out[s]=dict(qid=q['qid'],src=src,areas=areas,holes=holes,cover=round(cover,3),comps=ncomp,carved=ncarve,contain=round(contain,2),iou=round(iou,2))
    print(f"{s:18} {src:22} cover={cover:.2f} comps={ncomp} rings={len(areas)}+{len(holes)} carved={ncarve} contain={contain:.2f} iou={iou:.2f}")
json.dump(out,open('/tmp/wk/raw.json','w'))
