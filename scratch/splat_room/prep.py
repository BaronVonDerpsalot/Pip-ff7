"""Turns a room splat (.sog, SOG version 2, upright y or upside down) into what the test reads: room/<name>.bin and .json.

  python3 prep.py apartment.sog

It finds the floor from the splats themselves: a height for every 5 cm square, smoothed, which Pip's feet follow. Then what
stands on it: each square is open or as tall as the thing in it, and those squares are gathered into boxes.
`bumpy` is the same room with its floor roughened by up to 4 cm, as a headset scan's might be, and measured afresh.
"""
import io, json, sys, zipfile
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd
from scipy.spatial.transform import Rotation

CELL = 0.05
FLIP = True                         # this room's y points down
BOUNDS = (-11.6, 0.2, -0.6, 8.6)    # x0, x1, z0, z1 after flipping: the lounge and the courtyard
START = (-7.6, 4.1)                 # somewhere on open floor
ALSO = ((-3.6, 3.4),)               # and in any room its doorway sill cuts off
TALL = 2.4
WALLS = ((-11.55, 0.65, -5.4, 7.85), (-5.5, 0.45, -0.5, 7.85))   # inside faces of the two rooms, traced by eye from plan.png: x0, z0, x1, z1


def read_sog(path):
    z = zipfile.ZipFile(path)
    m = json.loads(z.read("meta.json"))
    n = m["count"]
    img = lambda f: np.asarray(Image.open(io.BytesIO(z.read(f))).convert("RGBA")).reshape(-1, 4)[:n]
    lo, hi = np.array(m["means"]["mins"], "f"), np.array(m["means"]["maxs"], "f")
    v = lo + (img("means_l.webp")[:, :3].astype("f") + 256 * img("means_u.webp")[:, :3].astype("f")) / 65535 * (hi - lo)
    pos = np.sign(v) * (np.exp(np.abs(v)) - 1)
    q = img("quats.webp")
    c = (q[:, :3] / 255.0 - 0.5) * 2 ** 0.5
    w = np.sqrt(np.maximum(0, 1 - (c ** 2).sum(1)))
    quat = np.zeros((n, 4), "f")  # w x y z
    for k in range(4):
        s = q[:, 3] == 252 + k
        quat[s, k] = w[s]
        for j, i in enumerate([i for i in range(4) if i != k]):
            quat[s, i] = c[s, j]
    scale = np.exp(np.array(m["scales"]["codebook"], "f")[img("scales.webp")[:, :3]])
    s0 = img("sh0.webp")
    col = 0.5 + 0.28209479 * np.array(m["sh0"]["codebook"], "f")[s0[:, :3]]
    return pos.astype("f"), quat, scale.astype("f"), np.clip(col, 0, 1), s0[:, 3] / 255.0


def axes(quat, scale):
    """Each splat's three axes as columns, one standard deviation long."""
    w, x, y, z = quat.T
    r = np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y),
                  2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x),
                  2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)], -1).reshape(-1, 3, 3)
    return r * scale[:, None, :]


def turns(m):
    """A splat's axes as a quaternion's x y z (w is never below nought) and three sizes."""
    size = np.maximum(np.linalg.norm(m, axis=1), 1e-4)
    r = m / size[:, None, :]
    r[:, :, 2] *= np.sign(np.linalg.det(r))[:, None]
    q = Rotation.from_matrix(r).as_quat()
    return q[:, :3] * np.where(q[:, 3:] < 0, -1, 1), size


def blur(a, w, s):
    """Smooths `a` where `w` has something to say, and fills in where it hasn't."""
    return nd.gaussian_filter(a * w, s) / np.maximum(nd.gaussian_filter(w, s), 1e-6)


def measure(pos, m, op):
    """Floor height, and height of what stands there, on the grid."""
    x0, x1, z0, z1 = BOUNDS
    nx, nz = round((x1 - x0) / CELL), round((z1 - z0) / CELL)
    solid = (op > 0.3) & (np.linalg.norm(m, axis=1).max(1) < 0.4)
    # every solid splat as a spray of points over its own ellipsoid
    p = np.concatenate([pos[solid] + m[solid] @ np.array(d, "f") for d in
                        [(0, 0, 0)] + [tuple(s * (i == k) for i in range(3)) for k in range(3) for s in (-1.2, -0.6, 0.6, 1.2)]])
    o = np.tile(op[solid], 13)
    ix, iz = ((p[:, 0] - x0) / CELL).astype(int), ((p[:, 2] - z0) / CELL).astype(int)
    k = (p[:, 0] >= x0) & (p[:, 2] >= z0) & (ix < nx) & (iz < nz)
    p, o, ix, iz = p[k], o[k], ix[k], iz[k]
    # each room's floor level: the fullest 2 cm within a hand of where a floor could be (a big sofa has more splats than a plain floor)
    gx, gz = np.meshgrid(x0 + (np.arange(nx) + 0.5) * CELL, z0 + (np.arange(nz) + 0.5) * CELL)
    level = np.zeros((nz, nx)); outside = np.ones((nz, nx), bool)
    for a, b, c, d in WALLS:
        room = (gx > a) & (gz > b) & (gx < c) & (gz < d)
        h, e = np.histogram(p[:, 1], bins=np.arange(-0.3, 0.12, 0.02), weights=o * room[iz, ix])
        level[room & outside] = e[h.argmax()] + 0.01
        outside &= ~room
    band = np.abs(p[:, 1] - level[iz, ix]) < 0.07
    flat = (iz * nx + ix)[band]
    order = np.lexsort((p[band][:, 1], flat))
    f, y = flat[order], p[band][order, 1]
    first = np.searchsorted(f, np.arange(nx * nz)); n = np.bincount(f, minlength=nx * nz)
    mid = np.where(n > 0, y[np.minimum(first + (n * 6) // 10, len(y) - 1)], level.ravel())
    floor = blur(mid.reshape(nz, nx), np.minimum(n, 12).reshape(nz, nx).astype(float), 1.6)
    # what stands on it, in 5 cm layers
    layers = int(TALL / 0.05)
    up = ((p[:, 1] - floor[iz, ix]) / 0.05).astype(int)
    k = (up >= 0) & (up < layers)
    full = np.bincount((up[k] * nz + iz[k]) * nx + ix[k], weights=o[k], minlength=layers * nz * nx).reshape(layers, nz, nx) > 2.0
    full = nd.binary_closing(full, np.ones((3, 1, 1)))
    low = full[2:16]                                            # something between 10 and 80 cm: Pip would walk into it
    blocked = nd.binary_closing(low.any(0), np.ones((3, 3)))
    names, count = nd.label(blocked, np.ones((3, 3)))
    size = nd.sum(blocked, names, range(1, count + 1))
    blocked &= ~np.isin(names, np.nonzero(size < 6)[0] + 1)     # a speck isn't furniture
    top = np.zeros((nz, nx))
    going = low.any(0)
    top[going] = (13 - low[::-1].argmax(0) + 2 + 1)[going] * 0.05
    for i in range(16, layers):                                 # carry on up while it stays solid
        going &= full[i]
        top[going] = (i + 1) * 0.05
    top = nd.median_filter(nd.grey_closing(top, (3, 3)), 3)
    top[blocked & (top < 0.1)] = 0.15
    top[~blocked] = 0
    # scans have holes in their walls, so the walls are the traced ones; then only what Pip can reach is floor
    blocked |= outside
    names, _ = nd.label(~blocked)
    here = [names[int((z - z0) / CELL), int((x - x0) / CELL)] for x, z in (START,) + ALSO]
    assert all(here), "a start is inside something"
    inside = np.isin(names, here)
    gap = ~inside & ~blocked                                    # a hollow in the furniture is as tall as what's round it
    top[gap] = nd.grey_dilation(top, (9, 9))[gap]
    top[outside] = TALL
    return floor, top, inside


def boxes(top):
    """Gathers squares of the same height (to 20 cm) into as few boxes as a simple sweep finds: x, z, width, depth, height."""
    q = np.ceil(top / 0.2 - 1e-6).astype(int); done = q == 0; out = []
    for z in range(q.shape[0]):
        for x in range(q.shape[1]):
            if done[z, x]:
                continue
            v = q[z, x]; x1 = x
            while x1 < q.shape[1] and q[z, x1] == v and not done[z, x1]:
                x1 += 1
            z1 = z + 1
            while z1 < q.shape[0] and (q[z1, x:x1] == v).all() and not done[z1, x:x1].any():
                z1 += 1
            done[z:z1, x:x1] = True
            out.append([x, z, x1 - x, z1 - z, round(v * 0.2, 2)])
    return out


def write(name, pos, m, col, op):
    floor, top, inside = measure(pos, m, op)
    n = len(pos); rows = -(-n // 1024); full = rows * 1024
    def block(a, kind):
        b = np.zeros((full, a.shape[1]), kind); b[:n] = a; return b.tobytes()
    a = np.concatenate([pos, np.ones((n, 1), "f")], 1)
    turn, size = turns(m)
    b = np.concatenate([turn, np.log2(size[:, :1])], 1)
    c = np.log2(size[:, 1:])
    reach = np.minimum(np.sqrt(2 * np.log(np.maximum(op / 0.008, 1))), 2.6) * size.max(1)      # how far out it can be seen
    d = np.concatenate([col, op[:, None]], 1) * 255 + 0.5
    out = Path(__file__).parent / "room"; out.mkdir(exist_ok=True)
    (out / f"{name}.bin").write_bytes(block(a, "<f4") + block(b, "<f2") + block(c, "<f2") + block(d, "u1")
                                      + np.concatenate([pos, reach[:, None]], 1).astype("<f4").tobytes() + floor.astype("<f4").tobytes() + top.astype("<f4").tobytes())
    b = boxes(top)
    (out / f"{name}.json").write_text(json.dumps({"count": n, "rows": rows, "cell": CELL, "origin": [BOUNDS[0], BOUNDS[2]],
        "size": [top.shape[1], top.shape[0]], "start": START, "boxes": b}))
    print(f"{name}: {n} splats, floor from {floor[inside].min():.3f} to {floor[inside].max():.3f} m, "
          f"{inside.sum() * CELL ** 2:.1f} square metres to walk on, {len(b)} boxes")
    return floor, top, inside


def main():
    pos, quat, scale, col, op = read_sog(sys.argv[1])
    m = axes(quat, scale)
    if FLIP:
        turn = np.diag([1, -1, -1]).astype("f"); pos = pos @ turn; m = turn @ m
    keep = (op > 0.05) & (np.abs(pos - np.array([-5.5, 2.5, 4.0])) < np.array([10, 6, 8])).all(1)
    pos, m, col, op, scale = pos[keep], m[keep], col[keep], op[keep], scale[keep]
    # the splats that matter most first, so drawing only some of them loses the least
    big = np.sort(scale, 1)
    order = np.argsort(-(op * big[:, 1] * big[:, 2]), kind="stable")
    pos, m, col, op = pos[order], m[order], col[order], op[order]
    floor, top, inside = write("smooth", pos, m, col, op)

    rng = np.random.default_rng(4)
    nz, nx = floor.shape
    wave = sum(a * (lambda g: g / g.std())(nd.gaussian_filter(rng.standard_normal((nz, nx)), s)) for a, s in ((0.018, 6), (0.007, 2.2)))
    wave = np.clip(wave, -0.045, 0.045)
    at = [np.clip((pos[:, 2] - BOUNDS[2]) / CELL - 0.5, 0, nz - 1), np.clip((pos[:, 0] - BOUNDS[0]) / CELL - 0.5, 0, nx - 1)]
    weight = np.clip(1 - (pos[:, 1] - nd.map_coordinates(floor, at, order=1)) / 0.12, 0, 1)
    rough = pos.copy()
    rough[:, 1] += (nd.map_coordinates(wave, at, order=1) + rng.normal(0, 0.006, len(pos))) * weight
    found, _, both = write("bumpy", rough, m, col, op)
    both &= inside
    miss = (found - floor - wave)[both]
    print(f"bumpy floor: put in {np.abs(wave[both]).mean() * 100:.1f} cm on average, up to {np.abs(wave[both]).max() * 100:.1f}; "
          f"measured back to within {np.abs(miss).mean() * 100:.1f} cm on average, 95% within {np.percentile(np.abs(miss), 95) * 100:.1f}")

    pic = np.where(inside[..., None], [90, 160, 90], np.clip(top[..., None] / TALL * 200 + 40, 0, 255)).astype("u1")
    Image.fromarray(pic).resize((nx * 4, nz * 4), 0).save(Path(__file__).parent / "room" / "plan.png")


if __name__ == "__main__":
    main()
