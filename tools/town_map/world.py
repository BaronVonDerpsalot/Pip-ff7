#!/usr/bin/env python3
"""Bakes the land between Tidesend's districts, and draws the whole of it as a map (docs/recipes/one-map.md).

  python3 tools/town_map/world.py [--map=<out.png>] [--dump=<folder>]

Reads data/town_maps/world.json (where each district stands, the roads between them, the coast) and every district's own ground, which it asks the
game for (world_dump.gd; needs `godot` on the path, or GODOT). Writes data/town_maps/world_ground.json: one height every CELL metres over the whole of
Tidesend, and the roads as the game lays them. Run it again whenever world.json or a district's map changes. Needs numpy and scipy; --map needs Pillow.
"""
import base64, json, math, os, subprocess, sys, tempfile, zlib
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, gaussian_filter1d

MAPS = 'data/town_maps/'
CELL = 2
MARGIN = 28       # TownGround.MARGIN: a district draws its own ground this far past its edge
LAND = 1.4        # TownGround.LAND
OVER = 9.0        # how high a road that crosses another goes over it
SPAN = 26.0       # half the length of the bridge there
STEEP = 0.30      # the steepest a road between districts gets
MOST = 0.36       # and no steeper than this anywhere
OWN = 6.0         # a district's edge carries on like this for so many metres, and is all the wild's own after BLEND
BLEND = 90.0
args = dict(a[2:].split('=', 1) for a in sys.argv[1:] if a.startswith('--') and '=' in a)

W = json.load(open(MAPS + 'world.json'))
x0, y0, x1, y1 = W['box']
nx, ny = (x1 - x0) // CELL + 1, (y1 - y0) // CELL + 1
X, Y = np.meshgrid(x0 + np.arange(nx) * CELL, y0 + np.arange(ny) * CELL)
maps = {n: json.load(open(f'{MAPS}{n}.json')) for n in W['at']}


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- The roads ---------------------------------------------------------------------------------------------------------------------

def way_out(n, e):
    """Where an exit is in the world, and which way is out."""
    p = next(p for p in maps[n]['pins'] if p['id'] == e)
    (w, h), (ax, ay) = maps[n]['size'], W['at'][n]
    side = {(-1, 0): p['x'], (1, 0): w - p['x'], (0, -1): p['y'], (0, 1): h - p['y']}
    return np.array([ax + p['x'], ay + p['y']], float), np.array(min(side, key=side.get), float)


def curve(r):
    """The road's middle, a point every 2 m or so, from seam to seam: each district's own roads run straight out to theirs."""
    a, oa = way_out(*r['a'])
    b, ob = way_out(*r['b'])
    P = [a + oa * MARGIN, a + oa * (MARGIN + 6)] + [np.array(q, float) for q in r['through']] + [b + ob * (MARGIN + 6), b + ob * MARGIN]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]
    out = []
    for i in range(1, len(P) - 2):   # Catmull-Rom, centripetal, so that uneven spacing makes no loops
        t = [0.0]
        for k in range(3):
            t.append(t[-1] + max(np.linalg.norm(P[i + k] - P[i + k - 1]), 1e-3) ** 0.5)
        for u in np.linspace(t[1], t[2], max(2, int(np.linalg.norm(P[i + 1] - P[i]) / 2)), endpoint=False):
            A = [(t[k + 1] - u) / (t[k + 1] - t[k]) * P[i - 1 + k] + (u - t[k]) / (t[k + 1] - t[k]) * P[i + k] for k in range(3)]
            B = [(t[k + 2] - u) / (t[k + 2] - t[k]) * A[k] + (u - t[k]) / (t[k + 2] - t[k]) * A[k + 1] for k in range(2)]
            out.append((t[2] - u) / (t[2] - t[1]) * B[0] + (u - t[1]) / (t[2] - t[1]) * B[1])
    return np.array(out + [P[-2]])


def along(l):
    return np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(l, axis=0), axis=1))])


def crossing(a, b):
    """How far along `a` and `b` they cross, or None."""
    at, bt = along(a), along(b)
    for i in range(len(a) - 1):
        p, r = a[i], a[i + 1] - a[i]
        q, s = b[:-1], b[1:] - b[:-1]
        d = r[0] * s[:, 1] - r[1] * s[:, 0]
        d[d == 0] = 1e-9
        w = q - p
        t, u = (w[:, 0] * s[:, 1] - w[:, 1] * s[:, 0]) / d, (w[:, 0] * r[1] - w[:, 1] * r[0]) / d
        for k in np.where((t >= 0) & (t < 1) & (u >= 0) & (u < 1))[0]:
            return at[i] + t[k] * (at[i + 1] - at[i]), bt[k] + u[k] * (bt[k + 1] - bt[k])
    return None


def seam(e):
    at, out = way_out(*e)
    return at + out * MARGIN


roads = [(r, curve(r)) for r in W['roads'] if math.dist(seam(r['a']), seam(r['b'])) > 1]   # two maps that touch have no road between them


# --- The land ----------------------------------------------------------------------------------------------------------------------

rng = np.random.default_rng(7)


def noise(cell):
    g = rng.random((int((y1 - y0) / cell) + 3, int((x1 - x0) / cell) + 3))
    fx, fy = (X - x0) / cell, (Y - y0) / cell
    i, j = fx.astype(int), fy.astype(int)
    u, v = ss(0, 1, fx - i), ss(0, 1, fy - j)
    return (g[j, i] * (1 - u) + g[j, i + 1] * u) * (1 - v) + (g[j + 1, i] * (1 - u) + g[j + 1, i + 1] * u) * v


def inside(line):
    """Metres inside a shape; negative outside."""
    im = Image.new('L', (nx, ny))
    ImageDraw.Draw(im).polygon([((a - x0) / CELL, (b - y0) / CELL) for a, b in line], fill=1)
    q = np.array(im) > 0
    return (distance_transform_edt(q) - distance_transform_edt(~q)) * CELL


def spread(l, wide):
    """Metres from a line, and how far along it the nearest point is; only right within `wide`."""
    d, at, t0 = np.full(X.shape, 1e9), np.zeros(X.shape), along(l)
    for k, (a, b) in enumerate(zip(l[:-1], l[1:])):
        i0, i1 = int((min(a[0], b[0]) - wide - x0) / CELL), int((max(a[0], b[0]) + wide - x0) / CELL) + 2
        j0, j1 = int((min(a[1], b[1]) - wide - y0) / CELL), int((max(a[1], b[1]) + wide - y0) / CELL) + 2
        sl = (slice(max(j0, 0), max(j1, 0)), slice(max(i0, 0), max(i1, 0)))
        v = b - a
        t = np.clip(((X[sl] - a[0]) * v[0] + (Y[sl] - a[1]) * v[1]) / max(v @ v, 1e-6), 0, 1)
        e = np.hypot(X[sl] - a[0] - t * v[0], Y[sl] - a[1] - t * v[1])
        near = e < d[sl]
        d[sl] = np.where(near, e, d[sl])
        at[sl] = np.where(near, t0[k] + t * (t0[k + 1] - t0[k]), at[sl])
    return d, at


n1 = noise(150) * .6 + noise(70) * .28 + noise(30) * .12
wob = (n1 - .5) * 34
land, flat = inside(W['land']) + wob, inside(W['flats']) + wob
h = np.where(land > 0, np.minimum(2 + ss(.28, .8, n1) * 30 * ss(10, 150, land), 1.0 + land * .12), np.maximum(1.0 + land * .09, -6))
h = np.where((flat > 0) & (land <= 0), np.maximum(h, -1.0 + ss(0, 40, flat) * .75 + (n1 - .5) * 1.6), h)   # bare at low tide
for q in W['lakes']:
    d = inside(q['line']) + wob * .5
    h = np.where(d > -30, h * (1 - ss(-30, 0, d)) + (1.0 - np.clip(d, 0, 16) * .2) * ss(-30, 0, d), h)
for a, b, r in W.get('hummocks', []):   # dry tops out on the flats, to wait for the tide on
    h = np.maximum(h, 2.2 - np.hypot(X - a, Y - b) / r * 2.0)
for q in W['creeks']:
    d = spread(np.array(q['line'], float), 40)[0] + wob * .15
    h = np.where(d < q['w'] / 2 + 5, np.minimum(h, -1.9 + ss(q['w'] / 2 - 5, q['w'] / 2 + 5, d) * 2.5), h)

# every district's ground carries on past its edge and only slowly becomes the wild's: each counts for more the nearer it is
dump = args.get('dump') or tempfile.mkdtemp()
subprocess.run([os.environ.get('GODOT', 'godot'), '--headless', '--path', '.', '-s', 'res://tools/town_map/world_dump.gd', '--', dump], check=True, stdout=subprocess.DEVNULL)
total, weight, wild, within = np.zeros(X.shape), np.zeros(X.shape), np.ones(X.shape), np.zeros(X.shape, bool)
close = within.copy()
for n, m in maps.items():
    (ax, ay), (w, hh) = W['at'][n], m['size']
    own = np.fromfile(f'{dump}/{n}.f32', '<f4').reshape(hh + 2 * MARGIN + 1, w + 2 * MARGIN + 1)
    e = 12   # the last metres of what it draws can be odd, so carry on from nearer in
    i, j = np.clip(X - ax, -e, w + e) + MARGIN, np.clip(Y - ay, -e, hh + e) + MARGIN
    g = own[j, i]
    out = np.hypot(np.maximum(np.maximum(ax - X, X - ax - w), 0), np.maximum(np.maximum(ay - Y, Y - ay - hh), 0))
    soft = np.where(out > 0, gaussian_filter(g, 6), g)   # a cliff at the edge becomes a slope
    g = g + (soft - g) * ss(0, 20, out)
    g = np.where((out > 10) & (h < -1.3) & (g < .3), np.minimum(g, -1.4), g)   # no mud out at sea
    k = 1 - ss(OWN, BLEND, out)
    k = k * np.where((h < -1.2) & (g > -1.2) & (g < .6), 1 - ss(OWN, 40, out), 1)   # a mud bank ends sooner at the open sea
    c = k * 100 / (out + .05) ** 2
    total, weight, wild = total + g * c, weight + c, wild * (1 - k)
    within |= out <= 0
    close |= out <= 40
h = np.where(weight > 0, (h * wild + total * (1 - wild) / np.maximum(weight, 1e-9)), h)
raw = h.copy()


def read(p, grid=None):
    g = h if grid is None else grid
    fx, fy = np.clip((p[:, 0] - x0) / CELL, 0, nx - 1.001), np.clip((p[:, 1] - y0) / CELL, 0, ny - 1.001)
    i, j = fx.astype(int), fy.astype(int)
    u, v = fx - i, fy - j
    return (g[j, i] * (1 - u) + g[j, i + 1] * u) * (1 - v) + (g[j + 1, i] * (1 - u) + g[j + 1, i + 1] * u) * v


def exit_height(n, e):
    """How high the district has its road where it leaves."""
    p = next(p for p in maps[n]['pins'] if p['id'] == e)
    own = np.fromfile(f'{dump}/{n}.f32', '<f4').reshape(maps[n]['size'][1] + 2 * MARGIN + 1, -1)
    best = 1e9, 0
    for w in maps[n]['ways']:
        for q, z in zip(w['line'], w.get('z') or [None] * len(w['line'])):
            d = math.dist(q, (p['x'], p['y']))
            if d < best[0] and w['kind'] not in ('creek', 'stream'):
                best = d, LAND + z if z is not None else None
    return best[1] if best[1] is not None else max(float(own[int(p['y']) + MARGIN, int(p['x']) + MARGIN]), LAND if not low_exit(n, e) else -.5)


def low_exit(n, e):
    return any(r.get('low') and [n, e] in (r['a'], r['b']) for r in W['roads'])


def level(l, z, ends, floor):
    """A road's own height all along: the ground's, smoothed, up to each end, and nowhere too steep."""
    t = along(l)
    s = np.arange(0, t[-1] + 1, 1.0)
    y = gaussian_filter1d(np.interp(s, t, z), 22, mode='nearest')
    y = np.maximum(y, floor) if floor > 0 else np.full(len(y), floor)   # a low one is dug right through
    for end, far in ((ends[0], s), (ends[1], s[-1] - s)):
        reach = max(30.0, abs(end - (y[0] if far is s else y[-1])) / STEEP * 2)
        y = end + (y - end) * ss(0, reach, far)
    return s, y


profiles = {}
for r, l in roads:
    ends = [exit_height(*r['a']), exit_height(*r['b'])]
    profiles[r['name']] = level(l, read(l), ends, -.55 if r.get('low') else LAND + .1)
bridges = []
for r, l in roads:
    if 'over' in r:
        s, y = profiles[r['name']]
        under = next(o for o in roads if o[0]['name'] == r['over'])
        ta, tb = crossing(l, under[1])
        top = np.interp(tb, *profiles[r['over']]) + OVER
        far = np.abs(s - ta)
        y = np.maximum(y, top - np.maximum(far - SPAN - 4, 0) * STEEP * .7)
        cut = far > SPAN - 4   # soften the corners, but keep the ends of the bridge as they are
        y = np.where(cut & (far > SPAN + 8), gaussian_filter1d(y, 6, mode='nearest'), y)
        profiles[r['name']] = s, y
        bridges.append((r, l, ta))
for r, l in roads:   # nowhere steeper than MOST: halfway between the least and the most it could be, but the ends and a bridge stay put
    s, y = profiles[r['name']]
    far = np.abs(s[:, None] - s[None, :]) * MOST
    y2 = ((y[None, :] + far).min(1) + (y[None, :] - far).max(1)) / 2
    for r2, _, ta in bridges:
        if r2 is r:
            y2 = np.maximum(y2, np.interp(ta, s, y) - np.maximum(np.abs(s - ta) - SPAN - 4, 0) * MOST)
    profiles[r['name']] = s, np.clip(y2, np.maximum(y[0] - s * MOST, y[-1] - (s[-1] - s) * MOST), np.minimum(y[0] + s * MOST, y[-1] + (s[-1] - s) * MOST))
floor_ = {}
for r, l in sorted(roads, key=lambda e: bool(e[0].get('low'))):   # the low ones last: they are dug through whatever is there
    s, y = profiles[r['name']]
    d, at = spread(l, 48)
    want = np.interp(at, s, y)
    half = r.get('w', 6) / 2 + 1.5
    run = half + 6 + np.clip(np.abs(h - want) * 2.2, 0, 32)   # a deeper cutting has wider sides
    k = 1 - ss(half, run, d)
    for r2, l2, ta in bridges:
        if r2 is r:   # under the bridge the ground is the lower road's business
            k = k * ss(SPAN - 10, SPAN - 2, np.abs(at - ta))
    h = h * (1 - k) + want * k
soft = gaussian_filter(h, .8)
h = np.where(within, h, soft)
print('built', X.shape, 'cells of', CELL, 'm')


# --- Checks ------------------------------------------------------------------------------------------------------------------------

bad = 0


def ok(good, what):
    global bad
    print(('PASS ' if good else 'FAIL ') + what)
    bad += not good


names = list(maps)
for i, a in enumerate(names):
    for b in names[i + 1:]:
        (ax, ay), (aw, ah), (bx, by), (bw, bh) = W['at'][a], maps[a]['size'], W['at'][b], maps[b]['size']
        gap = max(bx - ax - aw, ax - bx - bw, by - ay - ah, ay - by - bh)
        if gap < 2 * MARGIN:
            ok(False, f'{a} and {b} are only {gap} m apart')
for n in names:
    ok(all(v % CELL == 0 for v in W['at'][n] + maps[n]['size']), f'{n} lies on the grid')
for i, (r, l) in enumerate(roads):
    s, y = profiles[r['name']]
    steep = np.abs(np.diff(read(l)) / np.maximum(np.diff(along(l)), .01))
    through = [n for n in names if ((l[:, 0] > W['at'][n][0] - MARGIN + 1) & (l[:, 0] < W['at'][n][0] + maps[n]['size'][0] + MARGIN - 1) & (l[:, 1] > W['at'][n][1] - MARGIN + 1) & (l[:, 1] < W['at'][n][1] + maps[n]['size'][1] + MARGIN - 1)).any()]
    met = [o[0]['name'] for o in roads[i + 1:] if crossing(l, o[1]) and r.get('over') != o[0]['name'] and o[0].get('over') != r['name'] and o[0]['name'] not in r.get('meets', []) and r['name'] not in o[0].get('meets', [])]
    ok(not through and not met and y.min() > (-.7 if r.get('low') else 1.2) and np.abs(np.diff(y)).max() < .45,
       f"{r['name']}: {along(l)[-1] + 2 * MARGIN:.0f} m, {(along(l)[-1] + 2 * MARGIN) / 6.9:.0f} s, {y.min():.1f} to {y.max():.1f} m high, steepest {np.abs(np.diff(y)).max():.2f}" + (f', runs through {through}' if through else '') + (f', cuts across {met}' if met else ''))
wet = (h > -1.1) & (h < .9) & ~close
dry = distance_transform_edt(h < 1.0) * CELL
far = np.unravel_index(np.argmax(np.where(wet, dry, 0)), dry.shape)
ok(dry[far] < 130, f'nowhere he can be at low tide is more than {dry[far]:.0f} m from dry land: {X[far]}, {Y[far]}')

# --- Writing it --------------------------------------------------------------------------------------------------------------------

cm = np.clip(np.round(h * 100), -32000, 32000).astype('<i2')
step = np.diff(cm, axis=1, prepend=0).astype('<i2')   # each from the one before it in its row: it packs smaller
packed = zlib.compress(step.tobytes(), 9)
lines = []
for r, l in roads:
    ta = next((t for r2, _, t in bridges if r2 is r), None)
    t = along(l)
    q = {'name': r['name'], 'w': r.get('w', 6), 'low': bool(r.get('low')), 'line': [[round(float(a), 2), round(float(b), 2)] for a, b in l]}
    if ta is not None:
        q['bridge'] = [int(np.searchsorted(t, ta - SPAN)), int(np.searchsorted(t, ta + SPAN))]
    lines.append(json.dumps(q))
with open(MAPS + 'world_ground.json', 'w') as f:
    f.write(f'{{\n "about": "Written by tools/town_map/world.py: don\'t edit",\n "box": {json.dumps(W["box"])}, "cell": {CELL}, "nx": {nx}, "ny": {ny},\n "roads": [\n  ' + ',\n  '.join(lines)
            + f'\n ],\n "cm": "{base64.b64encode(packed).decode()}"\n}}\n')
print('wrote', os.path.getsize(MAPS + 'world_ground.json') // 1024, 'KB')

if 'map' in args:
    import world_map
    world_map.draw(args['map'], W, maps, h, roads, bridges, along)
print('PASS all' if not bad else f'FAIL {bad}')
sys.exit(1 if bad else 0)
