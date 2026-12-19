# Cuts the triangle count of a one-mesh Meshy/TRELLIS .glb for the game, keeping its UVs and texture (THE-185).
# Uses meshoptimizer's attribute-aware simplifier so the painted texture still lines up. Tangents are dropped
# (Godot regenerates them on import and the toon fill ignores normal maps). The texture is copied untouched.
# Usage: python3 -I tools/town3d/decimate_glb.py in.glb out.glb <target triangles> [max error 0.05]   (needs: pip install meshoptimizer numpy)
# Reversible: the originals stay in git history (commit before THE-185); re-run on a copy of them with another target.
import json, struct, sys
import numpy as np
import meshoptimizer as mo

src, dst, target = sys.argv[1], sys.argv[2], int(sys.argv[3])
max_err = float(sys.argv[4]) if len(sys.argv) > 4 else 0.05  # raise it if the target is not reached (UV seams lock vertices)
f = open(src, 'rb').read()
jl = struct.unpack('<I', f[12:16])[0]
j = json.loads(f[20:20 + jl])
bin_ = f[20 + jl + 8:]
prim = j['meshes'][0]['primitives'][0]
if len(j['meshes']) != 1 or len(j['meshes'][0]['primitives']) != 1:
    raise SystemExit('expects one mesh with one primitive')


def acc(i, dt, n):
    a = j['accessors'][i]
    bv = j['bufferViews'][a['bufferView']]
    off = bv.get('byteOffset', 0) + a.get('byteOffset', 0)
    return np.frombuffer(bin_, dtype=dt, count=a['count'] * n, offset=off).reshape(a['count'], n) if n > 1 else np.frombuffer(bin_, dtype=dt, count=a['count'], offset=off)


pos = acc(prim['attributes']['POSITION'], np.float32, 3).copy()
nor = acc(prim['attributes']['NORMAL'], np.float32, 3).copy()
uv = acc(prim['attributes']['TEXCOORD_0'], np.float32, 2).copy()
idx_dt = np.uint32 if j['accessors'][prim['indices']]['componentType'] == 5125 else np.uint16
idx = acc(prim['indices'], idx_dt, 1).astype(np.uint32)
tris_in = len(idx) // 3
import ctypes
lib = mo.simplifier.lib  # the package's wrapper passes a bare Python float to C: declare the C signature first
c = ctypes
lib.meshopt_simplifyWithAttributes.argtypes = [c.POINTER(c.c_uint), c.POINTER(c.c_uint), c.c_size_t, c.POINTER(c.c_float), c.c_size_t, c.c_size_t,
    c.POINTER(c.c_float), c.c_size_t, c.POINTER(c.c_float), c.c_size_t, c.POINTER(c.c_ubyte), c.c_size_t, c.c_float, c.c_uint, c.POINTER(c.c_float)]
lib.meshopt_simplifyWithAttributes.restype = c.c_size_t


def run(pos, nor, uv, idx):
    attrs = np.ascontiguousarray(np.hstack([nor, uv]), dtype=np.float32)
    weights = np.array([0.5, 0.5, 0.5, 4.0, 4.0], dtype=np.float32)
    out = np.zeros(len(idx), dtype=np.uint32)
    n = mo.simplify_with_attributes(out, idx, pos, attrs, weights, target_index_count=target * 3, target_error=max_err, options=int(sys.argv[5]) if len(sys.argv) > 5 else 0)
    return out[:n]


def weld(pos, nor, uv, idx):
    # vertices that share position and UV but differ in normal block the simplifier: merge them and average the normals
    key = np.round(np.hstack([pos, uv]) * 1e5).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    inv = inv.reshape(-1)
    ns = np.zeros((len(first), 3), np.float32)
    np.add.at(ns, inv, nor)
    return pos[first], ns / np.maximum(np.linalg.norm(ns, axis=1, keepdims=True), 1e-8), uv[first], inv[idx].astype(np.uint32)


out = run(pos, nor, uv, idx)
if len(out) > target * 3 * 1.15:
    print('target not reached, welding normals and retrying')
    pos, nor, uv, idx = weld(pos, nor, uv, idx)
    out = run(pos, nor, uv, idx)
# compact: drop unused vertices
used, inv = np.unique(out, return_inverse=True)
pos2, nor2, uv2 = pos[used], nor[used], uv[used]
nor2 /= np.maximum(np.linalg.norm(nor2, axis=1, keepdims=True), 1e-8)
idx2 = inv.astype(np.uint32)

img_bv = j['bufferViews'][j['images'][0]['bufferView']]
img = bin_[img_bv.get('byteOffset', 0):img_bv.get('byteOffset', 0) + img_bv['byteLength']]
blob = bytearray()
views, accs = [], []


def add(data, count, ctype, typ, target_, mn=None, mx=None):
    while len(blob) % 4:
        blob.append(0)
    views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(data), 'target': target_})
    blob.extend(data)
    a = {'bufferView': len(views) - 1, 'componentType': ctype, 'count': count, 'type': typ}
    if mn is not None:
        a['min'], a['max'] = mn, mx
    accs.append(a)


add(pos2.astype('<f4').tobytes(), len(pos2), 5126, 'VEC3', 34962, pos2.min(0).tolist(), pos2.max(0).tolist())
add(nor2.astype('<f4').tobytes(), len(pos2), 5126, 'VEC3', 34962)
add(uv2.astype('<f4').tobytes(), len(pos2), 5126, 'VEC2', 34962)
add(idx2.astype('<u4').tobytes(), len(idx2), 5125, 'SCALAR', 34963)
while len(blob) % 4:
    blob.append(0)
views.append({'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(img)})
blob.extend(img)
j['accessors'], j['bufferViews'] = accs, views
j['images'][0]['bufferView'] = len(views) - 1
prim['attributes'] = {'POSITION': 0, 'NORMAL': 1, 'TEXCOORD_0': 2}
prim['indices'] = 3
j['buffers'] = [{'byteLength': len(blob)}]
js = json.dumps(j, separators=(',', ':')).encode()
while len(js) % 4:
    js += b' '
total = 12 + 8 + len(js) + 8 + len(blob)
with open(dst, 'wb') as o:
    o.write(struct.pack('<III', 0x46546C67, 2, total))
    o.write(struct.pack('<II', len(js), 0x4E4F534A)); o.write(js)
    o.write(struct.pack('<II', len(blob), 0x004E4942)); o.write(bytes(blob))
print(f'{src}: {tris_in} -> {len(idx2)//3} triangles, {len(pos)} -> {len(pos2)} vertices, {total/1e6:.2f} MB')
