#!/usr/bin/env python3
"""The creator's can (THE-179): python3 -I tools/devlog_credits/make_can.py mesh.json texture.png assets/devlog/can.glb
mesh.json is {v, n, u, i} read out of his Meshy FBX with Godot (not in the repo). Stands it 0.22 tall on its own middle."""
import io, json, struct, sys
import numpy as np
from PIL import Image

m = json.load(open(sys.argv[1]))
v, n, u = (np.array(m[k], np.float32) for k in ("v", "n", "u"))
i = np.array(m["i"], np.uint32).reshape(-1, 3)[:, ::-1]  # Godot winds the other way round
v -= (v.max(0) + v.min(0)) / 2
v *= 0.22 / np.ptp(v[:, 1])
jpg = io.BytesIO()
Image.open(sys.argv[2]).convert("RGB").resize((512, 512), Image.LANCZOS).save(jpg, "JPEG", quality=90)
out, views, acc = bytearray(), [], []


def put(raw, **entry):
    out.extend(b"\0" * (-len(out) % 4))
    views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(raw)})
    out.extend(raw)
    if entry:
        acc.append({"bufferView": len(views) - 1, **entry})


put(v.tobytes(), componentType=5126, count=len(v), type="VEC3", min=v.min(0).tolist(), max=v.max(0).tolist())
put(n.tobytes(), componentType=5126, count=len(n), type="VEC3")
put(u.tobytes(), componentType=5126, count=len(u), type="VEC2")
put(i.tobytes(), componentType=5125, count=i.size, type="SCALAR")
put(jpg.getvalue())
out.extend(b"\0" * (-len(out) % 4))
doc = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "can", "mesh": 0}],
       "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3, "material": 0}]}],
       "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0}}], "textures": [{"source": 0}],
       "images": [{"bufferView": 4, "mimeType": "image/jpeg", "name": "label"}], "accessors": acc, "bufferViews": views,
       "buffers": [{"byteLength": len(out)}]}
text = json.dumps(doc, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
open(sys.argv[3], "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)) + struct.pack("<I4s", len(text), b"JSON")
                              + text + struct.pack("<I4s", len(out), b"BIN\0") + bytes(out))
