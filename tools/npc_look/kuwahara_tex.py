import sys, numpy as np
from PIL import Image
from scipy import ndimage as ndi
# usage: paint.py esrgan4k.png mask1k.png outprefix radius [saturation]
src, maskp, out, r = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
im = np.asarray(Image.open(src).convert('RGB')).astype(np.float32)/255
S = im.shape[0]
def kuwahara(im, r):
    g = im.mean(2)
    k = r+1
    res = None
    means=[]; vars_=[]
    for dy in (0,1):
        for dx in (0,1):
            m = np.stack([ndi.uniform_filter(im[...,c], size=k, mode='nearest') for c in range(3)],2)
            m2 = ndi.uniform_filter(g*g, size=k, mode='nearest'); mg = ndi.uniform_filter(g, size=k, mode='nearest')
            v = m2-mg*mg
            sh = (-(r//2) if dy==0 else r//2+ (r%2), -(r//2) if dx==0 else r//2+(r%2))
            # shift windows to the four quadrants around each pixel
            off_y = -(k//2) if dy==0 else (k//2)
            off_x = -(k//2) if dx==0 else (k//2)
            means.append(np.roll(m,(-off_y,-off_x),(0,1))); vars_.append(np.roll(v,(-off_y,-off_x),(0,1)))
    vars_=np.stack(vars_,0); idx=vars_.argmin(0)
    means=np.stack(means,0)
    return np.take_along_axis(means, idx[None,...,None].repeat(3,3), 0)[0]
p = kuwahara(im, r)
# light unsharp to keep the dabs crisp, then mild saturation settle
bl = np.stack([ndi.gaussian_filter(p[...,c],2.0) for c in range(3)],2)
p = np.clip(p + 0.5*(p-bl),0,1)
Image.fromarray((p*255).astype(np.uint8)).save(out+'_paint4k.png')
Image.fromarray((p*255).astype(np.uint8)).resize((2048,2048), Image.LANCZOS).save(out+'_paint2k.png')
im2 = Image.fromarray((im*255).astype(np.uint8)).resize((2048,2048), Image.LANCZOS); im2.save(out+'_esrgan2k.png')
print('ok')
