"""Gives Tad's tail a bone of its own, so it can tuck up when he sits: python3 scratch/tad_look/tailbone.py. Run once, after rebind.py."""
import copy, sys
import numpy as np
sys.path.insert(0, 'tools/mangle_check')
from glb import Glb

ROOT = np.array([0.0, 0.42, -0.03])     # where the tail meets his jacket, in the model's own units
g = Glb('assets/creatures/tad/tad_live.glb')
assert 'tail' not in g.names, 'it has one already'
x, y, z = g.pos.T.astype(float)
hips = g.names.index('Hips')
d = g.dense()
much = d[:, hips] * ((-0.045 - z) / 0.05).clip(0, 1) * (y > 0.385)     # only what rebind.py tied to his hips, never the back of his helmet
d[:, hips] -= much
d = np.c_[d, much]
over = np.linalg.inv(g.ibm[hips].reshape(4, 4).T.astype(float))
world = np.eye(4); world[:3, 3] = ROOT
local = np.linalg.inv(over) @ world                     # the tail's bone stands square to the model
size = np.linalg.norm(local[:3, :3], axis=0)
from rebind import quaternion
skin = g.j['skins'][0]
skin['joints'].append(len(g.j['nodes']))
parent = g.j['nodes'][skin['joints'][hips]]
parent['children'] = parent.get('children', []) + [len(g.j['nodes'])]
g.j['nodes'].append({'name': 'tail', 'translation': local[:3, 3].tolist(), 'rotation': quaternion(local[:3, :3] / size), 'scale': size.tolist()})
binds = np.vstack([g.ibm, np.linalg.inv(world).T.reshape(1, 16)]).astype('<f4')
g.names.append('tail')
g.set_dense(d)
g.bin = bytearray(bytes(g.bin) + b'\0' * (-len(g.bin) % 4))
g.j['bufferViews'].append({'buffer': 0, 'byteOffset': len(g.bin), 'byteLength': binds.nbytes})
a = copy.deepcopy(g.j['accessors'][skin['inverseBindMatrices']])
a.pop('byteOffset', None); a.pop('min', None); a.pop('max', None)
a.update(bufferView=len(g.j['bufferViews']) - 1, count=len(binds))
g.j['accessors'].append(a)
skin['inverseBindMatrices'] = len(g.j['accessors']) - 1
g.bin += binds.tobytes()
g.j['buffers'][0]['byteLength'] = len(g.bin)
g.save()
print('tail bone on', int((much > 0).sum()), 'of', len(much), 'points')
