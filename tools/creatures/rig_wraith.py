#!/usr/bin/env python3
"""Gives the murk wraith bones: Meshy made it as one still piece, so the Swamp Wood's lamp carriers slid about with their arms stuck out.

  python3 tools/creatures/rig_wraith.py assets/creatures/murk_wraith/murk_wraith_live.glb assets/creatures/murk_wraith/murk_wraith_rig.glb

Only the shape and the bones go out: the picture stays in murk_wraith_live.glb, whose material LampCarrier puts on it. It has four arms:
A holds the charm (the jar hangs under it), B is under that, C and D are on its other side. Each is found by how far along the surface
a point is from the tips of its fingers. Bones, all unturned at rest: Body, Head, Tail1, Tail2, and UpperX, ForeX, HandX; Charm on HandA.
"""
import heapq, json, struct, sys
import numpy as np
from rig_heron import array, even, read, smooth

TIPS = {"B": (.36, -.18, .18), "C": (-.45, -.13, -.49), "D": (-.20, -.25, -.21)}
HAND, ELBOW, SHOULDER = .27, .575, .80      # how far along from the tips, for all three
JOINTS = {  # name: (parent, x, y, z). The arms' are where the middle of the arm is at those distances
    "Body": (None, 0.03, 0.10, -0.15), "Head": ("Body", 0.03, 0.70, -0.05),
    "Tail1": ("Body", 0.06, -0.15, -0.12), "Tail2": ("Tail1", 0.07, -0.55, -0.17),
    "UpperA": ("Body", 0.22, 0.52, -0.06), "ForeA": ("UpperA", 0.35, 0.29, 0.06), "HandA": ("ForeA", 0.35, 0.53, 0.33),
    "Charm": ("HandA", 0.375, 0.44, 0.405),
    "UpperB": ("Body", 0.21, 0.46, -0.14), "ForeB": ("UpperB", 0.26, 0.22, -0.12), "HandB": ("ForeB", 0.33, 0.03, 0.10),
    "UpperC": ("Body", -0.23, 0.54, -0.25), "ForeC": ("UpperC", -0.335, 0.42, -0.40), "HandC": ("ForeC", -0.43, 0.10, -0.43),
    "UpperD": ("Body", -0.17, 0.46, -0.25), "ForeD": ("UpperD", -0.26, 0.245, -0.33), "HandD": ("ForeD", -0.24, 0.0, -0.19),
}
NAMES = list(JOINTS)


def far_from(point, p, tris):
    """Metres along the surface from the point of `p` nearest `point` to every other."""
    near = [[] for _ in p]
    e = np.unique(np.sort(np.r_[tris[:, [0, 1]], tris[:, [1, 2]], tris[:, [2, 0]]], axis=1), axis=0)
    for (a, b), d in zip(e, np.linalg.norm(p[e[:, 0]] - p[e[:, 1]], axis=1)):
        near[a].append((b, d))
        near[b].append((a, d))
    start = int(np.argmin(np.linalg.norm(p - np.array(point), axis=1)))
    out = np.full(len(p), np.inf)
    out[start] = 0
    todo = [(0.0, start)]
    while todo:
        d, a = heapq.heappop(todo)
        if d > out[a]:
            continue
        for b, more in near[a]:
            if d + more < out[b]:
                out[b] = d + more
                heapq.heappush(todo, (d + more, b))
    return out


def weights(p, tris):
    col = {n: i for i, n in enumerate(NAMES)}
    w = np.zeros((len(p), len(NAMES)))
    x, y, z = p.T

    def arm(k, body, fore, hand):
        """How much of a point is past each joint -> its share for each bone."""
        w[:, col["Upper" + k]] = body * (1 - fore)
        w[:, col["Fore" + k]] = body * fore * (1 - hand)
        w[:, col["Hand" + k]] = body * hand
    for k, tip in TIPS.items():
        g = far_from(tip, p, tris)
        arm(k, 1 - smooth(SHOULDER - .05, SHOULDER + .08, g), 1 - smooth(ELBOW - .05, ELBOW + .05, g), 1 - smooth(HAND - .04, HAND + .04, g))
    g = far_from((.5, .49, .49), p, tris)   # the charm is in the way of counting from A's fingers, so its elbow goes by place
    in_a = 1 - smooth(.77, .87, g)
    fore = smooth(-.01, .11, z + .25 * (y - .29))
    hand = smooth(.26, .36, z)
    arm("A", in_a, fore, hand)
    charm = in_a * hand * (1 - smooth(.42, .46, y)) * smooth(.3, .34, z)
    w[:, col["Charm"]] = charm
    w[:, col["HandA"]] -= np.minimum(charm, w[:, col["HandA"]])
    total = w.sum(1, keepdims=True)
    w /= np.maximum(total, 1)
    left = 1 - w.sum(1)
    head = smooth(.66, .80, y) * smooth(-.14, -.04, z)
    tail1 = smooth(-.02, -.28, y)
    tail2 = smooth(-.42, -.68, y)
    w[:, col["Head"]] = left * head
    w[:, col["Tail1"]] = left * tail1 * (1 - tail2)
    w[:, col["Tail2"]] = left * tail2
    w[:, col["Body"]] = left * (1 - head) * (1 - tail1)
    return w


def main(src, dst):
    doc, blob = read(src)
    prim = doc["meshes"][0]["primitives"][0]
    attr = prim["attributes"]
    pos, nor, uv = (array(doc, blob, attr[k]) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
    tris = array(doc, blob, prim["indices"]).reshape(-1, 3).astype("u4")
    one, same = np.unique(np.round(pos, 5), axis=0, return_inverse=True)   # seams are one place on the surface
    same = same.ravel()
    w = even(pos, weights(one.astype(float), same[tris])[same], tris)
    top = np.argsort(-w, axis=1)[:, :4]
    k = np.take_along_axis(w, top, 1)
    k /= k.sum(1, keepdims=True)
    out, views, accs = bytearray(), [], []

    def put(data, kind, comp=5126, bounds=False, target=None):
        while len(out) % 4:
            out.append(0)
        views.append({"buffer": 0, "byteOffset": len(out), "byteLength": data.nbytes})
        if target:
            views[-1]["target"] = target
        out.extend(data.tobytes())
        accs.append({"bufferView": len(views) - 1, "componentType": comp, "count": len(data), "type": kind})
        if bounds:
            accs[-1].update(min=data.min(0).tolist(), max=data.max(0).tolist())
        return len(accs) - 1
    mesh = {"POSITION": put(pos.astype("f4"), "VEC3", bounds=True, target=34962), "NORMAL": put(nor.astype("f4"), "VEC3", target=34962),
            "TEXCOORD_0": put(uv.astype("f4"), "VEC2", target=34962), "JOINTS_0": put(top.astype("u1"), "VEC4", 5121, target=34962),
            "WEIGHTS_0": put(k.astype("f4"), "VEC4", target=34962)}
    faces = put(tris.reshape(-1), "SCALAR", 5125, target=34963)
    at = {n: np.array(j[1:]) for n, j in JOINTS.items()}
    unbind = np.tile(np.eye(4, dtype="f4"), (len(NAMES), 1, 1))
    for i, n in enumerate(NAMES):
        unbind[i, 3, :3] = -at[n]
    binds = put(unbind.reshape(-1, 16), "MAT4")
    nodes = []
    for n in NAMES:
        parent = JOINTS[n][0]
        nodes.append({"name": n, "translation": (at[n] - (at[parent] if parent else 0)).tolist()})
        kids = [NAMES.index(c) for c in NAMES if JOINTS[c][0] == n]
        if kids:
            nodes[-1]["children"] = kids
    nodes += [{"name": "wraith", "mesh": 0, "skin": 0}, {"name": "Armature", "children": [0, len(NAMES)]}]
    made = {"asset": {"version": "2.0", "generator": "rig_wraith.py"}, "scene": 0, "scenes": [{"nodes": [len(nodes) - 1]}], "nodes": nodes,
            "meshes": [{"name": "wraith", "primitives": [{"attributes": mesh, "indices": faces}]}],
            "skins": [{"joints": list(range(len(NAMES))), "inverseBindMatrices": binds, "skeleton": 0}],
            "bufferViews": views, "accessors": accs, "buffers": [{"byteLength": len(out)}]}
    text = json.dumps(made, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    out.extend(b"\0" * (-len(out) % 4))
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text)
        f.write(struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))


if __name__ == "__main__":
    main(*sys.argv[1:3])
