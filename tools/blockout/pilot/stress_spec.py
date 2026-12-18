"""Stress-test scene for hiding Pip: every hard case on one set, same camera as Pond Square. Writes spec.json (the map board's export shape, every
standing object tagged occluder) and cases.json (per case: the objects, and two Pip spots in world metres, 'behind' and 'front').
Usage: python3 stress_spec.py OUT_DIR"""
import json, sys, os
out = sys.argv[1]; os.makedirs(out, exist_ok=True)
base = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pond_square.fit.spec.json')))['specs'][0]
boxes = []; n = [0]
def B(role, shape, x, z, w, d, h, y=0.0, yaw=0.0, occ=True, case=None):
    n[0] += 1
    b = dict(x=x, y=y, z=z, yaw=yaw, shape=shape, role=role, w=w, d=d, h=h, oid='t%03d' % n[0], occluder=occ)
    if case: b['case'] = case
    boxes.append(b); return b
for b in base['boxes']:
    if b['role'] in ('outer', 'ground'): boxes.append(dict(b, occluder=False))
cases = {}
def case(cid, name, note, behind, front): cases[cid] = dict(name=name, note=note, behind=behind, front=front)
# A tall tree, right
B('trunk','cyl',9,-9,.7,.7,3.0,case='A'); B('canopy','cyl',9,-9,3.8,3.6,2.8,y=2.5,case='A')
case('A','Tall tree','trunk and a broad crown; Pip behind the trunk',[9,-10.0],[9,-7.0])
# B fountain pedestal with basin (the user's fountain case)
B('stone','cyl',-6,-6,4.4,4.4,.6,y=.1,case='B'); B('stone','cyl',-6,-6,1.2,1.2,2.0,y=.1,case='B'); B('stone','cyl',-6,-6,2.2,2.2,.3,y=2.0,case='B'); B('water','cyl',-6,-6,2.0,2.0,.08,y=2.2,occ=False,case='B')
case('B','Fountain','column and basin on a stone ring; Pip behind the column',[-6,-8.0],[-6,-3.6])
# C stall with awning
B('stall','box',-9,1,2.4,1.2,1.0,yaw=90,case='C'); B('awning','box',-9,1,2.8,2.0,.14,y=2.1,yaw=90,case='C')
for dz in (-1.1,1.1): B('post','box',-9,1+dz,.1,.1,2.1,yaw=90,case='C')
case('C','Stall and awning','counter and an awning above Pip; Pip behind the counter',[-10.6,1],[-7.3,1])
# D arch
B('post','box',3.2,-4,.5,.5,3.0,case='D'); B('post','box',6.0,-4,.5,.5,3.0,case='D'); B('wall','box',4.6,-4,3.4,.6,.5,y=3.0,case='D')
case('D','Arch','two posts and a lintel; Pip behind the left post (front spot: in the gap, in front of the arch line)',[3.2,-5.2],[4.6,-2.5])
# E thin fence and lamp posts
for i,x in enumerate((3.5,8.1,12.7)): B('fence','box',x,-11,4.6,.2,1.0,case='E')
for x in (5.8,10.4): B('lamp','cyl',x,-11,.2,.2,3.0,case='E'); B('lamp','cyl',x,-11,.6,.6,.45,y=2.9,case='E')
case('E','Thin fence and lamp posts','1 m fence with lamp posts; Pip behind the fence',[8.1,-12.0],[8.1,-9.6])
# F pergola: Pip stands UNDER it (should stay visible)
for dx in (-1.6,1.6):
    for dz in (-1.6,1.6): B('post','box',3.5+dx,4.5+dz,.15,.15,2.4,case='F')
B('awning','box',3.5,4.5,3.8,3.8,.2,y=2.4,case='F')
case('F','Pergola','roof on four posts; Pip stands under it and must stay whole',[3.5,3.9],[3.5,7.6])
# G low wall
B('stone','box',-0.5,-1.0,4.0,.5,.5,case='G')
case('G','Low wall','0.5 m wall, only his legs are behind it',[-0.5,-2.0],[-0.5,0.7])
# H raised step
B('deck','box',-3.2,2.5,5.0,3.0,.45,case='H')
case('H','Raised step','0.45 m platform; Pip on it must stay whole, Pip behind it loses his feet',[-3.2,0.2],[-3.2,2.0])
# I near cluster: crates and barrel overlapping
B('crate','box',-3,9,.95,.95,.95,yaw=30,case='I'); B('crate','box',-2.2,9.6,.95,.95,.95,yaw=60,case='I'); B('crate','box',-2.7,9.2,.95,.95,.95,y=.95,yaw=10,case='I'); B('barrel','cyl',-1.4,9.0,.9,.9,.95,case='I')
case('I','Near crate and barrel cluster','overlapping props about 14 m from the camera; Pip behind the stack',[-2.5,7.6],[-2.5,11.5])
# J far houses
for x,h in ((-9,4.6),(-3,5.2),(3,4.9)):
    B('wall','box',x,-15,4.6,4.5,h,case='J'); B('roof','gable',x,-15,4.9,5.0,1.8,y=h,case='J')
case('J','Far houses','three houses about 40 m away; Pip in front of a door',[-3,-12.8],[-3,-12.8])
# K near barrel and L lamp
B('barrel','cyl',3.2,11,.9,.9,.95,case='K'); case('K','Near barrel','the closest object, about 13 m',[3.2,10.0],[3.2,12.6])
B('lamp','cyl',-0.5,8,.2,.2,3.0,case='L'); B('lamp','cyl',-0.5,8,.6,.6,.45,y=2.9,case='L'); case('L','Lamp post','thin post with a lantern; Pip behind it',[-0.5,7.2],[-0.5,9.4])
for b in boxes:   # which object a box belongs to: the case, except fence segments, lamp posts and houses are one object each
    c = b.get('case')
    if not c: continue
    b['obj'] = c + (str(round(b['x'])) if (c == 'J' or (c == 'E')) else '')
spec = dict(base, id='stress1', name='Stress Yard', boxes=boxes, exits=[])
json.dump({'district':'Stress','note':'stress-test scene for hiding Pip','specs':[spec]}, open(out + '/spec.json','w'))
json.dump(cases, open(out + '/cases.json','w'), indent=1)
print(len(boxes), 'boxes,', len(cases), 'cases')
