#!/usr/bin/env python3
"""Does anything keep people, signatures and lettering out of a FLUX.1-dev painting? Paints the ext4 scenes (seed 101) three ways:
  base    the painter's recipe as it is
  words   the recipe plus an 'empty street, no people, no signature, no watermark, no lettering' tail
  tcfg    true CFG: KSampler cfg 2.5 with a real negative prompt (signature, watermark, text, people ...), about twice the time
usage: POD_URL=https://<id>-8188.proxy.runpod.net python3 guard_test.py <ext4 dir holding renders/> <out_dir> [variant ...]
Then run pod_detect.py and strip.py's counts on <out_dir> to compare (people px, signs, corner text)."""
import os, sys
RD, OUT = sys.argv[1:3]; VARS = sys.argv[3:] or ["base", "words", "tcfg"]
sys.argv = [sys.argv[0], RD, OUT]
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "segment", "bench"))
import sweep_paint as sp
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "segment", "bench"))
import importlib.util
src = open(os.path.join(os.path.dirname(sp.__file__), "ext4_paint.py")).read()
ns = {}; exec(src[src.index("HI = "):src.index("os.makedirs(OUT")], {"__builtins__": __builtins__}, ns)
SCENE = ns["SCENE"]
GUARD = ", empty street with no people, no signature, no watermark, no lettering, no writing"
NEG = "signature, watermark, text, lettering, writing, letters, people, person, figures, villagers, animals"
os.makedirs(OUT, exist_ok=True); up = {}
for sc, prompt in SCENE.items():
    if os.environ.get("SCENES") and sc not in os.environ["SCENES"].split(","): continue
    d = f"{RD}/renders/{sc}"
    up[sc] = (sp.upload(f"{d}/depth.png", f"gt_{sc}_depth.png"), sp.upload(f"{d}/edges.png", f"gt_{sc}_edges.png"))
    for v in VARS:
        dst = f"{OUT}/{sc}_{v}.png"
        if os.path.exists(dst) and os.path.getsize(dst) > 0: continue
        trig, loras = sp.lora("s60"); text = trig + prompt + sp.TAIL + (GUARD if v == "words" else "")
        w = sp.wf(text, up[sc][0], up[sc][1], 0.0, loras, f"pip/guard/{sc}_{v}", 101)
        if v == "tcfg":
            w["5"]["inputs"]["text"] = NEG; w["10"]["inputs"]["cfg"] = 2.5
        open(dst, "wb").write(sp.run(w)); print(sc, v, flush=True)
