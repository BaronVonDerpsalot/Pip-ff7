# Splits a Meshy model of a prop sheet (several props in a row, none touching) into one .glb per prop,
# left to right, each centred on its base with its base colour shrunk. The creature kit makes its props
# this way: one image-to-3D of a whole row costs one model instead of one per prop.
# Needs: pip install trimesh networkx scipy pillow
# Usage: python3 -I tools/split_prop_sheet.py sheet.glb out_dir name1,name2,... [texture_size]
import sys, os
import numpy as np, trimesh
from PIL import Image
src, out_dir, names = sys.argv[1], sys.argv[2], sys.argv[3].split(',')
size = int(sys.argv[4]) if len(sys.argv) > 4 else 1024
scene = trimesh.load(src)
mesh = trimesh.util.concatenate(list(scene.geometry.values())) if isinstance(scene, trimesh.Scene) else scene
mesh.merge_vertices(merge_tex=True, merge_norm=True)
mat = mesh.visual.material
img = getattr(mat, 'baseColorTexture', None) or getattr(mat, 'image', None)
img = img.convert('RGB').resize((size, size), Image.LANCZOS)
parts = [p for p in mesh.split(only_watertight=False) if len(p.faces) > 30]
parts.sort(key=lambda p: p.bounds[0][0])
if len(parts) != len(names):
    # Smart-topology sheets (meshy-t2) come apart into loose shells: a cart's wheels, a lever's base.
    # Gather every shell into as many props as there are names, cutting at the widest gaps between centres.
    pieces = sorted(mesh.split(only_watertight=False), key=lambda p: p.bounds.mean(axis=0)[0])
    xs = [p.bounds.mean(axis=0)[0] for p in pieces]
    cuts = sorted(sorted(range(1, len(xs)), key=lambda i: xs[i] - xs[i - 1])[-(len(names) - 1):])
    if len(pieces) < len(names):
        raise SystemExit(f'{len(pieces)} pieces but {len(names)} names: check the sheet')
    groups = [pieces[a:b] for a, b in zip([0] + cuts, cuts + [len(pieces)])]
    print(f'{len(parts)} big pieces for {len(names)} names: gathered {len(pieces)} shells by position')
    parts = [trimesh.util.concatenate(g) for g in groups]
os.makedirs(out_dir, exist_ok=True)
for p, name in zip(parts, names):
    lo, hi = p.bounds
    p.apply_translation([-(lo[0] + hi[0]) / 2, -lo[1], -(lo[2] + hi[2]) / 2])
    p.visual = trimesh.visual.TextureVisuals(uv=p.visual.uv, material=trimesh.visual.material.PBRMaterial(
        name=name, baseColorTexture=img, metallicFactor=0.0, roughnessFactor=1.0))
    dst = os.path.join(out_dir, name + '.glb')
    p.export(dst)
    print(name, len(p.faces), 'faces', np.round(hi - lo, 3), os.path.getsize(dst) // 1024, 'KB')
