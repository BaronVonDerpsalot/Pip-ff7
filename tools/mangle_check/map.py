"""Paints which bone moves which skin, from the front, back and both sides, so a tail tied to an arm shows at a glance.
python3 tools/mangle_check/map.py out.png squirrel otter   (legs green and pale blue, arms red and blue, head pink, hips grey)"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
from glb import Glb

def col(n):
    c={'Hips':(150,150,150),'Spine02':(200,200,120),'Spine01':(230,230,60),'Spine':(255,170,0),'neck':(255,120,200),'Head':(255,0,255)}
    if n in c: return c[n]
    if n.startswith('head'): return (255,0,255)
    L=n.startswith('Left'); m=n[4:] if L else n[5:]
    a={'Shoulder':(120,60,60),'Arm':(255,0,0),'ForeArm':(255,90,90),'Hand':(120,0,0),'HandMiddle4':(120,0,0)}.get(m) or {'UpLeg':(0,130,0),'Leg':(0,220,0),'Foot':(150,255,150),'ToeBase':(0,90,60),'Toe_End':(0,90,60)}[m]
    return a if L else (a[2],a[1],a[0]) if 'Shoulder' in m or 'Arm' in m or 'Hand' in m else (a[0]+60 if a[0]<190 else a[0],a[1],220)
S=330
rows=[]
for w in sys.argv[2:]:
    g=Glb(os.path.join(os.path.dirname(__file__), f'../../assets/creatures/{w}/{w}_live.glb')); d=g.dense(); m=d.argmax(1)
    P=g.pos; lo=P.min(0); hi=P.max(0); s=(S-20)/max(hi-lo); C=[col(n) for n in g.names]
    row=Image.new('RGB',(S*4,S),'white')
    f=g.tri; fc=P[f].mean(1); fm=m[f[:,0]]
    J=np.array([np.linalg.inv(g.ibm[k].reshape(4,4).T)[:3,3] for k in range(len(g.names))])
    for v,(ax,sg,dep) in enumerate([(0,1,fc[:,2]),(0,-1,-fc[:,2]),(2,1,-fc[:,0]),(2,-1,fc[:,0])]):
        dr=ImageDraw.Draw(row); c=(lo+hi)/2
        def pt(q): return (v*S+S/2+sg*(q[ax]-c[ax])*s, S/2-(q[1]-c[1])*s)
        for i in np.argsort(dep): dr.polygon([pt(P[a]) for a in f[i]],fill=C[fm[i]])
        for k,q in enumerate(J): x,y=pt(q); dr.ellipse((x-3,y-3,x+3,y+3),outline='black',fill=C[k])
    ImageDraw.Draw(row).text((4,4),w+'  front/back/left/right',fill='black'); rows.append(row)
o=Image.new('RGB',(S*4,S*len(rows)))
for i,r in enumerate(rows): o.paste(r,(0,i*S))
o.save(sys.argv[1])
