#!/usr/bin/env python3
"""Write review-queue documents (one JSON file per painting, for db_write_files, collection queue/<id>) from check.py outputs.
usage: build_queue.py summary.json ids.txt chk_dir out_dir
ids.txt: lines "<code> <asset id>" for the uploaded assets: P<nn> painting, T<nn> thumb (nn = index in sorted <slug>_<variant> order), D<nn> blockout depth (nn = scene index).
Masks go in as data: URLs (the page re-uploads them as assets when the user saves); they stay under the 256 KiB document cap."""
import sys, os, json, base64, io
from PIL import Image
S = json.load(open(sys.argv[1])); IDS = dict(l.split() for l in open(sys.argv[2])); chk, out = sys.argv[3], sys.argv[4]; os.makedirs(out, exist_ok=True)
VARIANTS = {"depth": ("depth-only 0.7", "Blockout depth only (ControlNet 0.7, Ghibli LoRA): no colour start, so road surface patterns cannot show."),
            "on": ("colour start, cobbles ON", "Colour start image (denoise 0.9) with the road surface pattern drawn on the roads."),
            "off": ("colour start, cobbles OFF", "Colour start image (denoise 0.9), plain road colour (pattern off).")}
slugs = list(S); n = 0; sizes = {}
for si, slug in enumerate(slugs):
    for vi, v in enumerate(("depth", "on", "off")):
        i = si * 3 + vi; nm = f"{slug}_{v}"; rep = json.load(open(f"{chk}/{nm}/report.json")); bl = json.load(open(f"{chk}/{nm}/base_lines.json")); sm = json.load(open(f"{chk}/{nm}/summary.json"))
        objs, masks = [], {}
        for r in rep:
            if not r.get("object") or r.get("status") not in ("accepted", "flagged"): continue
            objs.append(dict(id=r["object"], name=r["object"].replace("_", " "), tags=["occluder", r["kind"]], flag=("" if r["status"] == "accepted" else r.get("why", "flagged"))))
            if r["status"] == "accepted":
                png = open(f"{chk}/{nm}/masks/{r['object']}.png", "rb").read(); b = bl[r["object"]]
                masks[r["object"]] = dict(url="data:image/png;base64," + base64.b64encode(png).decode(), groundY=b["groundY"], depth=b["depth"], areaPx=b["area_px"], feather=1, name=r["object"].replace("_", " "), tags=["occluder", r["kind"]])
        label, how = VARIANTS[v]
        note = (f"{how} Automatic check: {sm['accepted']} of {sm['objects']} objects accepted (green masks, ground line set from the mask's lowest pixels), "
                f"{sm['flagged']} flagged for a hand mask (reason on each object). Seed 303, blockout from the board's own camera and depth range.")
        doc = dict(title=f"{S[slug]['name']} ({label})", scene=S[slug]["name"], sceneId=S[slug]["id"], source="thread", status="pending", repaint=False, note=note,
                   painting=IDS[f"P{i:02d}"], thumb=IDS[f"T{i:02d}"], depth=IDS[f"D{si:02d}"], w=1344, h=768, created=1797446000000 + i, objects=objs, masks=masks)
        js = json.dumps(doc, separators=(",", ":")); sizes[nm] = len(js)
        open(f"{out}/wick-{slug.replace('_', '-')}-{v}.json", "w").write(js); n += 1
print(n, "docs; largest", max(sizes.items(), key=lambda kv: kv[1]))
