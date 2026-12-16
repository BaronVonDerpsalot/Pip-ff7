import numpy as np, glob
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, binary_closing, binary_fill_holes, map_coordinates
W,H=1344,768; NF=16
bg=Image.open('/mnt/project-files/map-board/pond-test/pond_square_s101.png').convert('RGB')
im=np.array(bg).astype(int); r,g,b=im[...,0],im[...,1],im[...,2]
m=(b>r+50)&(b>=g-10)&(g>r+20)
win=np.zeros_like(m); win[270:580,380:930]=True
m&=win
m=binary_closing(m,iterations=3)
m=m.astype(np.float32)
mf=gaussian_filter(m,1.6)  # feathered mask
dist=distance_transform_edt(m>0.5)
C=np.array([672.0,384.0]); YS=1/0.74
yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
d=np.sqrt((xx-C[0])**2+((yy-C[1])*YS)**2)   # elliptical distance in "ground px"
ang=np.arctan2((yy-C[1])*YS,xx-C[0])
rng=np.random.default_rng(4)
def tn(sc):
    g=gaussian_filter(rng.random((H,W)),sc,mode='wrap'); return (g-g.min())/(g.max()-g.min())
n1,n2=tn(18),tn(8)
LAND=118.0
def frame(k):
    ph=k/NF
    # slow swirl bands, domain warped by periodic offsets (integer cycles)
    wx=xx+10*np.sin(n1*9+2*np.pi*ph); wy=yy+10*np.cos(n2*9+2*np.pi*ph)
    sw=np.sin((d*0.07+ang*2.0)*1.0+2*np.pi*ph*1.0 + 5*n1)   # rotating swirl, 1 cycle
    band=(sw>0.55).astype(np.float32)
    # outward ripples from landing ring, 2 cycles per loop
    rip=np.sin((d-LAND)*0.16-2*np.pi*ph*2)
    ripm=(rip>0.82).astype(np.float32)*np.clip(1-np.abs(d-LAND)/150,0,1)*(d>LAND-6)
    # inner ripples towards island
    rip2=np.sin((d-LAND)*0.16+2*np.pi*ph*2)
    ripi=(rip2>0.86).astype(np.float32)*np.clip(1-np.abs(d-LAND)/70,0,1)*(d<LAND-6)
    # foam ring where jets land, broken by noise that churns
    foam_n=np.roll(n2,int(ph*W*0.3),1)
    foam=np.exp(-((d-LAND)**2)/(2*9**2))*(foam_n>0.42)
    base=np.array([46,148,186],np.float32); mid=np.array([62,176,208],np.float32); hi=np.array([214,244,252],np.float32)
    shade=np.clip(dist/22,0,1)[...,None]   # darker at the banks
    col=base*(0.78+0.22*shade)
    col=col*(1-0.35*band[...,None])+mid*0.35*band[...,None]
    sparkle=((np.roll(n2,int(ph*40),0)>0.86)&(np.roll(n1,int(ph*30),1)>0.5)).astype(np.float32)
    for a,c in ((ripm,0.55),(ripi,0.5),(foam,0.95),(sparkle*0.5,0.6)):
        col=col*(1-c*a[...,None])+hi*c*a[...,None]
    return np.clip(col,0,255).astype(np.uint8)
def comp(k,jetf=None):
    p=frame(k)
    out=np.array(bg).astype(np.float32)
    out=out*(1-mf[...,None])+p*mf[...,None]
    im2=Image.fromarray(out.astype(np.uint8)).convert('RGBA')
    if jetf is not None:
        scale=0.55; mouth=(672,352)
        c=jetf.resize((352,352),Image.LANCZOS); im2.alpha_composite(c,(int(mouth[0]-320*scale),int(mouth[1]-320*scale)))
    return im2.convert('RGB')
if __name__=='__main__':
    import os
    os.makedirs('fr3',exist_ok=True)
    jets=[Image.open(f) for f in sorted(glob.glob('frames2/jet_*.png'))]
    for k in range(NF):
        comp(k,jets[k]).crop((330,120,1010,560)).save(f'fr3/{k:02d}.png')
    s=Image.new('RGB',(1360,880))
    for i,k in enumerate((0,5)): s.paste(Image.open(f'fr3/{k:02d}.png'),(i*680,0))
    for i,k in enumerate((9,13)): s.paste(Image.open(f'fr3/{k:02d}.png'),(i*680,440))
    s.save('comp3.jpg',quality=88)
