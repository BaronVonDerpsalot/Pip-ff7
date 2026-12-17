"""LoRA bake-off: same seed, blockouts and guides, different style LoRAs (and none, and a stack).
usage: POD_URL=... python3 stage_lora.py [config ...]     paintings go to lora/<scene>__<cond>__<config>.png"""
import os, sys, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roadlib import *
R = "/home/user/rt/renders"; OUT = "/home/user/rt/lora"; os.makedirs(OUT, exist_ok=True)
SCENE = {
 "market_square": "a busy square ringed by curtained market stalls round a small fountain, paved roads leading off between the stalls like spokes of a wheel, timber houses with red tiled roofs, wooden barrels and crates, lamp posts",
 "old_willow": "a huge old weeping willow tree with long hanging fronds at the edge of a lawn, benches in its shade, bushes and rocks, a paved path across the lawn",
 "toads_gate": "a firmly shut garden gate fills the frame between two tall timber cottages with red tiled roofs and a low hedge, a hand-painted wooden sign hung crooked on it, wooden fences, bushes, a paved stone path leading to the gate"}
SHOT = {"market_square": "High-angle wide shot looking down from above, three-quarter overhead view: ",
        "old_willow": "High-angle wide shot looking down from above, three-quarter overhead view: ",
        "toads_gate": "Close shot at slightly raised eye level, looking straight ahead: "}
SID = {"market_square": "sd56f9v", "old_willow": "sr1epnq", "toads_gate": "s15wp4k"}
TAIL = "modern Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours, bright daylight, midday sun high overhead, clear blue sky, soft short shadows"
# config: (trigger phrase, [(lora file, strength)])
CFG = {"none": ("", []),
       "art": ("Ghibli Art", [("Ghibli-Art.safetensors", 1.0)]),
       "ghibsky": ("GHIBSKY style painting", [("ghibsky_v2.safetensors", 1.0)]),
       "instantx": ("ghibli style", [("ghibli_style_instantx.safetensors", 1.0)]),
       "gh1bli": ("in the style of gh1bli", [("gh1bli-style.safetensors", 1.0)]),
       "stack": ("Ghibli Art, GHIBSKY style painting", [("Ghibli-Art.safetensors", 0.6), ("ghibsky_v2.safetensors", 0.6)])}
# condition: blockout tag per scene, depth strength, edge strength, end percent
COND = {"std": ({"market_square": "xraised", "old_willow": "z3r", "toads_gate": "xraised"}, 0.7, 0.0, 0.6),
        "stress": ({"market_square": "flat", "old_willow": "flat", "toads_gate": "flat"}, 0.7, 0.45, 1.0)}

def wf(text, depth, edges, s, es, end, seed, loras, prefix):
    w = paint_wf(text, depth, edges, dict(strength=s, edges=es, end=end, seed=seed), prefix)
    # swap the single LoRA node for a chain (empty chain = Ghibli-Art at strength 0, which does nothing)
    chain = loras or [("Ghibli-Art.safetensors", 0.0)]
    m, c = ["1", 0], ["1", 1]
    for i, (f, st) in enumerate(chain):
        nid = "2" if i == len(chain) - 1 else f"2_{i}"
        w[nid] = {"class_type": "LoraLoader", "inputs": {"model": m, "clip": c, "lora_name": f, "strength_model": st, "strength_clip": st}}
        m, c = [nid, 0], [nid, 1]
    return w

if __name__ == "__main__":
    only = sys.argv[1:]; up = {}
    for cond, (bo, s, es, end) in COND.items():
        for sc in SCENE:
            for cn, (trig, loras) in CFG.items():
                if only and cn not in only: continue
                dst = f"{OUT}/{sc}__{cond}__{cn}.png"
                if os.path.exists(dst): continue
                d = f"{R}/{sc}_{bo[sc]}/{SID[sc]}"
                for f in ("depth", "edges"):
                    k = (sc, bo[sc], f)
                    if k not in up: up[k] = upload(f"{d}/{f}.png", f"lb_{sc}_{bo[sc]}_{f}.png")
                text = (trig + ", " if trig else "") + SHOT[sc] + SCENE[sc] + ". " + TAIL
                t0 = time.time()
                run(wf(text, up[(sc, bo[sc], "depth")], up[(sc, bo[sc], "edges")], s, es, end, 101, loras, f"pip/lorabench/{sc}__{cond}__{cn}"))[0].save(dst)
                print(sc, cond, cn, "%.0fs" % (time.time() - t0), flush=True)
