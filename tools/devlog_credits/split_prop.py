#!/usr/bin/env python3
"""Splits the propeller off Meshy's biplane so the pilot can spin it: python3 -I tools/devlog_credits/split_prop.py in.glb out.glb
The model faces -x; every triangle in front of CUT is propeller, and goes on a node "prop" whose origin is the hub."""
import json, struct, sys
import numpy as np
CUT, HUB = -0.385, [0.0, 0.04, 0.0]

f = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", f[12:16])[0]
j = json.loads(f[20:20 + n])
b = bytearray(f[28 + n:])
prim = j["meshes"][0]["primitives"][0]


def read(i, width):
    a = j["accessors"][i]
    v = j["bufferViews"][a["bufferView"]]
    kind = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
    return np.frombuffer(bytes(b), kind, a["count"] * width, v.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, width)


points = read(prim["attributes"]["POSITION"], 3)
tris = read(prim["indices"], 1).reshape(-1, 3)
front = points[tris].mean(axis=1)[:, 0] < CUT


def indices(part):
    data = part.astype(np.uint32).tobytes()
    while len(b) % 4:
        b.append(0)
    j["bufferViews"].append({"buffer": 0, "byteOffset": len(b), "byteLength": len(data), "target": 34963})
    b.extend(data)
    j["accessors"].append({"bufferView": len(j["bufferViews"]) - 1, "componentType": 5125, "count": part.size, "type": "SCALAR"})
    return len(j["accessors"]) - 1


blade = dict(prim, indices=indices(tris[front]))
prim["indices"] = indices(tris[~front])
j["meshes"].append({"name": "prop", "primitives": [blade]})
hub = [float(points[tris[front]].reshape(-1, 3)[:, 0].mean()), HUB[1], HUB[2]]
j["nodes"] += [{"name": "prop", "translation": hub, "children": [2]}, {"name": "blades", "mesh": 1, "translation": [-v for v in hub]}]
j["scenes"][0]["nodes"].append(1)
j["buffers"][0]["byteLength"] = len(b)
text = json.dumps(j, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
b.extend(b"\0" * (-len(b) % 4))
open(sys.argv[2], "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(b)) + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(b), b"BIN\0") + bytes(b))
print("propeller triangles", int(front.sum()), "of", len(tris), "hub", hub)
