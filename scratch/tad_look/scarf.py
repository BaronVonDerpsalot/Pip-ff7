"""Gives the hanging end of Tad's scarf a mesh of its own in tad_live.glb, so it can come off when the scarf becomes his sling.
Run once on a new model, from the repo: python3 scratch/tad_look/scarf.py"""
import json, struct
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
GLB = 'assets/creatures/tad/tad_live.glb'
T = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
W = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

raw = open(GLB, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]
js, body = json.loads(raw[20:20 + n]), bytearray(raw[28 + n:])
assert len(js['meshes']) == 1, 'already done'


def acc(i):
    a = js['accessors'][i]; v = js['bufferViews'][a['bufferView']]
    assert 'byteStride' not in v or v['byteStride'] == W[a['type']] * np.dtype(T[a['componentType']]).itemsize
    return np.frombuffer(bytes(body), T[a['componentType']], a['count'] * W[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(a['count'], -1)


def add(data, like, target):
    while len(body) % 4: body.append(0)
    a = dict(js['accessors'][like]); a.update(bufferView=len(js['bufferViews']), count=len(data)); a.pop('byteOffset', None)
    if 'min' in a: a['min'], a['max'] = data.min(0).tolist(), data.max(0).tolist()
    js['bufferViews'].append({'buffer': 0, 'byteOffset': len(body), 'byteLength': data.nbytes, 'target': target})
    body.extend(data.tobytes()); js['accessors'].append(a)
    return len(js['accessors']) - 1


p = js['meshes'][0]['primitives'][0]
at, tri = acc(p['attributes']['POSITION']), acc(p['indices']).reshape(-1, 3)
_, same = np.unique(np.round(at, 5), axis=0, return_inverse=True); same = same.ravel(); t = same[tri]
e = np.r_[t[:, :2], t[:, 1:]]
piece = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), (same.max() + 1,) * 2))[1][t[:, 0]]
# the piece that has the furthest-forward dot of his chest
low = np.where((at[:, 1] > 0.47) & (at[:, 1] < 0.55), at[:, 2], -9)
scarf = piece == piece[np.any(tri == low.argmax(), axis=1)][0]
print(scarf.sum(), 'triangles come off', at[np.unique(tri[scarf])].min(0), at[np.unique(tri[scarf])].max(0))
prims = []
for mine in (~scarf, scarf):
    used, new = np.unique(tri[mine], return_inverse=True)
    q = {k: v for k, v in p.items() if k not in ('attributes', 'indices')}
    q['attributes'] = {k: add(acc(v)[used], v, 34962) for k, v in p['attributes'].items()}
    q['indices'] = add(new.reshape(-1, 1).astype(T[js['accessors'][p['indices']]['componentType']]), p['indices'], 34963)
    prims.append(q)
old = {p['indices'], *p['attributes'].values()}
js['meshes'][0]['primitives'] = [prims[0]]
js['meshes'].append({'name': 'scarf', 'primitives': [prims[1]]})
i = next(i for i, v in enumerate(js['nodes']) if v.get('mesh') == 0)
twin = dict(js['nodes'][i]); twin.update(name='scarf', mesh=1); js['nodes'].append(twin)
for holder in js['nodes'] + js['scenes']:
    for key in ('children', 'nodes'):
        if i in holder.get(key, []): holder[key].append(len(js['nodes']) - 1)
# drop the old arrays: pack what is still used
keep = [k for k in range(len(js['accessors'])) if k not in old]; num = {k: j for j, k in enumerate(keep)}
js['accessors'] = [js['accessors'][k] for k in keep]
for m in js['meshes']:
    for q in m['primitives']:
        q['indices'] = num[q['indices']]; q['attributes'] = {k: num[v] for k, v in q['attributes'].items()}
for s in js['skins']: s['inverseBindMatrices'] = num[s['inverseBindMatrices']]
for a in js.get('animations', []):
    for s in a['samplers']: s['input'], s['output'] = num[s['input']], num[s['output']]
used = sorted({a['bufferView'] for a in js['accessors']} | {m['bufferView'] for m in js['images']}); vn = {k: j for j, k in enumerate(used)}; out = bytearray()
views = []
for k in used:
    v = dict(js['bufferViews'][k]); o = v.get('byteOffset', 0)
    while len(out) % 4: out.append(0)
    v['byteOffset'] = len(out); out.extend(body[o:o + v['byteLength']]); views.append(v)
js['bufferViews'] = views
for a in js['accessors'] + js['images']: a['bufferView'] = vn[a['bufferView']]
while len(out) % 4: out.append(0)
js['buffers'][0]['byteLength'] = len(out)
s = json.dumps(js, separators=(',', ':')).encode(); s += b' ' * (-len(s) % 4)
open(GLB, 'wb').write(b'glTF' + struct.pack('<II', 2, 28 + len(s) + len(out)) + struct.pack('<I', len(s)) + b'JSON' + s + struct.pack('<I', len(out)) + b'BIN\0' + out)
