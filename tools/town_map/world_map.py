"""Draws the whole of Tidesend from above, for tools/town_map/world.py --map=<out.png>."""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import gaussian_filter


def draw(out, W, maps, h, roads, bridges, along):
    S = W.get('cell', 2)
    x0, y0, x1, y1 = W['box']
    length = lambda l: along(l)[-1]
    gy,gx=np.gradient(gaussian_filter(h,1),S); sh=np.clip(1-(gx*.9+gy*.9)*.75,.55,1.4)
    stops=[(-6,(44,92,92)),(-2.0,(70,122,118)),(-1.0,(108,146,126)),(-.6,(166,156,118)),(.2,(186,176,134)),(1.4,(158,166,104)),(8,(128,148,86)),(18,(110,126,82)),(30,(142,136,112))]
    rgb=np.stack([np.interp(h,[s[0] for s in stops],[s[1][c] for s in stops]) for c in range(3)],-1)
    rgb=np.where((h>-.6)[...,None],rgb*sh[...,None],rgb)
    K=2; ny,nx=h.shape; im=Image.fromarray(np.clip(rgb,0,255).astype('uint8')).resize((nx*K,ny*K),Image.BICUBIC); D=ImageDraw.Draw(im,'RGBA'); Z=K/S
    P=lambda p:((p[0]-x0)*Z,(p[1]-y0)*Z)
    F=lambda s,b=True:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf'%('-Bold' if b else ''),s)
    def road(l,w,low=False,over=False):
        q=[P(p) for p in l]
        if low:
            for i in range(0,len(q)-3,5): D.line(q[i:i+4],fill=(120,96,64,255),width=max(2,int(w*Z)))
        else: D.line(q,fill=(92,74,48,255),width=int(w*Z)+3,joint='curve'); D.line(q,fill=(244,226,178,255),width=max(2,int(w*Z)),joint='curve')
    for r,l in roads: road(l,5,r.get('low'))
    for n,m in maps.items():
        ax,ay=W['at'][n]
        for s in m['shapes']:
            if s['layer']=='space': D.polygon([P((a+ax,b+ay)) for a,b in s['line']],fill=(236,216,170,255))
        for v in m['ways']:
            if v['kind'] not in('creek','stream','ferry'): D.line([P((a+ax,b+ay)) for a,b in v['line']],fill=(244,226,178,255) if v['kind']!='mud path' else (150,122,84,255),width=max(2,int(v['w']*Z*.8)),joint='curve')
        hs_=[(q[0],q[1],q[2],q[3],q[4]) for q in m['houses']]+[(p['x'],p['y'],p['w'],p['d'],math.radians(p['a'])) for p in m['pins'] if p['kind']=='building']
        for cx,cy,w,d,a in hs_:
            c,s=math.cos(a),math.sin(a); D.polygon([P((ax+cx+u*c-v*s,ay+cy+u*s+v*c)) for u,v in((-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2))],fill=(150,78,58,255))
    def text(p,t,f,fill=(255,255,255),b=(40,34,28)):
        D.text(p,t,font=f,fill=fill,anchor='mm',stroke_width=3,stroke_fill=b,align='center')
    for r,l,ta in bridges:   # a crossing: the upper road again, as a bridge
        seg=l[np.abs(along(l)-ta)<26]
        D.line([P(p) for p in seg],fill=(40,30,22,255),width=13); D.line([P(p) for p in seg],fill=(255,240,200,255),width=7)
    for n,m in maps.items():
        if n=='strand_road': continue
        ax,ay=W['at'][n]; w,hh=m['size']; text(P((ax+w/2,ay+hh/2)),m['name'].replace(' ','\n',1),F(30))
    for r,l in roads:
        if r['name'].endswith(', south'): continue
        s=(length(l)+56)/6.9+(82 if r['name']=='The long way' else 0)   # that one goes on over the Strand road and down to the market
        text(P(l[int(len(l)*r.get('label',.5))]),'%s\n%d s'%(r['name'],round(s/5)*5),F(19),(255,240,190))
    o=W['at']['strand_road']; text(P((o[0]+70,o[1]+66)),'Strand road\n65 s',F(19),(255,240,190))
    for q in W['wilds']: text(P(q['at']),q['name'],ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf',24),(214,236,206))
    D.line([(60,im.height-50),(60+250*Z,im.height-50)],fill=(255,255,255,255),width=6); text((60+125*Z,im.height-75),'250 m',F(20))
    im.save(out)
