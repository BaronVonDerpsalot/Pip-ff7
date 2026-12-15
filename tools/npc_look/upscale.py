import sys, numpy as np, torch, time
from PIL import Image
from scipy import ndimage as ndi
from spandrel import ModelLoader
src, out_prefix = sys.argv[1], sys.argv[2]
torch.set_num_threads(4)
im = np.asarray(Image.open(src).convert('RGB')).astype(np.float32)/255
mask = np.asarray(Image.open(sys.argv[3]).convert('L')) > 127
mask = ndi.binary_dilation(mask, iterations=1)
# bleed island colours outward into the unused area so the upscaler sees no black edges
idx = ndi.distance_transform_edt(~mask, return_distances=False, return_indices=True)
fill = im[idx[0], idx[1]]
Image.fromarray((fill*255).astype(np.uint8)).save(out_prefix+'_filled1k.png')
Image.fromarray((mask*255).astype(np.uint8)).save(out_prefix+'_mask1k.png')
model = ModelLoader().load_from_file('/tmp/up/RealESRGAN_x4plus.pth').eval()
x = torch.from_numpy(fill).permute(2,0,1)[None]
T, P = 256, 24
H = W = x.shape[2]
out = torch.zeros(1,3,H*4,W*4)
t0=time.time()
with torch.no_grad():
    for y in range(0,H,T):
        for xx in range(0,W,T):
            y0,y1=max(0,y-P),min(H,y+T+P); x0,x1=max(0,xx-P),min(W,xx+T+P)
            o = model(x[:,:,y0:y1,x0:x1])
            oy,ox=(y-y0)*4,(xx-x0)*4
            out[:,:,y*4:(y+T)*4, xx*4:(xx+T)*4] = o[:,:,oy:oy+T*4, ox:ox+T*4]
        print(y, time.time()-t0, flush=True)
res = out[0].clamp(0,1).permute(1,2,0).numpy()
Image.fromarray((res*255).astype(np.uint8)).save(out_prefix+'_esrgan4k.png')
print('done')
