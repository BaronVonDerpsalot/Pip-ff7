#!/usr/bin/env python3
"""Round-four jobs for paint.py (inpaint, Kontext, extra guides, named objects). usage: jobs4.py out_jobs.json  (paths are the session's /tmp dirs)"""
import json, sys, numpy as np
from PIL import Image
G = '/tmp/sv7/'; B = '/tmp/sv4/p/cl_gap.png'; R = '/tmp/sv4/r/'
t = np.maximum(np.array(Image.open(G + 'm/cl_gap_canopy.png')), np.array(Image.open(G + 'm/cl_gap_trunk.png')))
Image.fromarray(t).save(G + 'm/tree.png')
for v in ('cl_gap', 'cl_stall', 'cl_side'):
    Image.open(R + f'{v}/color.png').convert('L').convert('RGB').save(G + f'{v}_grey.png')
cam = "a busy village market square seen from a close camera slightly above eye level, a stone fountain in the centre of a round cobbled plaza, "
tree = "a large leafy green tree with a thick brown trunk in the left foreground, stacked wooden barrels and crates beside it, "
rest = "market stalls with red and white striped awnings in the distance, iron lamp posts, cobbled lanes leading away between cottages"
def g(**k):
    d = dict(strength=0.45, end=0.6, edges=0.5, seed=7); d.update(k); return d
jobs = [g(name="r4_inp_tree", scene="cl_gap", inpaint=True, base=B, mask=G + "m/tree.png", prompt="a large leafy green oak tree with a thick brown trunk and a round full crown of green leaves, in a village market square"),
        g(name="r4_inp_barrels", scene="cl_gap", inpaint=True, base=B, mask=G + "m/cl_gap_barrel.png", prompt="a stack of old wooden barrels with iron hoops, in a village market square")]
K = "Keep the layout and all objects exactly the same."
for n, p in (("tree", "Turn the large red and white striped banner on the left into a large leafy green tree with a brown trunk. Keep everything else exactly the same."),
             ("snow", "Add gentle falling snow and a layer of snow on the roofs, ground and market stalls, overcast winter light. " + K),
             ("night", "Change the time of day to night with a deep blue sky, moonlight, and warm glowing lamps. " + K)):
    jobs.append(dict(name="r4_kon_" + n, kontext=True, base=B, seed=7, prompt=p, suffix=False))
for nm, sc, ex in (("gap_grey", "cl_gap", ["grey"]), ("gap_id", "cl_gap", ["id"]), ("gap_both", "cl_gap", ["grey", "id"]), ("stall_id", "cl_stall", ["id"]), ("side_id", "cl_side", ["id"])):
    e = [dict(img=G + f"{sc}_grey.png", strength=0.3) if x == "grey" else dict(img=R + f"{sc}/id.png", strength=0.3) for x in ex]
    jobs.append(g(name="r4_x_" + nm, scene=sc, extra=e, prompt=cam + tree + rest, ref="/tmp/sv3/p/ms_a.png", ref_strength=0.4))
for sc in ("ms_a", "ms_b", "ms_c"):
    jobs.append(g(name="r4_named_" + sc, scene=sc, ref="/tmp/sv3/p/ms_a.png", ref_strength=0.4, prompt="a busy village market square, a stone fountain in the centre of a round cobbled plaza, a large leafy green tree with a brown trunk and stacked wooden barrels beside it, six market stalls with red and white striped awnings, iron lamp posts, cobbled lanes leading away between cottages"))
json.dump(jobs, open(sys.argv[1], 'w')); print(len(jobs))
