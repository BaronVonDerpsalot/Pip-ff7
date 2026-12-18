"""Tag the extended blockouts with objects for the occlusion check (THE-161): mkspecs.py's grouping (touching standing pieces form one
object with a kind), applied to mk_all.py's specs.json for any scenes. Writes <out>/<slug>.json (one tagged spec each, render with
render.gd) and <out>/summary.json (the objects per scene, for sam_da.py and check.py in tools/blockout/paint_test).
usage: python3 tag.py <ext/specs.json> <ext/meta.json> <out_dir> slug[,slug...]"""
import json, os, sys, math, collections
from shapely.geometry import Polygon
from shapely.affinity import rotate, translate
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
S = {s["id"]: s for s in json.load(open(sys.argv[1]))["specs"]}; M = json.load(open(sys.argv[2])); OUT = sys.argv[3]
os.makedirs(OUT, exist_ok=True); summary = {}
for slug in sys.argv[4].split(","):
    s = json.loads(json.dumps(S[slug])); bx = s["boxes"]
    for i, b in enumerate(bx): b["oid"] = f"p{i}"
    idx = [i for i, b in enumerate(bx) if b["role"] not in FLAT]
    polys = {i: place(bx[i]).buffer(0.03) for i in idx}; par = {i: i for i in idx}
    def find(x):
        while par[x] != x: par[x] = par[par[x]]; x = par[x]
        return x
    for a in idx:
        for b in idx:
            if a < b and polys[a].intersects(polys[b]):
                za = (bx[a]["y"], bx[a]["y"] + bx[a]["h"]); zb = (bx[b]["y"], bx[b]["y"] + bx[b]["h"])
                if za[0] <= zb[1] + 0.4 and zb[0] <= za[1] + 0.4: par[find(a)] = find(b)
    groups = collections.defaultdict(list)
    for i in idx: groups[find(i)].append(i)
    cnt = collections.Counter(); info = []
    for g in groups.values():
        k = kind_of([bx[i]["role"] for i in g], [bx[i] for i in g]); cnt[k] += 1; name = f"{k}_{cnt[k]}"
        for i in g: bx[i]["obj"] = name; bx[i]["case"] = k; bx[i]["occluder"] = True
        pts = [polys[i].centroid for i in g]
        info.append(dict(obj=name, kind=k, pieces=len(g), cx=round(sum(p.x for p in pts) / len(pts), 1), cz=round(sum(p.y for p in pts) / len(pts), 1)))
    s["name"] = M[slug]["name"]; json.dump({"specs": [s]}, open(f"{OUT}/{slug}.json", "w"))
    summary[slug] = dict(name=M[slug]["name"], district=M[slug]["district"], objects=info, camera=s["camera"], art=M[slug]["artPrompt"], env=M[slug]["env"])
    print(slug, dict(cnt))
json.dump(summary, open(f"{OUT}/summary.json", "w"), indent=1)
