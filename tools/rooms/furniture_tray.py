"""Many small CC0 pieces, one Meshy retexture (docs/recipes/rooms.md).

  furniture_tray.py lay <furniture dir> <tray.glb> <tray.json> piece piece ...   lays the pieces out in a grid as one mesh
  furniture_tray.py split <retextured.glb> <tray.json> <out.glb> [texture size]  cuts it back into named pieces, one texture

Run with python3 -I; needs trimesh, numpy, pillow, scipy.
"""
import io
import json
import sys

import numpy as np
import trimesh
from PIL import Image

STEP = 1.9  # metres between pieces; every Kenney piece is under 1.6 wide


def lay(folder, tray, notes, names):
    parts, cells = [], {}
    for i, name in enumerate(names):
        m = trimesh.load(f"{folder}/{name}.glb").to_geometry()
        m = trimesh.Trimesh(m.vertices, m.faces, process=False)
        m.merge_vertices()
        lo, hi = m.bounds
        c = np.array([(i % 4) * STEP, 0, (i // 4) * STEP])
        m.apply_translation(c - np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2]))
        cells[name] = [float(c[0]), float(c[2])]
        parts.append(m)
    whole = trimesh.util.concatenate(parts)
    whole.export(tray)
    json.dump({"cells": cells, "min": whole.bounds[0].tolist(), "max": whole.bounds[1].tolist()}, open(notes, "w"))


def split(done, notes, out, size=2048):
    d = json.load(open(notes))
    m = trimesh.load(done).to_geometry()
    lo, hi = np.array(d["min"]), np.array(d["max"])
    # Meshy hands it back centred and maybe rescaled
    k = (hi - lo)[0] / m.extents[0]
    v = (m.vertices - m.bounds[0]) * k + lo
    names = list(d["cells"])
    centres = np.array([d["cells"][n] for n in names])
    mid = v[m.faces].mean(axis=1)[:, [0, 2]]
    owner = np.argmin(((mid[:, None] - centres[None]) ** 2).sum(-1), axis=1)
    pic = m.visual.material.baseColorTexture.convert("RGB").resize((size, size), Image.LANCZOS)
    buf = io.BytesIO()
    pic.save(buf, "JPEG", quality=88)
    pic = Image.open(io.BytesIO(buf.getvalue()))
    mat = trimesh.visual.material.PBRMaterial(name="furniture", baseColorTexture=pic, metallicFactor=0.0, roughnessFactor=1.0)
    scene = trimesh.Scene()
    for i, name in enumerate(names):
        f = m.faces[owner == i]
        used, back = np.unique(f, return_inverse=True)
        verts = v[used] - np.array([centres[i][0], 0, centres[i][1]])
        piece = trimesh.Trimesh(verts, back.reshape(-1, 3), process=False,
                                visual=trimesh.visual.TextureVisuals(uv=m.visual.uv[used], material=mat))
        print(f"{name}: {len(f)} triangles, {piece.extents.round(2).tolist()}")
        scene.add_geometry(piece, node_name=name, geom_name=name)
    scene.export(out)


if __name__ == "__main__":
    if sys.argv[1] == "lay":
        lay(sys.argv[2], sys.argv[3], sys.argv[4], sys.argv[5:])
    else:
        split(sys.argv[2], sys.argv[3], sys.argv[4], *map(int, sys.argv[5:6]))
