import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
F=np.load('dye.npy').astype(np.float32)
N=256; S=512
def loop(F,x=40):
    n=len(F)-x; out=F[:n].copy()
    for i in range(x):
        a=i/x; out[i]=F[n+i]*(1-a)+F[i]*a
    return out
L=loop(F)  # 160 frames, seamless
yy,xx=np.mgrid[0:S,0:S]
slate=(0.17+0.10*(yy/S))[...,None]*np.array([0.85,0.9,1.0])
def tone(d, soft=True):
    d=np.clip(d,0,1.2)
    a=np.clip((d-0.12)/0.55,0,1)
    if not soft: a=np.round(a*3)/3  # banded cel
    a=a**0.9
    base=np.array([0.36,0.18,0.55]); light=np.array([0.78,0.55,0.92])
    col=base[None,None]*(1-a[...,None])+light[None,None]*a[...,None]
    return a,col
def rgb(d,soft=True):
    dd=np.array(Image.fromarray((np.clip(d,0,1.5)/1.5*255).astype(np.uint8)).resize((S,S),Image.BICUBIC)).astype(np.float32)/255*1.5
    dd=gaussian_filter(dd,1.2)
    a,col=tone(dd,soft)
    # rim light on edges of density
    gx=np.gradient(dd,axis=1); rim=np.clip(-gx*6,0,1)[...,None]*np.array([0.5,0.4,0.5])
    img=slate*(1-0.8*a[...,None])+col*0.8*a[...,None]+rim*a[...,None]
    return np.clip(img,0,1)
# noise baseline: scrolling warped fBm
rng=np.random.default_rng(5)
def tile_noise(sc):
    g=gaussian_filter(rng.random((N,N)),sc,mode='wrap'); g=(g-g.min())/(g.max()-g.min()); return g
layers=[tile_noise(s) for s in (24,12,6)]
def noise_frame(t,T=160):
    ph=t/T
    acc=np.zeros((N,N))
    for i,g in enumerate(layers):
        sx=int(round((1 if i%2 else -1)*ph*N*(1+i)*0.25)); sy=int(round(ph*N*0.1*(i+1)))
        gw=np.roll(np.roll(g,sx,1),sy,0)
        acc+=gw*[0.55,0.3,0.15][i]
    wy,wx=np.mgrid[0:N,0:N].astype(np.float32)
    wx2=(wx+30*np.sin(acc*6+ph*2*np.pi))%N; wy2=(wy+30*np.cos(acc*6+ph*2*np.pi))%N
    acc2=map_coordinates(acc,[wy2,wx2],order=1,mode='grid-wrap')
    band=np.exp(-((wy-N*0.62)**2)/(2*60**2))
    return np.clip((acc2-0.35)*2.2,0,1.2)*band*1.1
ts=[0,40,80,120]
top=np.concatenate([rgb(L[t]) for t in ts],1)
bot=np.concatenate([rgb(noise_frame(t)) for t in ts],1)
Image.fromarray((np.concatenate([top,bot],0)*255).astype(np.uint8)).resize((1600,800)).save('smoke_compare.jpg',quality=88)
