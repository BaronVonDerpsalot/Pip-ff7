import numpy as np, sys
from scipy.ndimage import map_coordinates, gaussian_filter
from PIL import Image
N=256
rng=np.random.default_rng(3)
yy,xx=np.mgrid[0:N,0:N].astype(np.float32)
def adv(f,u,v,dt):
    x=(xx-dt*u)%N; y=(yy-dt*v)%N
    if f.ndim==2: return map_coordinates(f,[y,x],order=1,mode='grid-wrap')
def project(u,v,it=30):
    div=(np.roll(u,-1,1)-np.roll(u,1,1)+np.roll(v,-1,0)-np.roll(v,1,0))*0.5
    p=np.zeros_like(u)
    for _ in range(it):
        p=(np.roll(p,1,0)+np.roll(p,-1,0)+np.roll(p,1,1)+np.roll(p,-1,1)-div)*0.25
    u-=(np.roll(p,-1,1)-np.roll(p,1,1))*0.5; v-=(np.roll(p,-1,0)-np.roll(p,1,0))*0.5
    return u,v
def curl(u,v): return (np.roll(v,-1,1)-np.roll(v,1,1)-np.roll(u,-1,0)+np.roll(u,1,0))*0.5
u=np.zeros((N,N),np.float32); v=u.copy(); d=u.copy()
# bandlike lake: dye lies in lower 60%
frames=[]
TOT=int(sys.argv[1]) if len(sys.argv)>1 else 260
for t in range(TOT):
    # slow swirling forcing: a few moving vortex stirrers
    for k in range(9):
        ang=t*0.02*(1 if k%2 else -1)+k*1.7
        cx=N*(0.5+0.32*np.cos(ang+k)); cy=N*(0.55+0.25*np.sin(ang*1.3+k))
        r2=(xx-cx)**2+(yy-cy)**2
        w=np.exp(-r2/(2*9**2))
        s=1 if k%2 else -1
        u+=s*0.9*(-(yy-cy))/9*w*0.10; v+=s*0.9*((xx-cx))/9*w*0.10
        d+=0.03*np.exp(-r2/(2*6**2))
    # constant dye source band keeps a lake
    d+=0.0025*np.exp(-((yy-N*0.62)**2)/(2*30**2))
    # vorticity confinement
    w=curl(u,v); aw=np.abs(w)
    gx=(np.roll(aw,-1,1)-np.roll(aw,1,1))*0.5; gy=(np.roll(aw,-1,0)-np.roll(aw,1,0))*0.5
    n=np.sqrt(gx**2+gy**2)+1e-5
    u+=2.2*(gy/n)*w*0.5; v+=-2.2*(gx/n)*w*0.5
    u,v=project(u,v)
    u=adv(u,u,v,1.0); v=adv(v,u,v,1.0); d=adv(d,u,v,1.0)
    u*=0.995; v*=0.995; d=np.clip(d*0.985,0,1.5)
    if t>=60: frames.append(d.copy())
F=np.array(frames); np.save('dye.npy',F.astype(np.float16)); print(F.shape,F.max())
