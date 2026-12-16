import numpy as np, subprocess, os
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
W,H=256,384; T=96
rng=np.random.default_rng(11)
def tn(sc,shape=(H,W)):
    g=gaussian_filter(rng.random(shape),sc,mode='wrap'); return (g-g.min())/(g.max()-g.min())
L=[tn(s) for s in (30,14,7)]
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
def frame(t):
    ph=t/T
    acc=0
    for i,g in enumerate(L):
        sy=-int(round(ph*H*(1+i*0.5)))   # rise: integer wraps => loop
        sx=int(round(np.sin(2*np.pi*ph)*6*(i+1)))
        acc=acc+np.roll(np.roll(g,sy,0),sx,1)*[0.5,0.3,0.2][i]
    wx=(xx+14*np.sin(acc*7+2*np.pi*ph))%W
    a2=map_coordinates(acc,[yy,wx],order=1,mode='grid-wrap')
    h=(H-yy)/H   # 0 at bottom
    cx=W/2+18*np.sin(h*5+2*np.pi*ph)
    width=22+70*h
    prof=np.exp(-((xx-cx)**2)/(2*width**2))
    fade=np.clip(1-h*1.05,0,1)**1.3*np.clip(h*14,0,1)  # opaque base, fades up; zero under bottom
    a=np.clip((a2-0.36)*3.0,0,1)*prof*fade
    a=np.round(a*5)/5*0.5+a*0.5   # semi-banded painterly
    return np.clip(a*0.8,0,1)
bg=Image.open('/mnt/project-files/map-board/pond-test/pond_square_s101.png').convert('RGB')
pos=(1100-W//2, 120-H+40)   # chimney near right roofs
os.makedirs('f',exist_ok=True)
for t in range(T):
    a=frame(t)
    rgba=np.zeros((H,W,4),np.uint8); rgba[...,:3]=[236,238,245]; rgba[...,3]=(a*255).astype(np.uint8)
    b=bg.convert('RGBA'); b.alpha_composite(Image.fromarray(rgba),(pos[0],max(pos[1],0)) if pos[1]>=0 else (pos[0],pos[1]))
    b.convert('RGB').crop((900,0,1344,300)).save(f'f/{t:03d}.png')
