import json,math,sys,re
d=json.load(open('data/kart/divide.json'))
P=[p[:2] for p in d['points']+d['cut']['points']]
E=list(zip(P,P[1:]))
def seg(q,a,b):
    dx,dy=b[0]-a[0],b[1]-a[1];L=dx*dx+dy*dy
    t=max(0,min(1,((q[0]-a[0])*dx+(q[1]-a[1])*dy)/L)) if L else 0
    return math.dist(q,(a[0]+t*dx,a[1]+t*dy))
for l in open(sys.argv[1]):
    m=re.match(r'PATCH (\S+) (\S+) (.*)',l)
    if m:
        q=(float(m[1]),float(m[2])); s=min(seg(q,a,b) for a,b in E if math.dist(a,b)<15)
        if s>5: print(m[1],m[2],m[3],'lap %.0f'%s)
