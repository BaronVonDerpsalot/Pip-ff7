import os, json, subprocess, sys
S = json.load(open('summary.json'))
for f in sorted(os.listdir('paint')):
    nm = f[:-4]; slug = nm.rsplit('_', 1)[0]
    if not os.path.exists(f'sam/{nm}.sam.npz') or os.path.exists(f'chk/{nm}/summary.json'): continue
    sid = S[slug]['id']
    r = subprocess.run(['python3', '/home/user/Pip-ff7/tools/blockout/paint_test/check.py', f'specs/{slug}_on.json', f'renders/{slug}_on/{sid}', f'paint/{nm}.png', f'sam/{nm}.da.png', f'sam/{nm}.sam.npz', f'chk/{nm}'], capture_output=True, text=True)
    open(f'chk/{nm}.log', 'w').write(r.stdout + r.stderr); print(nm, r.stdout.splitlines()[0] if r.stdout else r.stderr[-300:])
