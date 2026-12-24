#!/usr/bin/env python3
"""Gives Mr Teeterlow, the heron, bones: Meshy made him as one still piece, so the festival could only tip him over backwards.

  python3 tools/creatures/rig_heron.py <still.glb> <out.glb>

<still.glb> is the model as Meshy made it (git show a3c8c906:assets/creatures/teeterlow/teeterlow_live.glb). It faced 50 degrees
off to one side; this turns him to face +Z like everybody else. Bones: Body; Neck1, Neck2, Neck3, Head (all bend about x, back for
less than 0); LegL/ShinL/FootL and LegR/ShinR/FootR. Clips: idle, and walk (one stride, two steps). He is 1.9 tall in his own units.
"""
import json, math, struct, sys
import numpy as np

FACING = math.radians(50.5)
JOINTS = {  # name: (parent, x, y, z) in the turned model
    "Body": (None, 0.0, -0.10, -0.08),
    "Neck1": ("Body", 0.03, 0.44, 0.24), "Neck2": ("Neck1", 0.03, 0.55, 0.31),
    "Neck3": ("Neck2", 0.03, 0.69, 0.19), "Head": ("Neck3", 0.03, 0.82, 0.21),
    "LegL": ("Body", 0.02, -0.17, -0.08), "ShinL": ("LegL", 0.02, -0.41, -0.05), "FootL": ("ShinL", 0.12, -0.88, 0.0),
    "LegR": ("Body", -0.14, -0.17, -0.08), "ShinR": ("LegR", -0.165, -0.41, -0.05), "FootR": ("ShinR", -0.28, -0.88, 0.0),
}
NAMES = list(JOINTS)


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def read(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    return json.loads(raw[20:20 + n]), raw[28 + n:]


def array(doc, blob, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    kind = {5126: "f4", 5125: "u4", 5123: "u2"}[a["componentType"]]
    wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    return np.frombuffer(blob, kind, a["count"] * wide, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, wide)


def weights(p):
    """One row a point, one column a bone."""
    x, y, z = p.T
    w = np.zeros((len(p), len(NAMES)))
    col = {n: i for i, n in enumerate(NAMES)}
    # --- neck and head. The hump of his back stands behind the neck with a gap between them; the beak hangs in front of it.
    hump = np.interp(y, [0.51, 0.55, 0.60, 0.66, 0.70, 0.78, 0.80, 0.86], [0.23, 0.18, 0.16, 0.14, 0.12, 0.09, 0.05, 0.0])
    beak = np.interp(y, [0.44, 0.50, 0.605, 0.665, 0.72, 0.76], [0.44, 0.40, 0.375, 0.32, 0.262, 0.245])
    line = np.array([[0.36, 0.20], [0.44, 0.24], [0.55, 0.31], [0.63, 0.28], [0.69, 0.19], [0.82, 0.21], [0.95, 0.25]])
    along = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
    best, s = np.full(len(p), np.inf), np.zeros(len(p))
    for i in range(len(line) - 1):
        a, d = line[i], line[i + 1] - line[i]
        t = np.clip(((y - a[0]) * d[0] + (z - a[1]) * d[1]) / (d @ d), 0, 1)
        far = np.hypot(y - a[0] - t * d[0], z - a[1] - t * d[1])
        near = far < best
        best[near], s[near] = far[near], (along[i] + t * np.hypot(*d))[near]
    head = (y > 0.44) & (z > beak)
    neck = ((y > 0.51) & (z > hump)) | ((y <= 0.51) & (y > 0.33) & (z > 0.12) & (np.abs(x - 0.03) < 0.13)) | head
    s = np.where(head, along[-1], s)
    past = [smooth(along[1] - 0.09, along[1] + 0.07, s), smooth(along[2] - 0.06, along[2] + 0.06, s),
            smooth(along[4] - 0.08, along[4] + 0.06, s), smooth(along[5] - 0.07, along[5] + 0.05, s)]
    # low on the chest it dies away toward the wings, so nothing tears
    past[0] = past[0] * np.where(y < 0.51, smooth(0.10, 0.24, z) * (1 - smooth(0.08, 0.13, np.abs(x - 0.03))), 1.0)
    past = [np.where(neck, k, 0.0) for k in past]
    for i, name in enumerate(["Neck1", "Neck2", "Neck3", "Head"]):
        w[:, col[name]] = past[i] - np.minimum(past[i], past[i + 1] if i < 3 else 0.0)
    # --- legs: bare from under his feathers down
    leg = np.where(y > -0.5, (z > -0.135) & (z < 0.03), z > np.where(y > -0.6, -0.3, -1.0)) & (y < -0.12)
    for side, mine in (("L", x > -0.075), ("R", x <= -0.075)):
        on = np.where(leg & mine, smooth(-0.16, -0.26, y), 0.0)
        shin = smooth(-0.37, -0.45, y)
        foot = smooth(-0.84, -0.90, y)
        w[:, col["Leg" + side]] = on * (1 - shin)
        w[:, col["Shin" + side]] = on * shin * (1 - foot)
        w[:, col["Foot" + side]] = on * foot
    w[:, 0] = np.maximum(1 - w[:, 1:].sum(1), 0)
    return w / w.sum(1, keepdims=True)


def even(p, w, tris):
    """Smooths the weights over the mesh a little; seams (points in one place) stay together."""
    _, same = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    same = same.ravel()
    n = same.max() + 1
    e = same[np.r_[tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]]]
    e = np.unique(np.sort(e, axis=1), axis=0)
    at = np.zeros((n, w.shape[1]))
    at[same] = w
    count = np.bincount(e.ravel(), minlength=n)[:, None]
    for _ in range(6):
        total = np.zeros_like(at)
        np.add.at(total, e[:, 0], at[e[:, 1]])
        np.add.at(total, e[:, 1], at[e[:, 0]])
        at = 0.5 * at + 0.5 * total / np.maximum(count, 1)
    return at[same]


def turn_x(deg):
    a = math.radians(deg) / 2
    return [math.sin(a), 0.0, 0.0, math.cos(a)]


def walk(at, frames=24):
    """A stalk: each foot lifts high with the knee folded, reaches, and is put down. Angles in degrees about x (+ swings back)."""
    keys = {n: [] for n in ("LegL", "ShinL", "FootL", "LegR", "ShinR", "FootR", "Neck1", "Neck3", "Head")}
    lift = []
    for i in range(frames + 1):
        u = i / frames
        lows = []
        for side, off in (("L", 0.0), ("R", 0.5)):
            hip, knee, foot = (np.array(at[n + side])[1:] for n in ("Leg", "Shin", "Foot"))
            rest = math.degrees(math.atan2(-(foot - hip)[1], -(foot - hip)[0]))   # + with the foot behind him
            v = (u + off) % 1.0
            down = 0.6
            if v < down:
                want, fold = -17 + 34 * v / down, 0.0
            else:
                k = (v - down) / (1 - down)
                want = 17 - 34 * (k * k * (3 - 2 * k))
                fold = 62 * math.sin(math.pi * k) ** 1.3
            thigh = want - rest - fold * 0.55
            keys["Leg" + side].append(thigh)
            keys["Shin" + side].append(fold)
            keys["Foot" + side].append(-(thigh + fold) + 24 * math.sin(math.pi * min(max((v - 0.5) / 0.25, 0), 1)))

            def spin(q, deg):
                a = math.radians(deg)   # (y, z) about x
                return np.array([q[0] * math.cos(a) - q[1] * math.sin(a), q[0] * math.sin(a) + q[1] * math.cos(a)])
            end = hip + spin(knee - hip, thigh) + spin(foot - knee, thigh + fold)
            lows.append(end[0] - foot[0])
        lift.append(-min(lows))
        nod = math.sin(u * 2 * math.tau)
        keys["Neck1"].append(5 * nod)
        keys["Neck3"].append(-7 * nod)
        keys["Head"].append(2 * nod)
    return keys, lift


def idle(frames=24):
    out = {n: [] for n in ("Neck1", "Neck2", "Neck3", "Head")}
    for i in range(frames + 1):
        a = i / frames * math.tau
        out["Neck1"].append(1.6 * math.sin(a))
        out["Neck2"].append(-2.0 * math.sin(a - 0.5))
        out["Neck3"].append(1.5 * math.sin(a - 0.9))
        out["Head"].append(2.5 * math.sin(a - 1.2))
    return out


def main(src, dst):
    doc, blob = read(src)
    prim = doc["meshes"][0]["primitives"][0]
    attr = prim["attributes"]
    ahead = np.array([math.sin(FACING), 0, math.cos(FACING)])
    right = np.array([ahead[2], 0, -ahead[0]])
    turn = np.stack([right, [0, 1, 0], ahead], axis=1)
    pos = array(doc, blob, attr["POSITION"]) @ turn
    nor = array(doc, blob, attr["NORMAL"]) @ turn
    uv = array(doc, blob, attr["TEXCOORD_0"])
    tris = array(doc, blob, prim["indices"]).reshape(-1, 3).astype("u4")
    at = {n: j[1:] for n, j in JOINTS.items()}
    for side, mine in (("L", pos[:, 0] > -0.075), ("R", pos[:, 0] <= -0.075)):   # the joints where the legs really are
        for bone, lo, hi in (("Shin", -0.44, -0.38), ("Foot", -0.86, -0.80)):
            m = mine & (pos[:, 1] > lo) & (pos[:, 1] < hi) & (pos[:, 2] > -0.3) & ((pos[:, 1] < -0.5) | ((pos[:, 2] > -0.135) & (pos[:, 2] < 0.03)))
            c = pos[m].mean(0)
            at[bone + side] = (float(c[0]), (lo + hi) / 2 if bone == "Shin" else -0.88, float(c[2]))
    w = even(pos, weights(pos), tris)
    top = np.argsort(-w, axis=1)[:, :4]
    k = np.take_along_axis(w, top, 1)
    k /= k.sum(1, keepdims=True)

    out, views, accs = bytearray(), [], []

    def put(data, kind=None, comp=5126, bounds=False, target=None):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(data.tobytes() if kind else data)})
        if target:
            views[-1]["target"] = target
        out.extend(data.tobytes() if kind else data)
        if not kind:
            return len(views) - 1
        accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(data), "type": kind})
        if bounds:
            flat = data.reshape(len(data), -1)
            accs[-1].update(min=flat.min(0).tolist(), max=flat.max(0).tolist())
        return len(accs) - 1

    mesh = {"POSITION": put(pos.astype("f4"), "VEC3", bounds=True, target=34962), "NORMAL": put(nor.astype("f4"), "VEC3", target=34962),
            "TEXCOORD_0": put(uv.astype("f4"), "VEC2", target=34962), "JOINTS_0": put(top.astype("u1"), "VEC4", 5121, target=34962),
            "WEIGHTS_0": put(k.astype("f4"), "VEC4", target=34962)}
    faces = put(tris.reshape(-1), "SCALAR", 5125, target=34963)
    unbind = np.tile(np.eye(4, dtype="f4"), (len(NAMES), 1, 1))
    for i, n in enumerate(NAMES):
        unbind[i, 3, :3] = -np.array(at[n])   # column-major
    binds = put(unbind.reshape(-1, 16), "MAT4")
    pic = doc["images"][0]
    v = doc["bufferViews"][pic["bufferView"]]
    image = put(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])

    nodes = []
    for n in NAMES:
        parent = JOINTS[n][0]
        base = np.array(at[parent]) if parent else np.zeros(3)
        nodes.append({"name": n, "translation": (np.array(at[n]) - base).tolist()})
        kids = [NAMES.index(c) for c in NAMES if JOINTS[c][0] == n]
        if kids:
            nodes[-1]["children"] = kids
    nodes.append({"name": "heron", "mesh": 0, "skin": 0})
    nodes.append({"name": "Armature", "children": [0, len(nodes) - 1]})

    def clip(name, turns, seconds, rise=None):
        n = len(next(iter(turns.values())))
        time = put(np.linspace(0, seconds, n).astype("f4"), "SCALAR", bounds=True)
        an = {"name": name, "samplers": [], "channels": []}

        def track(bone, path, data, kind):
            an["samplers"].append({"input": time, "output": put(np.array(data, "f4"), kind), "interpolation": "LINEAR"})
            an["channels"].append({"sampler": len(an["samplers"]) - 1, "target": {"node": NAMES.index(bone), "path": path}})
        for bone, degs in turns.items():
            track(bone, "rotation", [turn_x(d) for d in degs], "VEC4")
        if rise:
            track("Body", "translation", [np.array(at["Body"]) + [0, r, 0] for r in rise], "VEC3")
        return an

    strides, rise = walk(at)
    made = {
        "asset": {"version": "2.0", "generator": "rig_heron.py"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes,
        "meshes": [{"name": "teeterlow", "primitives": [{"attributes": mesh, "indices": faces, "material": 0}]}],
        "skins": [{"joints": list(range(len(NAMES))), "inverseBindMatrices": binds, "skeleton": 0}],
        "animations": [clip("idle", idle(), 4.0), clip("walk", strides, 1.6, rise)],
        "materials": doc["materials"], "textures": doc["textures"], "samplers": doc.get("samplers", []),
        "images": [{"bufferView": image, "mimeType": pic["mimeType"], "name": pic.get("name", "teeterlow_base")}],
        "bufferViews": views, "accessors": accs, "buffers": [{"byteLength": len(out)}]}
    if not made["samplers"]:
        del made["samplers"]
    text = json.dumps(made, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    out.extend(b"\0" * (-len(out) % 4))
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))


if __name__ == "__main__":
    main(*sys.argv[1:3])
