#!/usr/bin/env python3
"""THE-177: split a one-mesh GLB (e.g. a Meshy contact-sheet model) into loose parts.
Usage: python split_parts.py in.glb out_dir [min_tris=200]
Welds vertices by position, labels connected components, writes each as its own GLB (pivot at bottom centre, shared
texture re-embedded) and prints triangles, size and effective texture pixels per part (UV area x atlas size)."""
import sys, json, struct, os
import numpy as np
src, outdir = sys.argv[1], sys.argv[2]
mint = int(sys.argv[3]) if len(sys.argv) > 3 else 200
os.makedirs(outdir, exist_ok=True)
d = open(src, 'rb').read()
jl = struct.unpack('<I', d[12:16])[0]
j = json.loads(d[20:20 + jl])
binoff = 20 + jl + 8
bin_ = d[binoff:]
def acc(i):
    a = j['accessors'][i]; bv = j['bufferViews'][a['bufferView']]
    ct = {5126: np.float32, 5125: np.uint32, 5123: np.uint16}[a['componentType']]
    n = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
    o = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(bin_, ct, a['count'] * n, o).reshape(a['count'], n).copy()
p = j['meshes'][0]['primitives'][0]
pos, nor, uv = acc(p['attributes']['POSITION']), acc(p['attributes']['NORMAL']), acc(p['attributes']['TEXCOORD_0'])
idx = acc(p['indices']).reshape(-1, 3).astype(np.int64)
img = j['images'][0]; bv = j['bufferViews'][img['bufferView']]
imgb = bin_[bv.get('byteOffset', 0):bv.get('byteOffset', 0) + bv['byteLength']]
from PIL import Image; import io
tw, th = Image.open(io.BytesIO(imgb)).size
key = np.round(pos / 1e-5).astype(np.int64)
_, weld = np.unique(key, axis=0, return_inverse=True); weld = weld.reshape(-1)
lab = np.arange(weld.max() + 1)
tri = weld[idx]
while True:
    m = lab[tri].min(1)
    new = lab.copy()
    for k in range(3): np.minimum.at(new, tri[:, k], m)
    new = new[new]
    if (new == lab).all(): break
    lab = new
tl = lab[tri[:, 0]]
comps = [c for c in np.unique(tl) if (tl == c).sum() >= mint]
def glb(path, P, N, U, I):
    chunks = []; views = []; off = 0
    for arr in (P, N, U, I):
        b = arr.tobytes(); views.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(b)}); chunks.append(b)
        pad = (-len(b)) % 4; chunks.append(b'\0' * pad); off += len(b) + pad
    views.append({'buffer': 0, 'byteOffset': off, 'byteLength': len(imgb)}); chunks.append(imgb); chunks.append(b'\0' * ((-len(imgb)) % 4))
    blob = b''.join(chunks)
    g = {'asset': {'version': '2.0'}, 'scene': 0, 'scenes': [{'nodes': [0]}], 'nodes': [{'mesh': 0}],
         'meshes': [{'primitives': [{'attributes': {'POSITION': 0, 'NORMAL': 1, 'TEXCOORD_0': 2}, 'indices': 3, 'material': 0}]}],
         'materials': [{'pbrMetallicRoughness': {'baseColorTexture': {'index': 0}, 'metallicFactor': 0.0, 'roughnessFactor': 0.9}}],
         'textures': [{'source': 0, 'sampler': 0}], 'samplers': [{'magFilter': 9729, 'minFilter': 9987}],
         'images': [{'bufferView': 4, 'mimeType': 'image/png'}], 'buffers': [{'byteLength': len(blob)}], 'bufferViews': views,
         'accessors': [{'bufferView': 0, 'componentType': 5126, 'count': len(P), 'type': 'VEC3', 'min': P.min(0).tolist(), 'max': P.max(0).tolist()},
                       {'bufferView': 1, 'componentType': 5126, 'count': len(N), 'type': 'VEC3'},
                       {'bufferView': 2, 'componentType': 5126, 'count': len(U), 'type': 'VEC2'},
                       {'bufferView': 3, 'componentType': 5125, 'count': len(I), 'type': 'SCALAR'}]}
    jb = json.dumps(g).encode(); jb += b' ' * ((-len(jb)) % 4)
    open(path, 'wb').write(b'glTF' + struct.pack('<II', 2, 12 + 8 + len(jb) + 8 + len(blob)) + struct.pack('<I', len(jb)) + b'JSON' + jb + struct.pack('<I', len(blob)) + b'BIN\0' + blob)
rows = []
for n, c in enumerate(sorted(comps, key=lambda c: (round(-pos[idx[tl == c]].mean((0, 1))[1], 1), pos[idx[tl == c]].mean((0, 1))[0]))):
    t = idx[tl == c]; used = np.unique(t); remap = np.zeros(len(pos), np.int64); remap[used] = np.arange(len(used))
    P = pos[used].copy(); ctr = np.array([(P[:, 0].min() + P[:, 0].max()) / 2, P[:, 1].min(), (P[:, 2].min() + P[:, 2].max()) / 2], np.float32)
    P -= ctr; U = uv[used]; I = remap[t].astype(np.uint32).reshape(-1)
    ext = P.max(0) - P.min(0)
    # UV area covered by the part's triangles, as pixels of the atlas
    a = U[remap[t]]; area = 0.5 * np.abs((a[:, 1, 0] - a[:, 0, 0]) * (a[:, 2, 1] - a[:, 0, 1]) - (a[:, 2, 0] - a[:, 0, 0]) * (a[:, 1, 1] - a[:, 0, 1])).sum()
    px = (area * tw * th) ** 0.5
    glb(os.path.join(outdir, f'part_{n:02d}.glb'), P.astype(np.float32), nor[used].astype(np.float32), U.astype(np.float32), I)
    rows.append((n, len(t), ext, px))
    print(f'part_{n:02d} tris={len(t)} size={ext[0]:.2f}x{ext[1]:.2f}x{ext[2]:.2f} texture~{px:.0f}px of {tw}x{th} atlas')
print('parts', len(rows))
