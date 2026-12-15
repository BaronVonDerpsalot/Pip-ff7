import sys, pickle, json, math; sys.path.insert(0,'/home/user/pilot/tools')
import numpy as np, cv2
from PIL import Image
from groups import *
spec=json.load(open('pond_fit.spec.json'))['specs'][0]; c=spec['camera']
W,H=1344,768
p=math.radians(c['pitch']);y=math.radians(c['yaw']);t=np.array(c['target']);d=c['dist']
off=np.array([math.cos(p)*math.sin(y),math.sin(p),math.cos(p)*math.cos(y)])*d
pos=t+off; fwd=-off/d; right=np.cross(fwd,[0,1,0]); right/=np.linalg.norm(right); up=np.cross(right,fwd)
tanv=math.tan(math.radians(c['fov'])/2)  # Godot fov is vertical
tanh=tanv*W/H
uu,vv=np.meshgrid((np.arange(W)+0.5)/W*2-1,1-(np.arange(H)+0.5)/H*2)
dirs=fwd[None,None,:]+uu[...,None]*tanh*right+vv[...,None]*tanv*up   # view-space depth along fwd is 1 per unit
# ground plane y=0: t such that pos.y + s*dirs.y = 0, view depth = s (since dirs.fwd component = 1)
with np.errstate(divide='ignore',invalid='ignore'):
    s=-pos[1]/dirs[...,1]
s[(dirs[...,1]>=-1e-4)|(s<0)]=np.nan
near,far=c['near'],c['far']
ground_v=1-(s-near)/(far-near)   # blockout depth convention at the ground plane
np.save('ground_v.npy',ground_v)
bd=np.asarray(Image.open('out_pond_fit/sgecbsi/depth.png').convert('L')).astype(float)/255
print('ground depth range',np.nanmin(ground_v),np.nanmax(ground_v))
# sanity: blockout depth on 'ground' pixels equals ground_v
G,k=load('out_pond_fit/sgecbsi','pond_fit.spec.json')
meta=json.load(open('out_pond_fit/sgecbsi/index.json')); gk=[m['k'] for m in meta if m['role'] in('ground','path','outer','water')]
gm=np.isin(k,gk)&np.isfinite(ground_v)
print('ground px',gm.sum(),'mean abs err blockout vs analytic ground',np.nanmean(np.abs(bd[gm]-ground_v[gm])))
np.save('ground_mask.npy',gm)
