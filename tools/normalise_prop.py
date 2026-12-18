# Turns one Meshy model of a single prop into a kit prop: centred on its base (x and z), base at y=0, its
# largest side set to `size`, its base colour shrunk to `tex` pixels, written as <name>.glb in out_dir.
# Needs: pip install trimesh networkx scipy pillow
# Usage: python3 -I tools/normalise_prop.py in.glb out_dir name [size=0.6] [tex=1024]
import sys, os
import numpy as np, trimesh
from PIL import Image
src, out_dir, name = sys.argv[1], sys.argv[2], sys.argv[3]
size = float(sys.argv[4]) if len(sys.argv) > 4 else 0.6
tex = int(sys.argv[5]) if len(sys.argv) > 5 else 1024
scene = trimesh.load(src)
mesh = trimesh.util.concatenate(list(scene.geometry.values())) if isinstance(scene, trimesh.Scene) else scene
mat = mesh.visual.material
img = getattr(mat, 'baseColorTexture', None) or getattr(mat, 'image', None)
img = img.convert('RGB').resize((tex, tex), Image.LANCZOS)
lo, hi = mesh.bounds
mesh.apply_translation([-(lo[0] + hi[0]) / 2, -lo[1], -(lo[2] + hi[2]) / 2])
mesh.apply_scale(size / float((hi - lo).max()))
mesh.visual = trimesh.visual.TextureVisuals(uv=mesh.visual.uv, material=trimesh.visual.material.PBRMaterial(
    name=name, baseColorTexture=img, metallicFactor=0.0, roughnessFactor=1.0))
os.makedirs(out_dir, exist_ok=True)
dst = os.path.join(out_dir, name + '.glb')
mesh.export(dst)
print(name, len(mesh.faces), 'faces', np.round(mesh.bounds[1] - mesh.bounds[0], 3), os.path.getsize(dst) // 1024, 'KB')
