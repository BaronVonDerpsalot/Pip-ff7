#!/usr/bin/env python3
"""Cuts the creator's rigged model into the rigid bits the headbutting gag throws about (THE-179):
    python3 -I tools/devlog_credits/split_maker.py creator.glb assets/devlog/maker.glb
His source model is not in the repo. Takes a Mixamo-named skin, facing +z, arms down; writes static meshes facing +x, each
about its own pivot: legs (floor), torso (hips), arm_l and arm_r (shoulder), head, hair, beard and face (middle of the head)."""
import io, json, struct, sys
import numpy as np
from PIL import Image

HIPS, HEAD_UP, HEAD_SIZE = 0.92, 0.86, 1.3  # the first two as in scripts/devlog/maker.gd
MIDDLE = np.array([0.0, 1.72, -0.02])  # middle of his head in the source model

data = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", data[12:16])[0]
j = json.loads(data[20:20 + n])
blob = data[28 + n:]


def read(i):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}[a["type"]]
    kind = np.dtype({5126: np.float32, 5123: np.uint16, 5125: np.uint32, 5121: np.uint8}[a["componentType"]])
    step = v.get("byteStride", width * kind.itemsize)
    start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
    return np.stack([np.frombuffer(blob, kind, width, start + k * step) for k in range(a["count"])])


prim = j["meshes"][0]["primitives"][0]
at = prim["attributes"]
points, normals, uvs = read(at["POSITION"]), read(at["NORMAL"]), read(at["TEXCOORD_0"])
joints, weights = read(at["JOINTS_0"]).astype(int), read(at["WEIGHTS_0"])
tris = read(prim["indices"]).reshape(-1, 3).astype(int)
names = [j["nodes"][i]["name"].split(":")[-1] for i in j["skins"][0]["joints"]]
binds = read(j["skins"][0]["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
bone = {name: np.linalg.inv(m)[:3, 3] for name, m in zip(names, binds)}
source = j["textures"][j["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]
view = j["bufferViews"][j["images"][source]["bufferView"]]
start = view.get("byteOffset", 0)
skin = Image.open(io.BytesIO(blob[start:start + view["byteLength"]])).convert("RGB").resize((1024, 1024), Image.LANCZOS)


def share(wanted):
    """How much of each corner of each triangle belongs to these bones."""
    mask = np.isin(joints, [i for i, name in enumerate(names) if wanted(name)])
    return (weights * mask).sum(axis=1)[tris]


head = share(lambda s: s.startswith("Head")).mean(axis=1) > 0.5
arms = {side: share(lambda s: s.startswith(side) and any(k in s for k in ("Arm", "Hand"))) for side in ("Left", "Right")}
legs = share(lambda s: s == "Hips" or any(k in s for k in ("Leg", "Foot", "Toe")))
left, right = arms["Left"].mean(axis=1) > 0.5, arms["Right"].mean(axis=1) > 0.5
low = (legs.mean(axis=1) > 0.5) & ~head
# Seams keep a little of both sides, so a bent joint shows cloth and not daylight.
parts = {
    "legs": low | ((legs.max(axis=1) > 0.3) & ~head),
    "torso": ~head & ~left & ~right & ~(legs.min(axis=1) > 0.7),
    "arm_l": left | (arms["Left"].max(axis=1) > 0.6),
    "arm_r": right | (arms["Right"].max(axis=1) > 0.6),
}

# The head comes apart by what colour it is and where.
middle = points[tris].mean(axis=1)
uv = uvs[tris].mean(axis=1) % 1.0
pixels = np.asarray(skin)[(uv[:, 1] * 1023).astype(int), (uv[:, 0] * 1023).astype(int)].astype(int)
pale = (pixels[:, 0] > 180) & (pixels[:, 1] > 130)
x, y, z = middle[:, 0], middle[:, 1], middle[:, 2]
beard = head & ~pale & (y < 1.69) & (z > 0.0) & (np.abs(x) < 0.11)
front = head & ~beard & (z > 0.045) & (y < 1.815) & (np.abs(x) < 0.095)
hair = head & ~beard & ~front & ~pale
parts.update({"beard": beard, "face": front, "hair": hair, "head": head & ~beard & ~front & ~hair})

arm_at = {"arm_l": bone["LeftArm"], "arm_r": bone["RightArm"]}


def turned(v):  # facing +z to facing +x
    return np.stack([v[:, 2], v[:, 1], -v[:, 0]], axis=1)


out, views, accessors, meshes, nodes = bytearray(), [], [], [], []


def put(array, kind, shape, target=None):
    while len(out) % 4:
        out.append(0)
    raw = array.tobytes()
    views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(raw), **({"target": target} if target else {})})
    out.extend(raw)
    entry = {"bufferView": len(views) - 1, "componentType": kind, "count": len(array), "type": shape}
    if shape == "VEC3":
        entry.update(min=array.min(axis=0).tolist(), max=array.max(axis=0).tolist())
    accessors.append(entry)
    return len(accessors) - 1


for name, chosen in parts.items():
    used, index = np.unique(tris[chosen], return_inverse=True)
    v, origin = points[used].copy(), [0.0, 0.0, 0.0]
    if name == "torso":
        v[:, 1] -= HIPS
    elif name in arm_at:
        v -= arm_at[name]
        shoulder = arm_at[name] - [0.0, HIPS, 0.0]
        origin = turned(shoulder[None])[0].tolist()  # where the shoulder is, from the hips
    elif name != "legs":
        v = (v - MIDDLE) * HEAD_SIZE
    attributes = {"POSITION": put(turned(v).astype(np.float32), 5126, "VEC3", 34962),
                  "NORMAL": put(turned(normals[used]).astype(np.float32), 5126, "VEC3", 34962),
                  "TEXCOORD_0": put(uvs[used].astype(np.float32), 5126, "VEC2", 34962)}
    meshes.append({"name": name, "primitives": [{"attributes": attributes, "material": 0,
                  "indices": put(index.reshape(-1).astype(np.uint32), 5125, "SCALAR", 34963)}]})
    nodes.append({"name": name, "mesh": len(meshes) - 1, "translation": origin})
    print(name, int(chosen.sum()), "triangles")

jpg = io.BytesIO()
skin.save(jpg, "JPEG", quality=90)
while len(out) % 4:
    out.append(0)
views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(jpg.getvalue())})
out.extend(jpg.getvalue())
out.extend(b"\0" * (-len(out) % 4))
doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes,
       "materials": [{"name": "maker", "doubleSided": True, "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0}}],
       "textures": [{"source": 0}], "images": [{"bufferView": len(views) - 1, "mimeType": "image/jpeg", "name": "skin"}],
       "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(out)}]}
text = json.dumps(doc, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
open(sys.argv[2], "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)) + struct.pack("<I4s", len(text), b"JSON")
                              + text + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
