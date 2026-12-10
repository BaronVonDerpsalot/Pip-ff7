"""Depth maps for tall (vertically scrolling) screens, for the FLUX depth hold.

Run by hand: python tools/screens/tall_depth.py OUT_DIR [screen ids]

Each screen is a rough block-out (ground, slopes, trunks, stilts) ray-traced
with an orthographic camera looking down at 45 degrees. Orthographic, so Pip is
the same size at the top of the painting as at the bottom: the camera scrolls
instead of the scene shrinking into the distance. Nearer is whiter (the game's
and flux_repaint.py's convention), empty sky is black.

Output: <id>_depth.png at 1920x2700 (the in-game size, the view's width by 2.5
views tall). FLUX paints it at 1088x1536 and the result is upscaled to 1920 wide
and cropped to 2700 tall (see docs/story/wide-and-branching.md).
"""
import sys
import numpy as np
from PIL import Image, ImageFilter

W, H = 1920, 2700           # in-game size, pixels
SCALE = 3                   # trace at half size, then upscale (depth is soft anyway)
M_PER_PX = 14.0 / W         # the view is about 14 m across
S = C = np.sqrt(0.5)        # 45 degrees


# --- signed distance primitives (p is (N,3)) ---
def plane_y(p, h=0.0):
    return p[:, 1] - h

def box(p, lo, hi):
    lo, hi = np.array(lo, float), np.array(hi, float)
    c, e = (lo + hi) / 2, (hi - lo) / 2
    q = np.abs(p - c) - e
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0)

def cyl_y(p, x, z, r, y0, y1):
    d_r = np.hypot(p[:, 0] - x, p[:, 2] - z) - r
    d_y = np.maximum(y0 - p[:, 1], p[:, 1] - y1)
    q = np.stack([d_r, d_y], 1)
    return np.linalg.norm(np.maximum(q, 0), axis=1) + np.minimum(q.max(axis=1), 0)

def sphere(p, c, r):
    return np.linalg.norm(p - np.array(c, float), axis=1) - r

def capsule(p, a, b, r):
    a, b = np.array(a, float), np.array(b, float)
    pa, ba = p - a, b - a
    h = np.clip((pa @ ba) / (ba @ ba), 0, 1)
    return np.linalg.norm(pa - h[:, None] * ba, axis=1) - r

def U(*ds):
    return np.minimum.reduce(ds)


# --- the screens ---
def stilt_hut(p, x, z, floor, w=3.2):
    h = w / 2
    parts = [box(p, (x - h, floor, z - h), (x + h, floor + 2.6, z + h)),           # walls
             box(p, (x - h - 0.4, floor + 2.6, z - h - 0.4), (x + h + 0.4, floor + 3.4, z + h + 0.4)),  # roof
             box(p, (x - h - 0.8, floor - 0.25, z - h - 1.2), (x + h + 0.8, floor, z + h + 0.4))]   # deck
    for dx in (-h, h):
        for dz in (-h, h):
            parts.append(cyl_y(p, x + dx, z + dz, 0.22, -1, floor))
    return U(*parts)

def squirrel_tree(p):
    d = [plane_y(p), cyl_y(p, 0, 8, 2.6, -1, 30),                         # ground, trunk
         cyl_y(p, 0, 8, 3.2, -1, 0.6)]                                     # root flare
    for y in (4.0, 8.5, 13.0):                                             # balconies
        d.append(cyl_y(p, 0, 8, 3.9, y - 0.3, y))
    for c, r in (((-4, 20, 10), 3.4), ((4, 21, 10), 3.4), ((0, 23, 11), 4.0),
                 ((-6.5, 17, 12), 2.4), ((6.5, 18, 12), 2.4)):             # low canopy
        d.append(sphere(p, c, r))
    for a in (-5.5, 5.5):                                                  # ring of stones
        d.append(sphere(p, (a, 0, 6), 0.6))
    return U(*d)

def treetop_post(p):
    d = [plane_y(p, -2)]
    for x, z, top in ((-5, 6, 14), (0.5, 12, 20), (5, 9, 17)):
        d.append(cyl_y(p, x, z, 1.4, -3, top))
        d.append(sphere(p, (x, top + 2.0, z + 1), 2.8))
    d += [capsule(p, (-5, 10, 6), (0.5, 13, 12), 0.45),                   # branches as walkways
          capsule(p, (0.5, 15, 12), (5, 13, 9), 0.45),
          capsule(p, (5, 8, 9), (-5, 5, 6), 0.45)]
    return U(*d)

def hill_path(p):
    z = p[:, 2]
    hgt = np.clip((z - 4.0) * 0.6, 0, 13.0)                                # flat marsh, then a 31 deg slope
    ground = (p[:, 1] - hgt) * 0.8
    ground = np.where(z > 36, np.maximum(ground, z - 36), ground)          # hilltop ends, sky beyond
    def on(x, zz, up=0.0):                                                 # a point on the slope
        return (x, float(np.clip((zz - 4) * 0.6, 0, 13)) + up, zz)
    d = [ground, box(p, (-2.5, on(0, 14)[1], 13.0), (0.5, on(0, 14)[1] + 1.0, 14.5)),  # Firefly's flat rock
         sphere(p, on(4, 9, 0.6), 1.2), sphere(p, on(-5, 13, 0.6), 1.5), sphere(p, on(5.5, 18, 0.6), 1.3),
         sphere(p, on(-6, 6, 0.6), 1.4), sphere(p, on(6, 12, 0.6), 1.4), sphere(p, on(-4, 21, 0.6), 1.3)]
    return U(*d)

def terraces(p):
    d = [plane_y(p)]
    step, deep = 1.7, 4.2
    for k in range(1, 8):
        z0 = 3 + deep * (k - 1)
        d.append(box(p, (-60, -10, z0), (60, step * k, 300)))
        d.append(box(p, (-0.8, -10, z0 - 1.4), (0.8, step * k - 0.85, z0)))  # stone steps up the middle
    return U(*d)

def stilt_walkways(p):
    huts = [(-4.5, 6, 4), (4.5, 9, 7), (-3.5, 14, 10), (3.5, 18, 13), (-1, 23, 16)]
    d = [plane_y(p)] + [stilt_hut(p, x, z, f) for x, z, f in huts]
    for (x0, z0, f0), (x1, z1, f1) in zip(huts, huts[1:]):
        d.append(capsule(p, (x0, f0 - 0.2, z0), (x1, f1 - 0.2, z1), 0.35))
    d.append(capsule(p, (-4.5, 3.8, 6), (-3.5, 9.8, 14), 0.35))           # a crossing walkway
    return U(*d)

def tide_bell(p):
    d = [plane_y(p), stilt_hut(p, -5, 7, 3), stilt_hut(p, 5.5, 9, 4),
         box(p, (-2, 2.2, 3.5), (2, 2.5, 7.5))]                            # platform at the tower's foot
    for dx in (-1.1, 1.1):
        for dz in (5.4, 7.6):
            d.append(cyl_y(p, dx, dz, 0.2, -1, 19))
    d += [box(p, (-1.6, 18.8, 5), (1.6, 19.1, 8)),                         # bell deck
          box(p, (-1.9, 21.5, 4.6), (1.9, 22.2, 8.4)),                      # little roof
          sphere(p, (0, 20.0, 6.5), 0.9)]                                   # the bell
    return U(*d)

def tallest_hut(p):
    d = [plane_y(p), stilt_hut(p, -5, 6, 3), stilt_hut(p, 5, 8, 5), stilt_hut(p, 0, 9, 17, 3.6)]
    return U(*d)

def organ_reveal(p):
    d = [plane_y(p), box(p, (-60, -10, 2.5), (60, 0.25, 4.0))]              # pond and its low stone edge
    for c, r in (((0, 3, 12), 6.0), ((-5, 2.5, 13), 4.5), ((5, 2.5, 13), 4.5), ((0, 4.5, 16), 5.0)):
        d.append(sphere(p, c, r))                                           # the curled body
    d.append(sphere(p, (-4.5, 4, 8.5), 2.6))                                # the sleeping head
    for x, z, top in ((-3, 13, 16), (-1.5, 14, 19), (0, 14.5, 21), (1.5, 14, 18.5), (3, 13, 15), (4.5, 12.5, 12)):
        d.append(cyl_y(p, x, z, 0.55, 0, top))                              # bone pipes
    return U(*d)

def hub3_gate(p):
    d = [plane_y(p), box(p, (-60, -1, 14), (60, 16, 17)),                  # grass and the long garden wall
         box(p, (-3, -1, 13.2), (3, 11, 14.2)),                             # the tall gate, slightly proud
         box(p, (-4, -1, 12.6), (-3, 13, 14.2)), box(p, (3, -1, 12.6), (4, 13, 14.2))]  # gateposts
    for x in (-9, -6.5, 6.5, 9):
        d.append(sphere(p, (x, 1.0, 12.5), 1.6))                            # bushes along the foot
    return U(*d)

SCREENS = {
    "h1_organ_low_dusk_01": organ_reveal,
    "r23_first_sight_dusk_01": hub3_gate,
    "h1_squirrel_tree_day_01": squirrel_tree,
    "m1_treetop_post_day_01": treetop_post,
    "m1_hill_path_dawn_01": hill_path,
    "r23_c_terraces_morning_01": terraces,
    "h2_rope_walkways_day_01": stilt_walkways,
    "h2_tide_bell_dusk_01": tide_bell,
    "h2_tallest_hut_night_01": tallest_hut,
}


def trace(scene):
    w, h = W // SCALE, H // SCALE
    xs = (np.arange(w) - w / 2 + 0.5) * M_PER_PX * SCALE
    vs = (h - 1 - np.arange(h) + 0.5) * M_PER_PX * SCALE          # metres up the image from the bottom
    X, V = np.meshgrid(xs, vs)
    o = np.stack([X.ravel(), 20 + C * V.ravel(), -20 + S * V.ravel()], 1)
    d = np.array([0, -S, C])
    t = np.zeros(len(o))
    alive = np.ones(len(o), bool)
    for _ in range(400):
        idx = np.nonzero(alive)[0]
        if len(idx) == 0:
            break
        dist = scene(o[idx] + t[idx, None] * d)
        t[idx] += np.maximum(dist * 0.9, 0.002)
        done = dist < 0.01
        alive[idx[done]] = False
        alive[idx[t[idx] > 150]] = False
    hit = t <= 150
    return t.reshape(h, w), hit.reshape(h, w)


def to_image(t, hit):
    near, far = t[hit].min(), t[hit].max()    # no clipping: tall things near the camera keep their shape
    v = np.where(hit, np.clip(255 - (t - near) / (far - near) * 215, 40, 255), 0)  # near white, far dark grey, sky black
    im = Image.fromarray(v.astype(np.uint8)).resize((W, H), Image.BICUBIC)
    return im.filter(ImageFilter.GaussianBlur(3)).convert("RGB")


if __name__ == "__main__":
    out = sys.argv[1]
    only = sys.argv[2:]                       # optional screen ids, to rebuild just those
    for sid, scene in SCREENS.items():
        if only and sid not in only:
            continue
        t, hit = trace(scene)
        to_image(t, hit).save(f"{out}/{sid}_depth.png")
        print(sid, "done")
