#!/usr/bin/env python3
"""Paint a view with new seeds until SAM 3 finds the blockout's props where the blockout put them.
usage: reroll.py pod_url guides_dir out_dir specs.json cams.json view "<prompt>" "<sam prompt>" role seed1,seed2,... [extra job json]
Each seed: paint.py job (strength 0.4, end 0.6, edges 0.4 unless the extra json overrides), then SAM count
(projected spots with a SAM mask == blockout count in frame). Stops at the first match and copies it to out_dir/<view>.png;
otherwise keeps the best. Prints one line per try."""
import json, sys, os, subprocess, shutil
import numpy as np
here = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, here)
import sam_count
from count_stalls import proj
url, gd, out, specs, cams, view, prompt, sprompt, role, seeds = sys.argv[1:11]
extra = json.loads(sys.argv[11]) if len(sys.argv) > 11 else {}
spec = {s["id"]: s for s in json.load(open(specs))["specs"]}[view]; cam = json.load(open(cams))[view]
pts = [proj(cam, [b["x"], 1.2, b["z"]]) for b in spec["boxes"] if b["role"] == role]
pts = [p for p in pts if 0 <= p[0] < 1344 and 0 <= p[1] < 768]
os.makedirs(out, exist_ok=True); best = (-1, None)
for sd in seeds.split(","):
    name = f"{view}_s{sd}"
    job = {"name": name, "scene": view, "strength": 0.4, "end": 0.6, "edges": 0.4, "seed": int(sd), "prompt": prompt, **extra}
    jf = f"{out}/{name}.job.json"; json.dump([job], open(jf, "w"))
    subprocess.run([sys.executable, os.path.join(here, "paint.py"), url, gd, out, jf], check=True, capture_output=True)
    m = sam_count.mask(url, f"{out}/{name}.png", sprompt, name)
    hits = 0
    for x, y, z in pts:
        r = int(max(30, 2400 / z)); hits += bool(m[int(max(0, y - r)):int(min(768, y + r)), int(max(0, x - r)):int(min(1344, x + r))].sum() > 150)
    print(f"{view} seed {sd}: {hits}/{len(pts)} projected spots have a SAM {sprompt!r} mask", flush=True)
    if hits > best[0]: best = (hits, name)
    if hits == len(pts): break
shutil.copy(f"{out}/{best[1]}.png", f"{out}/{view}.png"); print("kept", best[1], f"({best[0]}/{len(pts)})")
