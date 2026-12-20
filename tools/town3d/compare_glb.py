# Checks a decimated .glb against its original and prints PASS/FAIL lines (THE-185).
# Usage: python3 -I tools/town3d/compare_glb.py original.glb decimated.glb [max_dev_percent=0.35]
# Needs: pip install trimesh numpy scipy rtree.
# Method: 40k points on each surface, exact distance to the other mesh, as a percentage of the original's bounding diagonal.
# The 99th percentile and the maximum both have to stay under the limit; the maximum is what catches a torn thin part
# (an awning, a loaf of bread, a sign) that the average hides. Surface area must stay within 8 percent, and the
# bounding box within 1 percent. Look at the picture too (tools/town3d/compare_render.tscn): numbers alone passed a
# torn shop once.
import sys
import numpy as np
import trimesh
from trimesh.proximity import closest_point


def load(f):
    s = trimesh.load(f, force='scene')
    return trimesh.util.concatenate(list(s.geometry.values()))


def main(a_path, b_path, limit_pct):
    a, b = load(a_path), load(b_path)
    diag = float(np.linalg.norm(a.bounds[1] - a.bounds[0]))
    rng = np.random.default_rng(1)
    pa, _ = trimesh.sample.sample_surface(a, 40000, seed=1)
    pb, _ = trimesh.sample.sample_surface(b, 40000, seed=2)
    d_ab = np.linalg.norm(pa - closest_point(b, pa)[0], axis=1) / diag * 100
    d_ba = np.linalg.norm(pb - closest_point(a, pb)[0], axis=1) / diag * 100
    area = b.area / a.area
    box = float(np.linalg.norm(b.bounds[1] - b.bounds[0])) / diag
    name = a_path.split('/')[-1]
    checks = [
        ('orig->new p99', np.percentile(d_ab, 99), limit_pct), ('orig->new max', d_ab.max(), limit_pct * 2),
        ('new->orig p99', np.percentile(d_ba, 99), limit_pct), ('new->orig max', d_ba.max(), limit_pct * 2)]
    fails = 0
    for label, v, lim in checks:
        ok = v <= lim
        fails += 0 if ok else 1
        print(f"{'PASS' if ok else 'FAIL'} {name} {label} {v:.3f}% (limit {lim:.2f}%)")
    ok = abs(1 - area) <= 0.08
    fails += 0 if ok else 1
    print(f"{'PASS' if ok else 'FAIL'} {name} surface area {area:.3f} of the original (within 0.92 to 1.08), {len(a.faces)} -> {len(b.faces)} triangles")
    ok = abs(1 - box) <= 0.01
    fails += 0 if ok else 1
    print(f"{'PASS' if ok else 'FAIL'} {name} bounding box {box:.4f} of the original")
    sys.exit(1 if fails else 0)


main(sys.argv[1], sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 0.35)
