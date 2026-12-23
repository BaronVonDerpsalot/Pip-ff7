#!/usr/bin/env python3
"""Cut the baked garden (ground slab, grass, bushes, trees) off a concept-led house GLB, so district_3d.gd, which sizes a
house by its bounding box, sizes the house itself. python3 -I tools/houses/crop_base.py in.glb out.glb [slab] [--roofbox] [--core=x0,x1,y0,y1,z0,z1]
Removes faces that are leaf green (sampled from the texture; the jade roof is much bluer and stays) and faces lying wholly
within `slab` (share of the model's height, default 0.03) of the bottom, then drops the small loose scraps left over.
--roofbox also removes whatever stands outside the roof's footprint (trunks, boulders); not for a house with a ladder or
steps reaching past its eaves. --core puts a plain plaster box inside the walls (model units), for the walls Meshy leaves
out on the sides the concept picture never showed, so you can't see through the house. Needs trimesh, numpy, scipy, Pillow. Follow with tools/the177/shrink_glb.py."""
import sys
import numpy as np
import trimesh

src, dst = sys.argv[1], sys.argv[2]
roofbox = "--roofbox" in sys.argv
nums = [a for a in sys.argv[3:] if not a.startswith("--")]
slab = float(nums[0]) if nums else 0.03
m = trimesh.load(src, force="mesh", process=False)
mat = m.visual.material
img = np.asarray((getattr(mat, "baseColorTexture", None) or mat.image).convert("RGB"), np.uint8)
h, w = img.shape[:2]
uv = m.visual.uv[m.faces]                                      # (faces, 3, 2)
votes = np.zeros(len(m.faces))
jade = np.zeros(len(m.faces))
for bc in ((1 / 3, 1 / 3, 1 / 3), (.6, .2, .2), (.2, .6, .2), (.2, .2, .6)):
    p = (uv * np.array(bc)[None, :, None]).sum(1)
    x = np.clip((p[:, 0] % 1) * w, 0, w - 1).astype(int)
    y = np.clip((1 - (p[:, 1] % 1)) * h, 0, h - 1).astype(int)
    c = img[y, x].astype(np.float32) / 255
    mx, mn = c.max(1), c.min(1)
    d = np.maximum(mx - mn, 1e-6)
    r, g, b = c[:, 0], c[:, 1], c[:, 2]
    hue = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) / 6
    sat = (mx - mn) / np.maximum(mx, 1e-6)
    votes += (hue > 0.15) & (hue < 0.36) & (sat > 0.25)
    jade += (hue > 0.40) & (hue < 0.56) & (sat > 0.25)
green = votes >= 2
y = m.vertices[:, 1]
low = y[m.faces].max(1) < y.min() + slab * np.ptp(y)
keep = ~(green | low)
if roofbox:
    c3 = m.vertices[m.faces].mean(1)
    roof = c3[(jade >= 3) & (y[m.faces].min(1) > y.min() + 0.45 * np.ptp(y))]
    for axis in (0, 2):
        lo, hi = np.percentile(roof[:, axis], (0.3, 99.7))
        keep &= (c3[:, axis] > lo - 0.012) & (c3[:, axis] < hi + 0.012)
m.update_faces(keep)
m.remove_unreferenced_vertices()
# scraps: connected pieces (by position, so UV seams don't split them) under 0.06 % of the area
_, weld = np.unique(np.round(m.vertices, 4), axis=0, return_inverse=True)
wf = weld.reshape(-1)[m.faces]
adj = trimesh.graph.face_adjacency(wf)
labels = trimesh.graph.connected_component_labels(adj, node_count=len(wf))
size = np.bincount(labels, weights=m.area_faces)               # by area: a whole wall can be two big triangles
m.update_faces(size[labels] >= 0.0006 * m.area)
m.remove_unreferenced_vertices()
core = [a for a in sys.argv[3:] if a.startswith("--core=")]
if core:
    x0, x1, y0, y1, z0, z1 = (float(v) for v in core[0][7:].split(","))
    # the box takes its colour from the middle of the biggest pale (plaster) face
    mid = m.visual.uv[m.faces].mean(1)
    c = img[np.clip((1 - mid[:, 1] % 1) * h, 0, h - 1).astype(int), np.clip(mid[:, 0] % 1 * w, 0, w - 1).astype(int)].astype(np.float32)
    pale = (c.min(1) > 150) & (c[:, 0] >= c[:, 2])
    plaster = mid[pale][np.argmax(m.area_faces[pale])]
    box = trimesh.creation.box(extents=(x1 - x0, y1 - y0, z1 - z0))
    box.apply_translation(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2))
    box.unmerge_vertices()                                      # flat sides: each face has its own normals
    uvs = np.vstack([m.visual.uv, np.tile(plaster, (len(box.vertices), 1))])
    m = trimesh.Trimesh(vertices=np.vstack([m.vertices, box.vertices]), faces=np.vstack([m.faces, box.faces + len(m.vertices)]),
                        vertex_normals=np.vstack([m.vertex_normals, np.repeat(box.face_normals, 3, axis=0)]),
                        visual=trimesh.visual.TextureVisuals(uv=uvs, material=mat), process=False)
m.export(dst, include_normals=True)
print(dst, "faces", len(keep), "->", len(m.faces), "bounds", m.bounds.round(3).tolist())
