"""Repairs how a Meshy character's skin is tied to its bones. Meshy's rigger knows people, so it ties a tail to a leg or an arm,
wings to arms and a round belly to the thighs, and they are torn or swung about as soon as the character moves.
python3 tools/mangle_check/rebind.py squirrel mistle   (writes assets/creatures/<who>/<who>_live.glb; run it on the file as Meshy
made it, `git show <commit>:<path>`, never twice). What each one needs is in FIX, found from map.py's picture."""
import os, sys
import numpy as np
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree
from glb import Glb

ROOT = os.path.join(os.path.dirname(__file__), '../../assets/creatures')
SMOOTH = 6      # rounds of evening out weights between neighbours

# Each `part` is (what is surely it, what surely isn't, the bone it goes on); the skin between is shared out by distance along the
# surface. x is the character's left, y up, z forward, all in the model's own units. `belly`: thighs let go of whatever is above them.
FIX = {
    'squirrel': {'parts': [(lambda x, y, z: z < -0.15, lambda x, y, z: z > 0.08, 'Hips')], 'mirror': -0.0525, 'belly': True},
    'mistle': {'parts': [(lambda x, y, z: (z < -0.035) & (y < 0.7) & (abs(x) > 0.17), lambda x, y, z: z > -0.005, 'Spine01')]},
    'lodgemoor': {'parts': [(lambda x, y, z: z < -0.2, lambda x, y, z: z > -0.02, 'Hips')], 'belly': True},
    'otter': {'parts': [(lambda x, y, z: z < -0.1, lambda x, y, z: z > 0.12, 'Hips')], 'belly': True},
    'squirrel_lady': {'parts': [(lambda x, y, z: y > 0.68, lambda x, y, z: (y < 0.56) | (z < -0.05), 'Head')], 'belly': True},
    'beetle': {'parts': [(lambda x, y, z: z < -0.05, lambda x, y, z: z > 0.09, 'Spine02')], 'belly': True},
    'owl': {'parts': [(lambda x, y, z: (z < -0.12) & (y < 0.2), lambda x, y, z: z > -0.02, 'Hips')], 'belly': True},
    'bat': {'parts': [(lambda x, y, z: (abs(x) > 0.16) & (y < 0.52) & (y > 0.15), lambda x, y, z: (y > 0.6) | (abs(x) < 0.09) | (y < 0.12), 'Spine01')], 'belly': True},
    'tad': {'parts': [(lambda x, y, z: z < -0.1, lambda x, y, z: z > -0.02, 'Hips')], 'belly': True},
    'beetle_bright': {'parts': [(lambda x, y, z: (z < -0.12) & (y < 1.1), lambda x, y, z: (z > 0.05) | (y > 1.25), 'Spine02')], 'mirror': 0.01, 'belly': True,
        'arm': ('Left', (0.42, 0.83, 0.28), (0.54, 0.73, 0.37), lambda x, y, z: (x > 0.3) & (z > 0.15) & (y < 1.05))},
    'frog_granny_bright': {'knee': 'Right'},
    'bat_gent_bright': {'parts': [(lambda x, y, z: (y > 0.72) & (abs(x) > 0.26) | (y > 0.93) & (abs(x) > 0.2), lambda x, y, z: (y < 0.7) | (z > -0.035) | (abs(x) < 0.12), 'Spine'),
        (lambda x, y, z: (z < -0.11) & (y < 0.5), lambda x, y, z: (z > -0.06) | (y > 0.62), 'Hips')], 'belly': True},
    'bat_lady_bright': {'parts': [(lambda x, y, z: (z < -0.07) & (abs(x) > 0.2) & (y > 0.85), lambda x, y, z: (z > -0.05) | (abs(x) < 0.06) | (y < 0.8), 'Spine'),
        (lambda x, y, z: y > 1.27 + 9 * (abs(x) > 0.18), lambda x, y, z: (y < 1.22) | (abs(x) > 0.2), 'Head')], 'belly': True,
        'legs': (0.45, lambda x, y, z: (x > 0.03) & (y < 0.05), lambda x, y, z: (x < -0.05) & (y < 0.05))},
    'old_mole': {'belly': True}, 'hedgehog': {'belly': True}, 'mushroom_king': {'belly': True}, 'frog': {'belly': True},
}


def rebind(g, fix):
    d = g.dense()
    x, y, z = g.pos.T.astype(float)
    spot = g.weld()
    n = spot.max() + 1
    t = spot[g.tri]
    e = np.unique(np.sort(np.r_[t[:, :2], t[:, 1:], t[:, ::2]], 1), axis=0)
    e = e[e[:, 0] != e[:, 1]]
    at = np.zeros((n, 3))
    at[spot] = g.pos
    long = np.linalg.norm(at[e[:, 0]] - at[e[:, 1]], axis=1) + 1e-9
    near = coo_matrix((np.r_[long, long], (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), (n, n)).tocsr()
    one = np.zeros((n, d.shape[1]))
    one[spot] = d
    bone = g.names.index
    moved = np.zeros(n, bool)
    for yes, no, to in fix.get('parts', []):
        a, b = np.zeros(n, bool), np.zeros(n, bool)
        a[spot[yes(x, y, z)]] = True
        b[spot[no(x, y, z)]] = True
        da = dijkstra(near, indices=np.flatnonzero(a), min_only=True)
        db = dijkstra(near, indices=np.flatnonzero(b & ~a), min_only=True)
        moved |= da < db
        one[da < db] = np.eye(len(g.names))[bone(to)]
    if 'mirror' in fix:
        mirror(g, one, at, moved, fix['mirror'])
    if 'arm' in fix:
        arm(g, one, at, *fix['arm'])
    if 'knee' in fix:
        knee(g, fix['knee'])
    if 'legs' in fix:
        legs(g, one, at, near, *fix['legs'])
    if fix.get('belly'):
        for side in ['Left', 'Right']:
            top = np.linalg.inv(g.ibm[bone(side + 'UpLeg')].reshape(4, 4).T.astype(float))[1, 3]
            keep = 1 - np.clip((at[:, 1] - top + 0.03) / 0.1, 0, 1)
            for b in ['UpLeg', 'Leg', 'Foot', 'ToeBase']:
                gone = one[:, bone(side + b)] * (1 - keep)
                one[:, bone(side + b)] -= gone
                one[:, bone('Hips')] += gone
    w = near.copy()
    w.data = 1.0 / (w.data + 0.004)   # a far neighbour counts for less, and two spots a hair apart don't count double
    w = diags(1 / np.maximum(np.asarray(w.sum(1)).ravel(), 1e-9)) @ w
    for _ in range(SMOOTH):
        one = 0.5 * one + 0.5 * (w @ one)
    g.set_dense(one[spot])


def mirror(g, one, at, moved, middle):
    """The left side is tied as the right side is, and the left hand's joint goes where the right hand's is."""
    bone = g.names.index
    flip = [bone(n.replace('Left', '#').replace('Right', 'Left').replace('#', 'Right')) for n in g.names]
    right = np.flatnonzero(~moved & (at[:, 0] <= middle))
    left = np.flatnonzero(~moved & (at[:, 0] > middle))
    over = at[left] * [-1, 1, 1] + [2 * middle, 0, 0]
    _, k = cKDTree(at[right]).query(over)
    one[left] = one[right[k]][:, flip]
    # The joints: the right arm's, reflected.
    s = np.diag([-1.0, 1, 1, 1])
    across = np.eye(4)
    across[0, 3] = 2 * middle
    world = {n: np.linalg.inv(g.ibm[i].reshape(4, 4).T.astype(float)) for i, n in enumerate(g.names)}
    above = 'LeftArm'
    for n in ['LeftForeArm', 'LeftHand']:
        new = across @ s @ world[n.replace('Left', 'Right')] @ s
        if n == 'LeftForeArm':
            new[:3, 3] = world[n][:3, 3]
        world[n] = new
        g.ibm[bone(n)] = np.linalg.inv(new).T.reshape(16)
        local = np.linalg.inv(world[above]) @ new
        size = np.linalg.norm(local[:3, :3], axis=0)
        node = next(i for i, m in enumerate(g.j['nodes']) if m.get('name') == n)
        g.j['nodes'][node].update(translation=local[:3, 3].tolist(), rotation=quaternion(local[:3, :3] / size), scale=size.tolist())
        for c in g.j['animations'][0]['channels']:
            if c['target'] == {'node': node, 'path': 'translation'}:
                g.view(g.j['animations'][0]['samplers'][c['sampler']]['output'])[:] = local[:3, 3]
        above = n


def arm(g, one, at, side, elbow, hand, near):
    """The elbow and hand joints sat outside their arm (in a wing case, say): they go where the arm really is, and the skin within
    `near` and close to it goes on them. Run `mirror` first: it gives the rest of that side the good side's ties and turns."""
    bone = g.names.index
    top = joint(g, side + 'Arm')[:3, 3]
    place(g, {side + 'ForeArm': elbow, side + 'Hand': hand})
    ends = np.array([top, elbow, hand, 2 * np.array(hand) - elbow])
    far = []
    for a, b in zip(ends[:-1], ends[1:]):
        t = np.clip((at - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        far.append(np.linalg.norm(at - a - t[:, None] * (b - a), axis=1))
    far = np.array(far)
    mine = near(*at.T) & (far.min(0) < 0.14)
    one[mine] = 0
    for k, n in enumerate(['Arm', 'ForeArm', 'Hand']):
        one[mine & (far.argmin(0) == k), bone(side + n)] = 1
    # The model's own walk: this arm swings as the good one does, half a step later.
    clip = g.j['animations'][0]
    turns = {}
    for c in clip['channels']:
        if c['target']['path'] == 'rotation':
            turns[g.j['nodes'][c['target']['node']].get('name')] = g.view(clip['samplers'][c['sampler']]['output'])
    other = 'Right' if side == 'Left' else 'Left'
    for n in ['ForeArm', 'Hand']:
        rest = {m['name']: np.array(m.get('rotation', [0, 0, 0, 1]), float) for m in g.j['nodes'] if m.get('name') in (side + n, other + n)}
        good = np.array(turns[other + n], float)
        if len(good) != len(turns[side + n]):
            continue
        good = np.roll(good, len(good) // 2, 0)
        for i, q in enumerate(good):
            by = times(rest[other + n] * [-1, -1, -1, 1], q) * [1, -1, -1, 1]
            turns[side + n][i] = times(rest[side + n], by)


def times(a, b):
    return np.r_[a[3] * b[:3] + b[3] * a[:3] + np.cross(a[:3], b[:3]), a[3] * b[3] - a[:3] @ b[:3]]


def joint(g, n):
    return np.linalg.inv(g.ibm[g.names.index(n)].reshape(4, 4).T.astype(float))


def knee(g, side):
    """One knee was put far in front of the other, which holds that foot off the floor: it goes where the other one is, mirrored."""
    other = 'Left' if side == 'Right' else 'Right'
    off = (joint(g, other + 'Leg') - joint(g, other + 'UpLeg'))[:3, 3] * [-1, 1, 1]
    place(g, {side + 'Leg': joint(g, side + 'UpLeg')[:3, 3] + off})


def legs(g, one, at, near, hem, left, right):
    """One leg stands behind the other, and the skin of the two is mixed up: below `hem` each spot goes with the foot it is nearer to
    along the surface, and the ankle and toe joints go to the middle of the leg that is really theirs."""
    bone = g.names.index
    low = at[:, 1] < hem
    inside = diags(low.astype(float)) @ near @ diags(low.astype(float))
    inside.eliminate_zeros()
    far = [dijkstra(inside, indices=np.flatnonzero(f(*at.T)), min_only=True) for f in (left, right)]
    for side, mine in (('Left', low & (far[0] < far[1])), ('Right', low & (far[1] < far[0]))):
        ankle = joint(g, side + 'Foot')[1, 3]
        ring = mine & (abs(at[:, 1] - ankle) < 0.05)
        toes = mine & (at[:, 1] < 0.06)
        front = at[toes][np.argsort(at[toes][:, 2])[-max(4, toes.sum() // 4):]].mean(0)
        heel = at[ring].mean(0)
        print(side, 'leg', mine.sum(), 'spots, ankle', heel.round(3), 'toes', front.round(3))
        place(g, {side + 'Foot': np.r_[heel[0], ankle, heel[2]], side + 'ToeBase': (heel * [1, 0, 1] + front * 2) / 3})
        foot = np.clip((ankle + 0.03 - at[:, 1]) / 0.06, 0, 1)
        shin = np.clip((hem - at[:, 1]) / 0.06, 0, 1)   # into what it was, at the hem
        for v in np.flatnonzero(mine):
            one[v] *= 1 - shin[v]
            one[v, bone(side + 'Leg')] += shin[v] * (1 - foot[v])
            one[v, bone(side + 'Foot')] += shin[v] * foot[v]


def place(g, to):
    """Moves joints and nothing else: each keeps its turn, and the joints after it stay where they are."""
    world = {n: joint(g, n) for n in g.names}
    for n, spot in to.items():
        world[n][:3, 3] = spot
        g.ibm[g.names.index(n)] = np.linalg.inv(world[n]).T.reshape(16)
    nodes = g.j['nodes']
    for i, m in enumerate(nodes):
        for c in m.get('children', []):
            n = nodes[c].get('name')
            if n not in world or m.get('name') not in world or not (n in to or m['name'] in to):
                continue
            at = (np.linalg.inv(world[m['name']]) @ world[n])[:3, 3]
            nodes[c]['translation'] = at.tolist()
            for ch in g.j['animations'][0]['channels']:
                if ch['target'] == {'node': c, 'path': 'translation'}:
                    g.view(g.j['animations'][0]['samplers'][ch['sampler']]['output'])[:] = at


def quaternion(m):
    k = np.array([[m[0, 0] - m[1, 1] - m[2, 2], 0, 0, 0], [m[0, 1] + m[1, 0], m[1, 1] - m[0, 0] - m[2, 2], 0, 0],
                  [m[0, 2] + m[2, 0], m[1, 2] + m[2, 1], m[2, 2] - m[0, 0] - m[1, 1], 0],
                  [m[2, 1] - m[1, 2], m[0, 2] - m[2, 0], m[1, 0] - m[0, 1], m[0, 0] + m[1, 1] + m[2, 2]]])
    return np.linalg.eigh(k, 'L')[1][:, -1].tolist()


if __name__ == '__main__':
    for who in sys.argv[1:]:
        g = Glb('%s/%s/%s_live.glb' % (ROOT, who, who))
        rebind(g, FIX[who])
        g.save()
        print('rebound', who)
