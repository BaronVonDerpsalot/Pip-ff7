#!/usr/bin/env python3
"""Builds the muck that hides the sleeping giant until Pip wakes him (THE-451, docs/recipes/giant.md).

  python3 tools/giant/muck.py     about 20 s; needs what build.py needs, and reads the giant.glb and crag.glb that build.py made

While he sleeps his head is pulled back into the rock (BACK), and the cliff carries on across the hole in front of him, in the same beds and
colours. That front is cut into pieces along its facets, so no crack shows until they fall. Writes assets/giant/muck.json: the corners, and
for each piece where its middle is, when it lets go, where it lands and how long it takes. giant.gd plays it and giant_muck.gdshader moves it."""
import base64, json, os, sys, zlib
import numpy as np, trimesh
from scipy import ndimage
from scipy.spatial import cKDTree
sys.path.insert(0, os.path.dirname(__file__))
import build
from build import BIG, CELL, OUT, STONES, X, Z, noise, sstep, ready

BACK = np.array([0.0, -1.6, -5.6])    # where his head is while he sleeps, from where it is awake
NEST = 2.0                            # metres between the middles of the pieces, up the cliff; they are twice as wide as tall
THICK = 1.5
G = 9.8
STEP = 0.5                            # metres between the samples of the front
EYES = {-1: (-0.165, 0.166), 1: (0.195, 0.166)}
EYE_AT, FACE_AT, REST_AT = (1.7, 2.5), (4.3, 5.4), (5.2, 6.7)    # seconds after he stirs that they let go
rng = np.random.default_rng(4510)


def load(name):
    return trimesh.load(os.path.join(OUT, name + ".glb"), force="mesh", process=False)


def front_of(mesh, xs, ys, start):
    """How far forward the mesh comes at each x, y, seen from straight in front; nan where there is none."""
    gx, gy = np.meshgrid(xs, ys, indexing="ij")
    o = np.stack([gx, gy, np.full(gx.shape, start)], -1).reshape(-1, 3)
    at, ray, _ = mesh.ray.intersects_location(o, np.tile([0, 0, -1.0], (len(o), 1)))
    out = np.full(len(o), -np.inf)
    np.maximum.at(out, ray, at[:, 2])
    out[np.isinf(out)] = np.nan
    return out.reshape(gx.shape)


def hollowed(s, crag):
    """Takes out the rock that build.py left inside him, which nobody could see until he drew his head back out of it. And makes the outer edge,
    which gives way in blots to the plain country, a surface of its own: a shader with `discard` in it is far dearer. Rewrites crag.glb."""
    at = np.array(crag.triangles)
    deep = build.sample(s, "him", at.reshape(-1, 3).astype(float)).reshape(-1, 3)
    gone = (deep.max(1) < 0.0) & (at[:, :, 1].mean(1) > s["foot"] - 0.55 * BIG)
    path = os.path.join(OUT, "crag.glb")
    g = ready.Glb(path)
    both = g.js["meshes"][0]["primitives"]
    t = np.concatenate([g.read(q["indices"]) for q in both]).reshape(-1, 3)
    assert len(t) == len(gone)
    if gone.any() or len(both) == 1:
        t = t[~gone]
        edge = (g.read(both[0]["attributes"]["TEXCOORD_0"])[:, 0][t] < 12.5).any(1)
        if len(both) == 1:
            g.js["accessors"].append(dict(g.js["accessors"][both[0]["indices"]]))
            g.js["materials"].append({**g.js["materials"][0], "name": "edge"})
            both.append({**both[0], "indices": len(g.js["accessors"]) - 1, "material": len(g.js["materials"]) - 1})
        for q, part in zip(both, (~edge, edge)):
            g.replace(q["indices"], t[part].reshape(-1, 1))
        g.write(path)
        print(int((~edge).sum()), "triangles of crag and", int(edge.sum()), "of its edge")
    print(int(gone.sum()), "triangles of rock taken out from inside him")
    return trimesh.Trimesh(crag.vertices, crag.faces[~gone], process=False)


def shade(crag):
    """A plain stand-in that casts the crag's shadows, a sixth of its triangles with their corners shared. Nobody sees it."""
    m = trimesh.Trimesh(np.round(crag.vertices, 3), crag.faces, process=False)
    m.merge_vertices(merge_tex=True, merge_norm=True)
    v, t = np.array(m.vertices, np.float32), np.array(m.faces).reshape(-1).astype(np.uint32)
    t = ready.simplify(np.ascontiguousarray(v), np.array(ready.corner_normals(v, t), np.float32), np.zeros((len(v), 2), np.float32), t, 7000)
    used, t = np.unique(t, return_inverse=True)
    print(len(t) // 3, "triangles and", len(used), "corners to cast the shadows")
    return v[used], t.reshape(-1, 3)[:, ::-1].reshape(-1).astype(np.int32)


def filled(grid, hole):
    """The grid with its hole spanned smoothly from its rim."""
    near = ndimage.distance_transform_edt(hole, return_distances=False, return_indices=True)
    out = grid[tuple(near)]
    for _ in range(1500):
        out = np.where(hole, ndimage.uniform_filter(out, 3, mode="nearest"), out)
    return out


def main():
    info = json.load(open(os.path.join(OUT, "crag.json")))
    foot = info["foot"]
    him, crag = load("giant"), load("crag")
    place = np.array(him.vertices)
    build.TRI = np.array(him.faces)
    s = build.solid(place)
    own = place / BIG
    with_head = sstep(-0.70, -0.45, own[:, 1] + 0.25 * own[:, 2])       # as in giant.gdshader
    asleep = trimesh.Trimesh(place + [0, foot, 0] + BACK * with_head[:, None], him.faces, process=False)
    awake = trimesh.Trimesh(place + [0, foot, 0], him.faces, process=False)

    crag = hollowed(s, crag)
    cast, cast_of = shade(crag)
    xs, ys = np.arange(-17, 17.01, STEP), np.arange(info["front"] - 3, info["top"] + 7, STEP)
    gx, gy = np.meshgrid(xs, ys, indexing="ij")
    rock, face, was = (front_of(m, xs, ys, 15.0) for m in (crag, asleep, awake))
    # The hole: where he shows now, and a metre and a half round that, up to a skyline drawn across from the rock on either side
    tops = np.array([ys[np.flatnonzero(~np.isnan(r))[-1]] if (~np.isnan(r)).any() else ys[0] for r in rock])
    side = np.abs(xs) > 11.5
    sky = np.interp(xs, xs[side], ndimage.uniform_filter1d(tops[side], 3)) + 0.9 * noise((len(xs),), (7,), 3) + 1.2 * (1 - sstep(4, 11, np.abs(xs)))
    sky = np.maximum(sky, info["top"] + BACK[1] + 1.6)
    shown = ~np.isnan(was) & ~(was < np.nan_to_num(rock, nan=-99))
    hole = ndimage.binary_dilation(shown, iterations=3) | np.isnan(rock) | ((rock < -2.0) & (np.abs(gx) < 13))
    bed = ndimage.map_coordinates(s["beds"], [(gx - X[0]) / CELL, (gy - s["gy"][0]) / CELL, (np.nan_to_num(rock, nan=0) * 0 + 2 - Z[0]) / CELL], order=1, mode="nearest")
    smooth = ndimage.gaussian_filter(filled(np.nan_to_num(rock, nan=-3.0), hole), 1.0) + 1.5 * np.exp(-(gx / 9.0) ** 2)
    # he is under there: the rock swells where his brow and nose are, if you know to look
    skin = np.where(np.isnan(face), -30.0, face)
    skin = ndimage.gaussian_filter(ndimage.grey_dilation(skin, footprint=np.hypot(*np.mgrid[-3:4, -3:4]) < 3.3), 0.9) + 0.8
    front = np.maximum(smooth + 0.6, skin) + np.maximum(2.5 - np.abs(smooth + 0.6 - skin), 0) ** 2 / 10 - bed * 0.9
    over = gy - (sky[:, None] - 2.5)
    front -= 0.55 * np.maximum(over, 0) ** 2
    keep = hole & (front > np.nan_to_num(rock, nan=-99) - 0.5) & (gy < sky[:, None] + 1.0)
    keep = ndimage.binary_fill_holes(ndimage.binary_opening(keep, iterations=2))
    which, _ = ndimage.label(keep)
    keep = which == np.argmax(np.bincount(which[keep]))          # nothing floats

    ids = np.arange(gx.size).reshape(gx.shape)
    v = np.stack([gx, gy, front], -1).reshape(-1, 3).astype(np.float32)
    q = keep[:-1, :-1] & keep[1:, :-1] & keep[:-1, 1:] & keep[1:, 1:]
    a, b, c, d = ids[:-1, :-1][q], ids[1:, :-1][q], ids[1:, 1:][q], ids[:-1, 1:][q]
    t = np.concatenate([np.stack([a, b, c], 1), np.stack([a, c, d], 1)])
    used, t = np.unique(t, return_inverse=True)
    v, t = v[used], t.reshape(-1).astype(np.uint32)
    v[:, :2] += rng.uniform(-0.14, 0.14, (len(v), 2))
    nor = ready.corner_normals(v, t).astype(np.float32)
    t = ready.simplify(np.ascontiguousarray(v), nor, np.zeros((len(v), 2), np.float32), t, 3400).reshape(-1, 3)

    # Pieces: every facet goes to the nearest middle, so the joins follow the facets
    squash = np.array([0.5, 1.0, 0.25])
    mid = v[t].mean(1)
    left = np.flatnonzero(np.ones(len(mid), bool))
    mids = []
    far = np.full(len(mid), np.inf)
    i = rng.integers(len(mid))
    while True:
        mids.append(mid[i])
        far = np.minimum(far, np.linalg.norm((mid - mid[i]) * squash, axis=1))
        i = int(np.argmax(far * rng.uniform(0.75, 1, len(far))))
        if far[i] < NEST * 0.72:
            break
    piece = cKDTree(np.array(mids) * squash).query(mid * squash)[1]

    corners, normals, colours, uvs, first, second = [], [], [], [], [], []
    lumps, tris = [], 0
    eyes = [np.array([x * BIG, foot + y * BIG + BACK[1] - 1.3]) for x, y in EYES.values()]
    # (a metre or so under his eyes: Pip looks up at them from far below, through the hole)
    ground = lambda x, z: float(np.interp(z, s["gz"], s["base"][int((x - X[0]) / CELL)]))

    def put(p, n, colour, uv, c0, c1):
        corners.append(p); normals.append(n); colours.append(colour); uvs.append(uv)
        first.append(np.tile(c0, (len(p), 1))); second.append(np.tile(c1, (len(p), 1)))

    for k in range(len(mids)):
        f = t[piece == k]
        if len(f) < 2:
            pass
        if not len(f):
            continue
        p = v[f]
        at = p.reshape(-1, 3).mean(0) - [0, 0, THICK * 0.4]
        size = float(np.sqrt(np.ptp(p[..., 0]) * np.ptp(p[..., 1])))
        eye = [np.linalg.norm(at[:2] - e) for e in eyes]
        off = np.hypot(at[0] / 8.5, (at[1] - eyes[0][1] - 0.3) / 11.0)
        if min(eye) < 2.6:
            lets_go = EYE_AT[int(np.argmin(eye))] + rng.uniform(-0.15, 0.25)
        elif off < 0.75:
            lets_go = rng.uniform(*FACE_AT)
        else:
            lets_go = rng.uniform(*REST_AT)
        if rng.random() < 0.06 and min(eye) > 2.3:
            lets_go = rng.uniform(0.7, 1.7)                # the first few, before you know what is going on
        # It lands out in front of him and to the sides, clear of the wool, and only some of it is still a stone by then
        lx = at[0] * 1.15 + np.sign(at[0] or 1) * rng.uniform(0.5, 4.0)
        lz = max(at[2], 4.0) + rng.uniform(2.0, 8.0)
        stays = size > 1.2 and rng.random() < 0.34 and abs(lx) > 5.0
        end = rng.uniform(0.38, 0.6) if stays else 0.0
        hit = crag.ray.intersects_location([[lx, at[1] + 1, lz]], [[0, -1.0, 0]])[0]
        ly = float(hit[:, 1].max()) if len(hit) else ground(lx, lz)
        up = 0.3 + 1.5 * (np.sin(np.float64(at @ [12.99, 78.23, 37.72])) * 43758.5 % 1)     # near enough the shader's
        drop = max(at[1] - ly, 0.2)
        takes = (up + np.sqrt(up * up + 2 * G * drop)) / G
        c0, c1 = [*at, lets_go], [lx, ly + size * end * 0.12, lz, end]
        lumps.append([round(float(n), 2) for n in (*at, lets_go, *c1, takes, size)])

        fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        fn /= np.maximum(np.linalg.norm(fn, axis=1, keepdims=True), 1e-9)
        steep = fn[:, 1] < 0.70
        beds = (p.mean(1)[:, 1] + 1.2 * np.sin(p.mean(1)[:, 0] * 0.13)) / 3.1
        col = STONES[(np.floor(beds).astype(int) * 3) % 5] * rng.uniform(0.95, 1.05, (len(f), 1))
        rgba = np.concatenate([col, np.where(steep, 255, 0)[:, None]], 1)
        put(p.reshape(-1, 3), np.repeat(fn, 3, 0), np.repeat(rgba, 3, 0), np.tile([50.0, 0.0], (len(f) * 3, 1)), c0, c1)
        # its back, drawn in, and its sides
        behind = lambda w: at + (w - at) * [0.72, 0.72, 0.5] - [0, 0, THICK]
        edges = {}
        for tri_ in f:
            for i, j in ((0, 1), (1, 2), (2, 0)):
                e = (tri_[i], tri_[j])
                if e[::-1] in edges:
                    del edges[e[::-1]]
                else:
                    edges[e] = 1
        wall = [behind(p[:, ::-1])]
        for i, j in edges:
            wi, wj = v[i].astype(float), v[j].astype(float)
            bi, bj = behind(wi), behind(wj)
            wall.append(np.array([[wj, wi, bi], [wj, bi, bj]]))
        w = np.concatenate(wall)
        wn = np.cross(w[:, 1] - w[:, 0], w[:, 2] - w[:, 0])
        wn /= np.maximum(np.linalg.norm(wn, axis=1, keepdims=True), 1e-9)
        dark = np.array([0x6b, 0x56, 0x42]) * rng.uniform(0.85, 1.1, (len(w), 1))           # earth on the back of it
        put(w.reshape(-1, 3), np.repeat(wn, 3, 0), np.repeat(np.concatenate([dark, np.full((len(w), 1), 255)], 1), 3, 0), np.tile([50.0, 1.0], (len(w) * 3, 1)), c0, c1)
        # grass on its ledges and hanging from its lip, as blades of the same mesh so that it falls with it
        area = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) / 2
        for i in range(len(f)):
            many = rng.poisson(area[i] * (1.5 if fn[i, 1] > 0.55 else 0.5 if fn[i, 1] > 0.3 else 0.07))
            for _ in range(many):
                r = np.sort(rng.random(2))
                root = p[i, 0] * r[0] + p[i, 1] * (r[1] - r[0]) + p[i, 2] * (1 - r[1])
                hangs = fn[i, 1] < 0.3
                tall = rng.uniform(0.6, 1.3) * (1.5 if hangs else 1.0)
                blades = []
                for _ in range(5):
                    turn = rng.uniform(0, 2 * np.pi)
                    out_ = np.array([np.cos(turn), 0, np.sin(turn)])
                    wide = np.array([-out_[2], 0, out_[0]]) * 0.09
                    h = tall * rng.uniform(0.6, 1)
                    o = root + out_ * rng.uniform(0, 0.25) - fn[i] * 0.05
                    tip = o + (out_ * 0.22 * h + [0, -h, 0.45] if hangs else out_ * 0.4 * h + [0, h, 0.12])
                    blades.append([o - wide, o + wide, tip])
                bl = np.array(blades).reshape(-1, 3)
                ends = np.tile([[50.0, 3.0], [50.0, 3.0], [50.0, 4.0]], (5, 1))
                put(bl, np.tile([0, 1.0, 0], (15, 1)), np.tile([255.0] * 4, (15, 1)), ends, c0, c1)

    pos = np.concatenate(corners).astype(np.float32)
    cat = lambda q, kind=np.float32: np.concatenate(q).astype(kind)
    pack = lambda q: base64.b64encode(zlib.compress(q.tobytes(), 9)).decode()
    # Godot's front faces go round the other way
    flip = np.arange(len(pos)).reshape(-1, 3)[:, ::-1].reshape(-1)
    parts = dict(corners=pos[flip], normals=cat(normals)[flip], colours=(cat(colours).clip(0, 255) / 255)[flip], uvs=cat(uvs)[flip], first=cat(first)[flip], second=cat(second)[flip])
    data = {"about": "Made by tools/giant/muck.py. Metres in the giant's own frame.", "back": BACK.tolist(), "count": len(pos),
            "pieces": lumps, **{n: [int(q.nbytes), pack(q.astype(np.float32))] for n, q in parts.items()},
            "cast": [int(cast.nbytes), pack(cast)], "cast_of": [int(cast_of.nbytes), pack(cast_of)]}
    out = os.path.join(OUT, "muck.json")
    json.dump(data, open(out, "w"), separators=(",", ":"))
    print(len(lumps), "pieces,", len(pos) // 3, "triangles,", os.path.getsize(out) // 1024, "KB; last one down at %.1f s" % max(l[3] + l[8] for l in lumps))


if __name__ == "__main__":
    main()
