#!/usr/bin/env python3
"""Builds the sleeping giant of the Broken Hills and the crag he is buried in (THE-451, docs/recipes/giant.md).

  python3 tools/giant/build.py <raw Meshy head.glb>     about a minute; needs numpy scipy trimesh scikit-image meshoptimizer pillow

The crag is made round him and not the other way about: rock, rubble and ground are one solid, and wherever it meets him it is drawn
up over him a little, so there is no clean edge anywhere. Writes assets/giant/: giant.glb (him), giant_base.png (his paint; its alpha is 0
on the eyeballs), crag.glb (the land, in metres round his middle) and crag.json (where tufts, stones and the nest go).
Change a number below, run it again, import, and look: scratch/giant/look.tscn."""
import base64, io, json, os, sys, zlib
import numpy as np, trimesh
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree
from skimage import measure
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "art3d"))
import ready

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "assets", "giant")
AT = np.array([378.0, -62.0])     # his middle on the one map (world.json's metres)
TURN = np.radians(-45.0)          # the way he faces: south-west, into the sun and down to the Quay road
BIG = 13.0                        # metres to one of the model's units: he is 25 m from the jumper's collar to the top of his hair
SUNK = -1.0                       # how far the collar's lowest edge is under the ground in front of him, before the rubble is heaped on it
CELL = 0.6                        # metres between the samples of the solid
X, Z = (-66.0, 66.0), (-58.0, 74.0)
LIFT = (0.04, 0.30)               # the land here lies this far over the wild's own plain ground: at its edges, and further in
ROAD = 4.2                        # and keeps this far from the middle of a road
TREE = (12.5, 6.5)                # the big oak at his left shoulder: x, z
rng = np.random.default_rng(451)


def sstep(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def noise(shape, step, seed):
    """Smooth noise over a grid, about -1 to 1, its lumps `step` (per axis) samples apart."""
    step = np.broadcast_to(step, len(shape))
    r = np.random.default_rng(seed).uniform(-1, 1, [int(n / s) + 4 for n, s in zip(shape, step)])
    at = np.meshgrid(*[np.arange(n) / s + 1 for n, s in zip(shape, step)], indexing="ij", sparse=False)
    return ndimage.map_coordinates(r, at, order=2 if len(shape) == 2 else 1, mode="nearest").astype(np.float32) * 1.5


def to_world(x, z):
    return AT[0] + x * np.cos(TURN) + z * np.sin(TURN), AT[1] - x * np.sin(TURN) + z * np.cos(TURN)


def wild():
    d = json.load(open(os.path.join(ROOT, "data/town_maps/world_ground.json")))
    raw = np.frombuffer(zlib.decompress(base64.b64decode(d["cm"])), "<i2").reshape(d["ny"], d["nx"]).astype(np.int32)
    return d, np.cumsum(raw, 1) * 0.01


def height(d, h, x, z):
    return ndimage.map_coordinates(h, [(z - d["box"][1]) / d["cell"], (x - d["box"][0]) / d["cell"]], order=1)


# --- Him ------------------------------------------------------------------------------------------------------------------------

def head(path):
    g = ready.Glb(path)
    p = g.prims()[0]
    pos = g.read(p["attributes"]["POSITION"]).astype(np.float32)
    uv = g.read(p["attributes"]["TEXCOORD_0"]).astype(np.float32)
    idx = g.read(p["indices"]).reshape(-1).astype(np.uint32)
    nor = ready.corner_normals(pos, idx).astype(np.float32)
    small = ready.simplify(np.ascontiguousarray(pos), nor, uv, np.ascontiguousarray(idx), 30000)
    used, small = np.unique(small, return_inverse=True)
    tex = g.js["textures"][g.js["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
    pic = Image.open(io.BytesIO(g.blobs[g.js["images"][tex]["bufferView"]])).convert("RGB")
    return pos[used], nor[used], uv[used], small.reshape(-1, 3), pic


def within(line, p):
    """Which of the spots `p` are inside the outline."""
    line, yes = np.array(line), np.zeros(len(p), bool)
    for a, b in zip(line, np.roll(line, -1, 0)):
        with np.errstate(divide="ignore", invalid="ignore"):
            yes ^= ((a[1] > p[:, 1]) != (b[1] > p[:, 1])) & (p[:, 0] < (b[0] - a[0]) * (p[:, 1] - a[1]) / (b[1] - a[1]) + a[0])
    return yes


def round_eyes(pos):
    """His eyeballs as smooth bulges: Meshy digs a pit for each pupil, and a pit casts a shadow on the lid drawn over it."""
    for line in EYES.values():
        inn = np.flatnonzero(within(line, pos[:, :2]) & (pos[:, 2] > 0.2))
        x, y, z = (pos[inn] - pos[inn].mean(0)).T
        a = np.stack([np.ones(len(x)), x, y, x * x, y * y], 1)
        keep = np.ones(len(x), bool)
        for _ in range(6):                     # what lies well under the bulge is pit: leave it out and fit again
            fit = a @ np.linalg.lstsq(a[keep], z[keep], rcond=None)[0]
            keep = z > fit - 0.003
        pos[inn, 2] += np.maximum(fit - z, 0)
        print(len(inn), "corners in an eye, moved by up to %.3f" % np.maximum(fit - z, 0).max())


def texel_places(pos, uv, tri, size):
    """Which spot on him each pixel of his paint is at (nan where none)."""
    out = np.full((size, size, 3), np.nan, np.float32)
    px = uv * size
    for t in tri:
        a, b, c = px[t]
        lo, hi = np.floor(np.minimum(np.minimum(a, b), c)).astype(int), np.ceil(np.maximum(np.maximum(a, b), c)).astype(int)
        lo, hi = np.clip(lo, 0, size), np.clip(hi, 0, size)
        if (hi <= lo).any():
            continue
        x, y = np.meshgrid(np.arange(lo[0], hi[0]) + 0.5, np.arange(lo[1], hi[1]) + 0.5)
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9:
            continue
        u = ((b[1] - c[1]) * (x - c[0]) + (c[0] - b[0]) * (y - c[1])) / d
        v = ((c[1] - a[1]) * (x - c[0]) + (a[0] - c[0]) * (y - c[1])) / d
        ok = (u > -0.02) & (v > -0.02) & (u + v < 1.02)
        where = u[ok][:, None] * pos[t[0]] + v[ok][:, None] * pos[t[1]] + (1 - u - v)[ok][:, None] * pos[t[2]]
        out[lo[1]:hi[1], lo[0]:hi[0]][ok] = where
    return out


# The eyes' openings, drawn round by eye on a flat picture of his paint (scratch/giant/eyes.py): x, y in the model's units.
# Another head wants these again, and the numbers of his eyes in scripts/towns/giant.gdshader.
EYES = {-1: [(-0.2457, 0.1493), (-0.2371, 0.1621), (-0.2229, 0.173), (-0.2057, 0.1807), (-0.1857, 0.1901), (-0.1657, 0.195), (-0.1457, 0.1964), (-0.1286, 0.1959), (-0.1186, 0.1907),
         (-0.11, 0.1821), (-0.1014, 0.1721), (-0.1, 0.165), (-0.1086, 0.1579), (-0.1243, 0.1507), (-0.14, 0.1436), (-0.1571, 0.1379), (-0.1743, 0.135), (-0.1943, 0.1379), (-0.21, 0.1421), (-0.2214, 0.1484), (-0.2343, 0.1501)],
        1: [(0.1271, 0.1644), (0.1314, 0.1764), (0.1414, 0.1893), (0.1571, 0.1944), (0.1771, 0.1964), (0.1943, 0.195), (0.2143, 0.1893), (0.2343, 0.1807), (0.2543, 0.1721),
         (0.2686, 0.165), (0.2771, 0.155), (0.2657, 0.1513), (0.2514, 0.145), (0.2371, 0.1379), (0.22, 0.1336), (0.2, 0.135), (0.18, 0.1387), (0.1629, 0.1436), (0.1457, 0.1507), (0.1329, 0.1564)]}
SOFT = 0.012                      # the alpha runs from 0 to 1 over twice this, so that the edge stays sharp close to


def cut_eyes(pos, uv, tri, pic):
    """His paint, with how far outside an eye's opening each pixel lies in its alpha (half is the edge)."""
    size = pic.size[0]
    face = pos[tri].mean(1)
    near = (np.abs(face[:, 0]) < 0.35) & (face[:, 1] > 0.05) & (face[:, 1] < 0.3) & (face[:, 2] > 0.1)
    spot = texel_places(pos, uv, tri[near], size)
    known = ~np.isnan(spot[..., 0])
    p = spot[known][:, :2]
    out = np.full(len(p), 1.0)
    for line in EYES.values():
        line = np.array(line)
        away, inside = np.full(len(p), 9.0), np.zeros(len(p), bool)
        for a, b in zip(line, np.roll(line, -1, 0)):
            t = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
            away = np.minimum(away, np.linalg.norm(p - a - t[:, None] * (b - a), axis=1))
            cross = (a[1] > p[:, 1]) != (b[1] > p[:, 1])
            with np.errstate(divide="ignore", invalid="ignore"):
                inside ^= cross & (p[:, 0] < (b[0] - a[0]) * (p[:, 1] - a[1]) / (b[1] - a[1]) + a[0])
        out = np.minimum(out, 0.5 + 0.5 * np.where(inside, -away, away) / SOFT)
    alpha = np.full((size, size), 255, np.uint8)
    alpha[known] = np.clip(out, 0, 1) * 255
    done = pic.copy()
    done.putalpha(Image.fromarray(alpha))
    return done


# --- The land round him ---------------------------------------------------------------------------------------------------------

def solid(place):
    """Signed metres to the rock and to the whole of the land, over a grid in his own frame (y is the world's)."""
    d, wilds = wild()
    gx, gz = np.arange(X[0], X[1], CELL), np.arange(Z[0], Z[1], CELL)
    wx, wz = to_world(*np.meshgrid(gx, gz, indexing="ij"))
    base = height(d, wilds, wx, wz).astype(np.float32)
    road = np.full(base.shape, 99.0)
    for r in d["roads"]:
        line = np.array(r["line"])
        line = line[(np.abs(line - AT) < 110).all(1)]
        if len(line) > 1:
            fine = np.concatenate([a + (b - a) * np.linspace(0, 1, 6)[:, None] for a, b in zip(line, line[1:])])
            road = np.minimum(road, cKDTree(fine).query(np.stack([wx, wz], -1))[0])
    front = float(height(d, wilds, *to_world(np.array([0.0]), np.array([8.0])))[0])   # the ground at his chest
    gy = np.arange(base.min() - 2.0, front + 36.0, CELL)
    x, z = gx[:, None, None], gz[None, None, :]
    y = gy[None, :, None]
    shape = (len(gx), len(gy), len(gz))
    b = base[:, None, :]
    free = sstep(6.0, 20.0, road)[:, None, :]
    print("ground at his chest %.1f m, grid %s, nearest road %.1f m" % (front, shape, road[np.abs(gx) < 10].min()))

    foot = front - SUNK - place[:, 1].min()       # what to add to his own heights
    top = foot + place[:, 1].max()
    ax = np.abs(x)
    # The mountain: a wall behind his ears that comes forward either side of him and over his head, and slopes away behind.
    along = noise(shape[:1] + shape[2:], 14, 1)[:, None, :]
    tall = (29.0 + 4.5 * along) * (1 - sstep(16, 52, ax + 3 * along)) * (1 - sstep(6, 52, -z)) * free
    lumps = noise(shape, (18, 11, 18), 2) * 2.4 + noise(shape, (7, 5, 7), 3) * 0.7
    shelf = (y + 1.4 * along + 0.9 * noise((shape[0], 1, 1), (20, 1, 1), 5)) / 3.1
    ledges = (shelf - np.floor(shelf) - 0.5) * -1.5           # each bed of stone stands out at its foot
    arms = 8.5 * sstep(9.5, 18, ax) - 0.011 * np.maximum(ax - 18, 0) ** 2
    brow = 5.5 * sstep(top - 5.5, top + 1.5, y) - 0.42 * np.maximum(y - top - 2.0, 0)
    brow = brow - 3.0 * (1 - sstep(8.5, 11.5, ax)) * (1 - sstep(top - 8, top - 2, y)) * sstep(foot - 8, foot - 5, y)      # room for his ears
    low = 1.2 * (1 - sstep(0, 9, y - foot - 2))
    wall = z - (-3.2 + arms + np.where(ax < 13, brow, brow * (1 - sstep(13, 20, ax))) + low) + ledges + lumps
    rock = np.maximum(wall, (y - b - tall) * 0.75 + lumps * 0.7)
    # Rubble he has shaken loose, in a heap against the jumper and out over the grass.
    # Soil up round his collar like a scarf, lowest in front where the wool shows.
    scarf = (3.6 + 1.2 * along) * sstep(4.5, 8.5, ax - 0.2 * z) * (1 - sstep(10, 22, ax)) * (1 - sstep(3, 15, z))
    plinth = 1.5 * (1 - sstep(5, 9, z)) * (1 - sstep(5, 9, ax))      # he sits a little proud, so that the wool shows over the grass
    heap = (0.3 * sstep(4, 10, ax) * (1 + along) + scarf + plinth) * (1 - sstep(5.0, 24, z + 2 * along)) * (1 - sstep(16, 40, ax)) * free
    ground = (y - b - heap) * 0.85 + lumps * 0.22 * (heap > 0.05)
    for i in range(46):
        side, far = rng.uniform(-30, 30), rng.uniform(0, 1) ** 1.6
        bx, bz = side, (9.5 - 0.005 * side * side) + far * 24
        r = rng.uniform(0.5, 1.5) * (1.5 if i < 8 else 1.0) * (1 - 0.35 * far)
        ix, iz = int((bx - X[0]) / CELL), int((bz - Z[0]) / CELL)
        if road[ix, iz] < 8 or abs(side) < 6.5:
            continue
        by = base[ix, iz] + float(np.squeeze(heap)[ix, iz]) + r * 0.25
        box = tuple(slice(max(0, int((c - 2.4 * r - g[0]) / CELL)), int((c + 2.4 * r - g[0]) / CELL) + 2) for c, g in ((bx, gx), (by, gy), (bz, gz)))
        turn, flat = rng.uniform(0, 3.1), rng.uniform(0.6, 0.95)
        px, pz = (x[box[0]] - bx), (z[:, :, box[2]] - bz)
        qx, qz = px * np.cos(turn) - pz * np.sin(turn), px * np.sin(turn) + pz * np.cos(turn)
        py = (y[:, box[1]] - by) / flat
        stone = np.maximum(np.sqrt((qx / 1.25) ** 2 + py ** 2 + (qz / 0.85) ** 2) - r, (np.abs(qx) + np.abs(py) + np.abs(qz)) * 0.62 - r * 0.95)
        rock[box] = smin(rock[box], stone, 0.35)
    land = smin(rock, ground, 2.2)
    # Him: how far each spot near him is from his skin, minus inside. The land is drawn up over him where they meet.
    him = np.full(shape, 9.0, np.float32)
    lo = [int((place[:, 0].min() - 5 - X[0]) / CELL), max(0, int((foot + place[:, 1].min() - 5 - gy[0]) / CELL)), int((place[:, 2].min() - 5 - Z[0]) / CELL)]
    hi = [int((place[:, 0].max() + 5 - X[0]) / CELL), int((top + 5 - gy[0]) / CELL), int((place[:, 2].max() + 5 - Z[0]) / CELL)]
    box = tuple(slice(a, min(c, n)) for a, c, n in zip(lo, hi, shape))
    skin = trimesh.Trimesh(place + [0, foot, 0], TRI, process=False)
    spots = trimesh.sample.sample_surface(skin, 250000, seed=1)[0]
    at = np.stack(np.meshgrid(gx[box[0]], gy[box[1]], gz[box[2]], indexing="ij"), -1)
    near = cKDTree(spots).query(at, distance_upper_bound=6.0, workers=-1)[0]
    near = np.minimum(near, 6.0)
    inside = ndimage.binary_fill_holes(near < CELL * 0.9) & ~(near < CELL * 0.45)
    him[box] = np.where(inside, -near, near)
    # It has hold of his jumper and the back of his head, and leaves his face, his ears and the front of his hair alone.
    clear = sstep(-0.66, -0.52, (y - foot) / BIG) * sstep(-3.0, 0.5, z)
    chest = sstep(-1.0, 1.5, z) * (1 - sstep(4, 7, np.abs(x)))
    grip = (1.5 + 1.1 * noise(shape, (7, 7, 7), 8)) * (1 - 0.6 * np.maximum(clear, chest))
    land = smin(land, him + 0.4 + 0.5 * clear, np.maximum(grip, 0.6))
    return dict(land=land, beds=ledges + lumps, him=him, gx=gx, gy=gy, gz=gz, base=base, road=road, foot=foot, top=top, front=front)


def sample(s, field, p):
    return ndimage.map_coordinates(s[field], [(p[:, 0] - X[0]) / CELL, (p[:, 1] - s["gy"][0]) / CELL, (p[:, 2] - Z[0]) / CELL], order=1, mode="nearest")


def over(s, grid, p):
    return ndimage.map_coordinates(grid, [(p[:, 0] - X[0]) / CELL, (p[:, 2] - Z[0]) / CELL], order=1, mode="nearest")


STONES = np.array([[0x8d, 0x82, 0x72], [0xa2, 0x96, 0x82], [0x7b, 0x71, 0x64], [0xb0, 0xa4, 0x8e], [0x95, 0x8a, 0x79]])   # TownRock.COLOURS


def SOIL(s, p):
    """1 where the ground before him is bare earth, as in the user's picture of him: thickest against the jumper, gone in 14 metres."""
    return (1 - sstep(3.0, 14.0, sample(s, "him", p) * 1.0 + np.maximum(np.abs(p[:, 0]) - 14, 0))) * sstep(-3, 2, p[:, 2])


def crag(s, faces):
    v, t, n, _ = measure.marching_cubes(s["land"].astype(np.float32), 0.0, spacing=(CELL,) * 3)
    v += [X[0], s["gy"][0], Z[0]]
    t = t[:, ::-1]
    mid = v[t].mean(1)
    # what nobody can see: inside him, and under the road
    t = t[(sample(s, "him", mid) > -1.2) & (over(s, s["road"], mid) > ROAD)]
    used, t = np.unique(t, return_inverse=True)
    v, t = v[used].astype(np.float32), t.reshape(-1).astype(np.uint32)
    nor = ready.corner_normals(v, t).astype(np.float32)
    t = ready.simplify(np.ascontiguousarray(v), nor, np.zeros((len(v), 2), np.float32), t, faces)
    used, t = np.unique(t, return_inverse=True)
    v, t, soft = v[used], t.reshape(-1, 3), nor[used]
    soft = soft * np.where(soft[:, 1:2].mean() < 0, -1.0, 1.0)
    n = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    if (n[:, 1] * 1).mean() < 0:
        t, n = t[:, ::-1], -n
    # stone keeps its facets, turf is soft
    steep = n[:, 1] < 0.70
    bed = (v[t].mean(1)[:, 1] + 1.2 * np.sin(v[t].mean(1)[:, 0] * 0.13)) / 3.1     # a colour to each bed of stone, not to each facet
    c = STONES[(np.floor(bed).astype(int) * 3) % 5] * rng.uniform(0.95, 1.05, (len(t), 1))
    p = v[t].reshape(-1, 3)
    out_n = np.where(np.repeat(steep, 3)[:, None], np.repeat(n, 3, 0), soft[t].reshape(-1, 3))
    sunk = np.minimum(np.minimum(p[:, 0] - X[0], X[1] - CELL - p[:, 0]), np.minimum(p[:, 2] - Z[0], Z[1] - CELL - p[:, 2]))
    colour = np.concatenate([np.repeat(np.clip(c, 0, 255), 3, 0), np.where(np.repeat(steep, 3), 255, 0)[:, None]], 1).astype(np.uint8)
    uv = np.stack([sunk, np.repeat(SOIL(s, v[t].mean(1)), 3)], 1)   # metres in from the edge of it all, for fading into the plain wild; and how bare the soil is
    p = p + np.stack([0 * sunk, LIFT[0] + (LIFT[1] - LIFT[0]) * sstep(0, 5, np.minimum(sunk - 6, over(s, s['road'], p) - ROAD)), 0 * sunk], 1)
    return p, out_n, colour, uv


def drop(both, x, z, top):
    """The highest thing under `top` at a spot, land or him, or nan."""
    hit, _, f = both.ray.intersects_location([[x, top, z]], [[0, -1.0, 0]])
    return hit[np.argmax(hit[:, 1]), 1] if len(hit) else np.nan


def tube(path, thick, out):
    """A root along `path`, six-sided, as loose corners: place, which way it faces, colour, and 2 in UV.y to say it is wood."""
    path, thick = np.array(path), np.array(thick)
    along = np.gradient(path, axis=0)
    along /= np.maximum(np.linalg.norm(along, axis=1, keepdims=True), 1e-6)
    side = np.cross(along, [0, 1.0, 0])
    side /= np.maximum(np.linalg.norm(side, axis=1, keepdims=True), 1e-6)
    over_ = np.cross(side, along)
    a = np.arange(6) / 6 * 2 * np.pi
    way = side[:, None] * np.cos(a)[None, :, None] + over_[:, None] * np.sin(a)[None, :, None]
    ring = path[:, None] + way * thick[:, None, None]
    shade = np.array([0x6e, 0x50, 0x38]) * rng.uniform(0.88, 1.1)
    for i in range(len(path) - 1):
        for k in range(6):
            n = (k + 1) % 6
            for q, w in ((i, k), (i + 1, n), (i + 1, k), (i, k), (i, n), (i + 1, n)):
                out.append((ring[q, w], way[q, w], shade))


def roots(both, starts):
    """Roots that wander down over the soil, and over him where he is in the way, forking as they thin."""
    out = []
    todo = [(np.array(q[:3], float), q[3], q[4], q[5]) for q in starts]
    while todo:
        at, head_, r, length = todo.pop()
        path, thick, n = [], [], int(length / 0.45)
        wander = 0.0
        for i in range(n):
            y = drop(both, at[0], at[2], at[1] + 1.0)
            if np.isnan(y) or abs(y - at[1]) > 0.7:
                break
            at = np.array([at[0], y, at[2]])
            now = r * (1 - i / n) ** 0.8 + 0.03
            path.append(at + [0, now * (0.35 if i % 7 else -0.1), 0])
            thick.append(now)
            wander = wander * 0.7 + rng.normal(0, 0.22)
            head_ += wander
            if r > 0.1 and i > 3 and rng.random() < 0.13:
                todo.append((at.copy(), head_ + rng.choice([-1, 1]) * rng.uniform(0.5, 0.9), now * 0.7, length * (1 - i / n) * 0.75))
            at = at + np.array([np.sin(head_), 0, np.cos(head_)]) * 0.45
        if len(path) > 3:
            tube(path, thick, out)
    return out


def write(path, pos, nor, tri, colour, uv):
    from trimesh.visual import TextureVisuals
    from trimesh.visual.material import PBRMaterial
    m = trimesh.Trimesh(pos, tri, vertex_normals=nor, process=False)
    m.visual = TextureVisuals(uv=np.stack([uv[:, 0], 1 - uv[:, 1]], 1), material=PBRMaterial(name="plain"))
    m.visual.vertex_attributes["color"] = colour
    data = m.export(file_type="glb", include_normals=True)
    open(path, "wb").write(data)
    print(path, len(tri), "triangles", len(data) // 1024, "KB")


def main(raw):
    global TRI
    pos, nor, uv, TRI, pic = head(raw)
    os.makedirs(OUT, exist_ok=True)
    round_eyes(pos)
    cut_eyes(pos, uv, TRI, pic).save(os.path.join(OUT, "giant_base.png"))
    place = pos * BIG
    s = solid(place)
    p = place + [0, s["foot"], 0]
    # how far the land has crept over him at each corner, and how far it faces up: dust, moss and grass go by these
    deep = sample(s, "land", p)
    colour = np.stack([(1 - sstep(0.0, 1.3, deep)) * 255, np.clip(nor[:, 1], 0, 1) * 255, sstep(0.45, 0.7, pos[:, 1]) * 255, np.full(len(p), 255)], 1).astype(np.uint8)
    write(os.path.join(OUT, "giant.glb"), place, nor, TRI, colour, uv)
    cp, cn, cc, cuv = crag(s, 42000)
    him = trimesh.Trimesh(p, TRI, process=False)
    land = trimesh.Trimesh(cp, np.arange(len(cp)).reshape(-1, 3), process=False)
    both = trimesh.util.concatenate([trimesh.Trimesh(land.vertices, land.faces, process=False), trimesh.Trimesh(him.vertices, him.faces, process=False)])
    tree = [TREE[0], drop(both, *TREE, s["front"] + 16), TREE[1]]
    starts = [(tree[0] + np.sin(a) * 0.8, tree[1] + 0.3, tree[2] + np.cos(a) * 0.8, a, rng.uniform(0.28, 0.45), rng.uniform(6, 10)) for a in np.linspace(-1.9, 1.7, 7)]
    for x in (-11, -8, -5, 5, 8):
        y = drop(both, x, 5.5, s["front"] + 12)
        starts.append((x, y, 5.5, rng.uniform(-0.9, 0.9), rng.uniform(0.2, 0.34), rng.uniform(6, 11)))
    wood = roots(both, starts)
    wp, wn, wc = (np.array([q[i] for q in wood], np.float32) for i in range(3))
    print(len(wood) // 3, "triangles of root")
    cp, cn = np.concatenate([cp, wp]), np.concatenate([cn, wn])
    cc = np.concatenate([cc, np.concatenate([wc, np.full((len(wc), 1), 255)], 1).clip(0, 255).astype(np.uint8)])
    cuv = np.concatenate([cuv, np.tile([50.0, 2.0], (len(wc), 1))])
    write(os.path.join(OUT, "crag.glb"), cp, cn, np.arange(len(cp)).reshape(-1, 3), cc, cuv)

    # Tufts: [x, y, z, size] in centimetres and hundredths. On the land, on him, and thickest along the line where they meet.
    spots, f = trimesh.sample.sample_surface(land, 60000, seed=3)
    up, near, edge = land.face_normals[f][:, 1], sample(s, "him", spots), np.abs(spots[:, [0, 2]]).max(1)
    chance = rng.random(len(spots))
    lush = np.where(up > 0.75, 0.10, np.where(up > 0.45, 0.12, 0.0)) + np.where((near < 1.6) & (up > 0.15), 0.75, 0.0)
    lush *= 1 - 0.95 * ((np.abs(spots[:, 0]) < 7) & (spots[:, 2] > 0) & (near < 3))      # nothing in front of the wool
    lush *= ((near > 0.05) & (edge < 58)) * (1 - 0.72 * SOIL(s, spots))
    tufts = [[*q, rng.uniform(1.0, 2.2) * (1.25 if n < 1.6 else 1.0)] for q, n in zip(spots[chance < lush], near[chance < lush])]
    good = np.flatnonzero((up > 0.8) & (SOIL(s, spots) > 0.25) & (near > 0.5))
    small = {n: [[*spots[i], rng.uniform(*b)] for i in rng.choice(good, k, replace=False)] for n, k, b in (("toadstools", 26, (1.0, 2.2)), ("ferns", 34, (0.5, 1.1)))}
    spots, f = trimesh.sample.sample_surface(him, 9000, seed=4)
    up, out, chance = him.face_normals[f][:, 1], sample(s, "land", spots), rng.random(9000)
    hair = (spots[:, 1] - s["foot"]) / BIG > 0.6
    on = (out > 0.1) & (up > 0.5) & (chance < np.where(hair, 0.14, np.where(out < 0.7, 0.45, 0.01))) & (hair | ((spots[:, 1] - s["foot"]) / BIG < -0.56))
    hers = [[*q, rng.uniform(1.0, 2.0)] for q in spots[on]]
    # The nest: in his beard, where a swallow would put one.
    tries = [(x, y) for x in np.arange(-0.34, -0.14, 0.02) for y in np.arange(-0.46, -0.16, 0.02)]
    where, ray, which = him.ray.intersects_location([[x * BIG, s["foot"] + y * BIG, 30.0] for x, y in tries], [[0, 0, -1.0]] * len(tries))
    flat = him.face_normals[which] @ [-0.25, 0.75, 0.6] - 9 * (where[:, 2] < 2.5)
    best = np.argmax(flat)
    data = {"about": "Made by tools/giant/build.py. Metres from his middle, in his own frame; heights are the world's.", "at": AT.tolist(), "turn": float(TURN), "foot": round(float(s["foot"]), 3),
            "front": round(s["front"], 2), "top": round(float(s["top"]), 2), "big": BIG,
            "nest": where[best].round(3).tolist(), "nest_out": him.face_normals[which[best]].round(3).tolist(),
            "tree": [round(float(k), 2) for k in tree], **{n: [[round(float(k), 2) for k in q] for q in l] for n, l in small.items()},
            "tufts": [[round(float(k), 2) for k in q] for q in tufts], "on_him": [[round(float(k), 2) for k in q] for q in hers]}
    json.dump(data, open(os.path.join(OUT, "crag.json"), "w"), separators=(",", ":"))
    print(len(tufts), "tufts on the land,", len(hers), "on him; foot %.1f, top %.1f" % (s["foot"], s["top"]))


if __name__ == "__main__":
    main(sys.argv[1])
