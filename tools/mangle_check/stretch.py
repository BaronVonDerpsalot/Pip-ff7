"""Which characters come apart, in which clips and at which bones. Skins each pose dump_poses.gd wrote and measures how far
every edge of the mesh is pulled, against its length at rest: python3 tools/mangle_check/stretch.py /tmp/m/poses"""
import json, glob, os, sys, collections
import numpy as np
from glb import Glb

ROOT = os.path.join(os.path.dirname(__file__), '../../assets/creatures')
print('%-16s %6s %6s %6s  worst clips (share of long pulls), bones pulling apart' % ('who', 'cracks', 'bad', 'own'))
for p in sorted(glob.glob(sys.argv[1] + '/*.json')):
    who = os.path.basename(p)[:-5]
    d = json.load(open(p))
    g = Glb('%s/%s/%s_live.glb' % (ROOT, who, who))
    w = g.dense()
    order = [d['bones'].index(n) for n in g.names]
    ibm = g.ibm.reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    ph = np.c_[g.pos, np.ones(len(g.pos))]
    tall = np.ptp(g.pos[:, 1])
    spot = g.weld()
    e = np.unique(np.sort(np.r_[g.tri[:, :2], g.tri[:, 1:], g.tri[:, ::2]], 1), axis=0)
    rest = np.linalg.norm(g.pos[e[:, 0]] - g.pos[e[:, 1]], axis=1) / tall
    first = np.zeros(spot.max() + 1, int)
    first[spot] = np.arange(len(spot))
    cracks = (np.abs(w - w[first[spot]]).sum(1) > 0.02).sum()
    main = np.array(g.names)[w.argmax(1)]
    score, pairs = {}, collections.Counter()
    for clip, frames in d['poses'].items():
        n = 0
        for f in frames:
            m = np.tile(np.eye(4), (len(order), 1, 1))
            m[:, :3] = np.array(f)[order].reshape(-1, 3, 4)
            q = np.einsum('vb,bij,vj->vi', w, m @ ibm, ph, optimize=True)[:, :3]
            q /= 1.0 if np.ptp(q[:, 1]) < 5 * tall else 100.0
            now = np.linalg.norm(q[e[:, 0]] - q[e[:, 1]], axis=1) / tall
            bad = (now - rest) > 0.05
            n += bad.sum()
            for a, b in main[e[bad]]:
                pairs[tuple(sorted((a, b)))] += 1
        score[clip] = n / len(frames)
    worst = sorted(score.items(), key=lambda s: -s[1])[:4]
    print('%-16s %6d %6.0f %6.0f  %s | %s' % (who, cracks, np.mean(list(score.values())), score.get('own', 0),
        ' '.join('%s:%.0f' % s for s in worst), ' '.join('%s-%s:%d' % (*k, v) for k, v in pairs.most_common(4))))
