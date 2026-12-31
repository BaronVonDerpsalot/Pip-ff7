"""Can a Meshy hand close round something? Meshy's rig gives one stiff bone a hand, so this adds three to the right one:
Fingers, FingerTips and Thumb. python3 scratch/tad_look/grip.py out.glb   Writes a copy; tad_live.glb is untouched. (THE-431)"""
import copy, sys
import numpy as np
sys.path.insert(0, 'tools/mangle_check')
from glb import Glb
from rebind import quaternion

g = Glb('assets/creatures/tad/tad_live.glb')
at = lambda n: np.linalg.inv(g.ibm[g.names.index(n)].reshape(4, 4).T.astype(float))
wrist = at('RightHand')[:3, 3]
d = g.dense()
hand = g.names.index('RightHand')
p = g.pos.astype(float) - wrist
mine = d[:, hand] > .5
u = p[mine].mean(0); u /= np.linalg.norm(u)                       # wrist to finger ends
w = np.array([0, 0, 1.0]); w -= u * (w @ u); w /= np.linalg.norm(w)   # towards the thumb
n = np.cross(w, u); n = n if n[0] > 0 else -n                      # out of the palm, towards his body
along, side = p @ u, p @ w
L, W = along[mine].max(), side[mine].max()
print('hand %.3f long, thumb side %.3f to %.3f' % (L, side[mine].min(), W))
KNUCKLE, MIDDLE, THUMB = .50 * L, .74 * L, .42 * W
soft = lambda x: np.clip(x / (.10 * L) + .5, 0, 1)
thumb = soft(side - THUMB) * soft(along - .12 * L) * (along < .80 * L)
tips = soft(along - MIDDLE) * (1 - thumb)
fingers = soft(along - KNUCKLE) * (1 - thumb) - tips
nodes = g.j['skins'][0]['joints']


def bone(name, parent, root, much):
    """One more bone whose axes are: x across the hand to the thumb, y along the fingers, z out of the palm."""
    global d
    world = np.eye(4); world[:3, 0], world[:3, 1], world[:3, 2], world[:3, 3] = np.cross(u, n), u, n, root
    local = np.linalg.inv(at(parent)) @ world
    size = np.linalg.norm(local[:3, :3], axis=0)
    much = d[:, hand] * much
    d = np.c_[d, much]
    g.j['nodes'].append({'name': name, 'translation': local[:3, 3].tolist(), 'rotation': quaternion(local[:3, :3] / size), 'scale': size.tolist()})
    top = g.j['nodes'][nodes[g.names.index(parent)]]
    top['children'] = top.get('children', []) + [len(g.j['nodes']) - 1]
    nodes.append(len(g.j['nodes']) - 1); g.names.append(name)
    g.ibm = np.vstack([g.ibm, np.linalg.inv(world).T.reshape(1, 16)]).astype('<f4')
    print(name, int((much > .3).sum()), 'points')


bone('Fingers', 'RightHand', wrist + u * KNUCKLE, fingers)
bone('FingerTips', 'Fingers', wrist + u * MIDDLE, tips)
bone('Thumb', 'RightHand', wrist + u * .25 * L + w * THUMB, thumb)
d[:, hand] -= d[:, -3:].sum(1)
g.set_dense(np.clip(d, 0, 1))
g.bin = bytearray(bytes(g.bin) + b'\0' * (-len(g.bin) % 4))
skin = g.j['skins'][0]
g.j['bufferViews'].append({'buffer': 0, 'byteOffset': len(g.bin), 'byteLength': g.ibm.nbytes})
a = copy.deepcopy(g.j['accessors'][skin['inverseBindMatrices']])
for k in ('byteOffset', 'min', 'max'): a.pop(k, None)
a.update(bufferView=len(g.j['bufferViews']) - 1, count=len(g.ibm))
g.j['accessors'].append(a); skin['inverseBindMatrices'] = len(g.j['accessors']) - 1
g.bin += g.ibm.tobytes(); g.j['buffers'][0]['byteLength'] = len(g.bin)
g.save(sys.argv[1])
