"""real.py [sheet] : the real render of Pip over each world's clip, lit to suit. No redrawing: only tint, soft shade and a rim of light."""
import cv2,os,sys,subprocess,numpy as np
from concurrent.futures import ThreadPoolExecutor
cv2.setNumThreads(1); R=os.environ.get("WALK_DIR",".")+"/"
# world: tint of the light (r,g,b), tint of the shade side, rim colour, rim strength, light from (x right, y up)
L={"clay":((1.02,.98,.92),(.80,.68,.70),(255,225,170),.25,(-.6,.8)),"neon":((.72,.62,.88),(.34,.32,.62),(255,60,190),.75,(.9,.3)),
"gogh":((.98,.90,.72),(.48,.52,.82),(255,215,90),.45,(-.7,.7)),"mars":((1.05,.86,.78),(.70,.42,.40),(255,190,140),.35,(-.7,.7)),
"rubber":((1,1,1),(.74,.72,.72),(255,255,255),.15,(-.6,.8)),"reef":((.82,.96,1.0),(.42,.62,.80),(150,235,255),.45,(.6,.8)),
"aurora":((.62,.80,.90),(.34,.42,.66),(90,255,190),.55,(-.4,.9)),"blocks":((1.03,1.0,.94),(.76,.72,.82),(255,245,210),.25,(-.6,.8)),
"sketch":((1,1,1),(.80,.78,.78),(255,255,255),.1,(-.6,.8)),"carnival":((1.05,1.0,.90),(.76,.66,.68),(255,235,180),.35,(-.5,.9)),
"mushroom":((.50,.82,.90),(.28,.40,.66),(60,255,230),.7,(-.8,.1)),"wool":((1.0,.94,.86),(.70,.62,.68),(255,225,190),.2,(.5,.8)),
"ghibli":((1.02,1.0,.88),(.66,.74,.66),(255,250,190),.3,(.5,.9)),"blast":((.86,.62,.50),(.46,.30,.34),(255,140,30),.95,(0,.2)),
"paper":((1.0,.96,.90),(.76,.70,.70),(255,245,225),.15,(.6,.8)),"cyber":((.95,.62,1.0),(.42,.32,.82),(255,60,220),.8,(-.3,.7))}
DARK=("neon","aurora","mushroom","cyber","blast")
P=[cv2.imread(f"{R}pip32/{i:03d}.png",-1) for i in range(32)]; PR=[cv2.imread(f"{R}pip32r/{i:03d}.png",-1) for i in range(32)]; NM=[cv2.imread(f"{R}norm32/{i:03d}.png",-1) for i in range(32)]
ys,xs=np.where(np.maximum.reduce([p[...,3] for p in P])>0); y0,y1,x0,x1=ys.min()-4,ys.max()+5,xs.min()-4,xs.max()+5
P=[p[y0:y1,x0:x1] for p in P]; PR=[p[y0:y1,x0:x1] for p in PR]; NM=[n[y0:y1,x0:x1] for n in NM]
def ring(i):
    """Where the redrawn Pip could peek out from behind the real one, and the nearest clean pixel for each spot."""
    A=np.zeros((1080,1920),np.uint8); A[y0:y1,x0:x1]=P[i][...,3]; A=cv2.resize(A,(1024,576),interpolation=cv2.INTER_AREA)
    m=cv2.dilate((A>20).astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(17,17)))
    _,lab=cv2.distanceTransformWithLabels(m,cv2.DIST_L2,5,labelType=cv2.DIST_LABEL_PIXEL)
    at=np.zeros(lab.max()+1,np.int64); z=np.flatnonzero(m.ravel()==0); at[lab.ravel()[z]]=z
    head=np.zeros_like(m); head[:330]=1; wide=cv2.dilate(m,np.ones((61,61),np.uint8))*head
    return m>0,at[lab],cv2.GaussianBlur(wide.astype(np.float32),(0,0),6)[...,None]
RG=[ring(i) for i in range(32)]
def clean(f,i,n):
    m,at,w=RG[i]; g=f.copy(); g[m]=f.reshape(-1,3)[at[m]]; b=cv2.GaussianBlur(g,(0,0),2.5); g[m]=b[m]
    if n in ("neon","aurora"): g=(g*(1-w)+cv2.medianBlur(g,13)*w).astype(np.uint8)   # stray whiskers
    return g
def contact(i):
    """A soft dark patch where each foot meets the ground, fading as the foot lifts."""
    a=P[i][...,3]>127; h,w=a.shape; m=np.zeros((h+40,w),np.float32); low=h-1-np.argmax(a[::-1],0); ok=a.any(0)
    for x in np.flatnonzero(ok):
        k=np.exp(-max(0,h-12-low[x])/16)
        if k>.03: m[max(0,low[x]-9):low[x]+7,x]=k
    return np.clip(cv2.GaussianBlur(m,(0,0),13,sigmaY=5)*1.5,0,1)[...,None]
CS=[contact(i) for i in range(32)]
def lit(i,n):
    tl,ts,rc,rs,(lx,ly)=L[n]; k=.75 if n in DARK else .38; tl,ts=[tuple(1-(1-v)*k for v in t) for t in (tl,ts)]; p=(PR if lx>0 else P)[i].astype(np.float32); a=p[...,3:]/255
    N=cv2.GaussianBlur(NM[i][...,:3],(0,0),2).astype(np.float32)/127.5-1; nx,ny,nz=N[...,2],N[...,1],N[...,0]
    d=np.clip((nx*lx+ny*ly)*.6+nz*.35+.5,0,1)[...,None]; bgr=lambda c:np.array(c[::-1],np.float32)
    c=p[...,:3]; g=c.mean(2,keepdims=True); c=np.clip(g+(c-g)*1.15,0,255)*(bgr(ts)*(1-d)+bgr(tl)*d)
    rim=(np.clip(1-nz,0,1)**2.2*np.clip(nx*lx+ny*ly+.15,0,1)*rs)[...,None]
    c=255-(255-c)*(1-rim*bgr(rc)/255)
    return np.clip(c,0,255)*a,a
def frames(n,only=None):
    r=subprocess.run(["ffmpeg","-v","error","-i",f"{R}clips/{n}_final.mp4","-f","rawvideo","-pix_fmt","bgr24","-"],capture_output=True).stdout
    v=np.frombuffer(r,np.uint8).reshape(-1,576,1024,3)
    for i in (only or range(64)):
        g=cv2.resize(clean(v[i],i%32,n),(1920,1080),interpolation=cv2.INTER_CUBIC); c,a=lit(i%32,n); q=g[y0:y1+40,x0:x1]; q[:]=(q*(1-CS[i%32]*(.25 if n=='mushroom' else .62))).astype(np.uint8); s=g[y0:y1,x0:x1]; s[:]=(s*(1-a)+c).astype(np.uint8); yield g
def clip(n):
    q=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","bgr24","-s","1920x1080","-r","32","-i","-","-c:v","libx264","-preset","veryfast","-crf","15","-threads","1","-pix_fmt","yuv420p",f"{R}real/{n}.mp4"],stdin=subprocess.PIPE)
    for g in frames(n): q.stdin.write(g.tobytes())
    q.stdin.close(); q.wait()
if __name__=="__main__":
    if sys.argv[1:]==["sheet"]:
        t=[cv2.resize(next(frames(n,[40])),(480,270),interpolation=cv2.INTER_AREA) for n in L]; cv2.imwrite("/tmp/s.jpg",np.vstack([np.hstack(t[k:k+4]) for k in range(0,16,4)]))
        cv2.imwrite("/tmp/b.jpg",np.hstack([next(frames(n,[k]))[:, 620:1300] for n,k in (("neon",20),("reef",36))]))
    else:
        with ThreadPoolExecutor(4) as e: list(e.map(clip,L))
