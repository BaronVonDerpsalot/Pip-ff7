#!/usr/bin/env python3
"""Run check.py over every painting that has SAM output. Run from the work dir that holds summary.json, specs/ and renders/.
usage: run_checks.py [paint_dir sam_dir chk_dir]   (defaults paint sam chk)"""
import os, json, subprocess, sys
pd, sd, cd = (sys.argv[1:4] + ["paint", "sam", "chk"][len(sys.argv) - 1:])[:3] if len(sys.argv) > 3 else ("paint", "sam", "chk")
S = json.load(open('summary.json'))
for f in sorted(os.listdir(pd)):
    nm = f[:-4]; slug = nm.rsplit('_', 1)[0]
    if not os.path.exists(f'{sd}/{nm}.sam.npz') or os.path.exists(f'{cd}/{nm}/summary.json'): continue
    sid = S[slug]['id']
    r = subprocess.run(['python3', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'check.py'), f'specs/{slug}_on.json', f'renders/{slug}_on/{sid}', f'{pd}/{nm}.png', f'{sd}/{nm}.da.png', f'{sd}/{nm}.sam.npz', f'{cd}/{nm}'], capture_output=True, text=True)
    os.makedirs(cd, exist_ok=True); open(f'{cd}/{nm}.log', 'w').write(r.stdout + r.stderr); print(nm, r.stdout.splitlines()[0] if r.stdout else r.stderr[-300:])
