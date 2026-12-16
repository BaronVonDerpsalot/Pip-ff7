import json, os, sys, math, collections
from shapely.geometry import Polygon
from shapely.affinity import rotate, translate
D = json.load(open('wick_specs.json'))
PICK = [("market_square","sd56f9v","wide"),("organ_courtyard","sz643p0","wide"),("hall_square","srwvhav","wide"),
 ("lantern_avenue","s7gs77e","wide"),("stair_alley","s5ebrmr","wide"),("reed_row_crossing","sa7mbsd","wide"),
 ("old_willow","sr1epnq","mid"),("dumpling_stand","schhfb6","close"),("treaty_stone","sa3u6dw","close"),("toads_gate","s15wp4k","close")]
FLAT = {"outer","ground","paving","path","kerb","bank","water","door","log"}   # not standing objects ("log" = bench seats here)
def foot(b):
    w, d = b["w"], b["d"]
    if b["shape"] in ("cyl","ellipse"):
        from shapely.geometry import Point
        from shapely.affinity import scale
        return rotate(scale(Point(0,0).buffer(1,16), w/2, d/2), -b["yaw"], origin=(0,0)) if False else scale(Point(0,0).buffer(1,16), w/2, d/2)
    return Polygon([(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)])
def place(b):
    f = foot(b)
    # Godot rotation_degrees.y; world x east, z south. local->world: x' = x cos + z sin, z' = -x sin + z cos
    th = math.radians(b["yaw"]); import shapely.affinity as A
    f = A.affine_transform(f, [math.cos(th), math.sin(th), -math.sin(th), math.cos(th), b["x"], b["z"]])
    return f
def kind_of(roles, boxes):
    r = collections.Counter(roles)
    if "stall" in r or "awning" in r: return "stall"
    if "trunk" in r or "canopy" in r: return "tree"
    if "wall" in r and "roof" in r: return "house"
    if "stone" in r and any(b["shape"]=="cyl" and b["w"]>3 for b in boxes if b["role"]=="stone"): return "fountain"
    if "stone" in r: return "stone"
    if "lamp" in r: return "lamp"
    if "barrel" in r: return "barrel"
    if "crate" in r: return "crate"
    if "fence" in r: return "fence"
    if "bush" in r: return "bush"
    if "rock" in r: return "rock"
    if "block" in r: return "block"
    if "post" in r: return "post"
    return sorted(r)[0]
os.makedirs('specs', exist_ok=True)
summary = {}
for slug, sid, cls in PICK:
    v = D[sid]; s = json.loads(json.dumps(v['spec']))
    bx = s['boxes']
    for i, b in enumerate(bx): b['oid'] = f"p{i}"
    idx = [i for i, b in enumerate(bx) if b['role'] not in FLAT]
    polys = {i: place(bx[i]).buffer(0.03) for i in idx}
    par = {i: i for i in idx}
    def find(x):
        while par[x] != x: par[x] = par[par[x]]; x = par[x]
        return x
    for a in idx:
        for b in idx:
            if a < b and polys[a].intersects(polys[b]):
                za = (bx[a]['y'], bx[a]['y']+bx[a]['h']); zb = (bx[b]['y'], bx[b]['y']+bx[b]['h'])
                if za[0] <= zb[1]+0.4 and zb[0] <= za[1]+0.4: par[find(a)] = find(b)
    groups = collections.defaultdict(list)
    for i in idx: groups[find(i)].append(i)
    cnt = collections.Counter(); info = []
    for g in groups.values():
        k = kind_of([bx[i]['role'] for i in g], [bx[i] for i in g])
        cnt[k] += 1; name = f"{k}_{cnt[k]}"
        for i in g: bx[i]['obj'] = name; bx[i]['case'] = k; bx[i]['occluder'] = True
        pts = [polys[i].centroid for i in g]
        info.append(dict(obj=name, kind=k, pieces=len(g), cx=round(sum(p.x for p in pts)/len(pts),1), cz=round(sum(p.y for p in pts)/len(pts),1)))
    s['name'] = v['name']
    for tag, pat in (("on", None), ("off", "none")):
        sp = json.loads(json.dumps(s))
        if pat: sp['roadPattern'] = pat
        json.dump({"specs": [sp]}, open(f'specs/{slug}_{tag}.json', 'w'))
    summary[slug] = dict(id=sid, name=v['name'], district=v['district'], cls=cls, objects=info, camera=s['camera'], art=v['artPrompt'], props=v['props'], env=v['env'], depthby=(v['depth'] or {}).get('by'))
    print(slug, dict(cnt))
json.dump(summary, open('summary.json','w'), indent=1)
