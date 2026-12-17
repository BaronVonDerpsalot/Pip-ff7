#!/usr/bin/env python3
"""Queue documents for the midday repaint (depth-only, variant 'noon'), with the Godot probe result in the note.
usage: build_queue_noon.py summary.json ids_noon.txt chk_dir out_dir depth_ids.txt
ids_noon.txt: "N<nn> <asset id>" painting and "M<nn> <asset id>" thumb, nn = index in sorted <slug>_noon order; depth_ids.txt: the D<nn> lines of build_queue.py's ids.txt."""
import sys, os, json, base64
S = json.load(open(sys.argv[1])); IDS = dict(l.split() for l in open(sys.argv[2])); chk, out = sys.argv[3], sys.argv[4]; IDS.update(dict(l.split() for l in open(sys.argv[5])))
os.makedirs(out, exist_ok=True); slugs = list(S)
names = sorted(f"{s}_noon" for s in slugs)
for i, nm in enumerate(names):
    slug = nm[:-5]; si = slugs.index(slug)
    rep = json.load(open(f"{chk}/{nm}/report.json")); bl = json.load(open(f"{chk}/{nm}/base_lines.json")); sm = json.load(open(f"{chk}/{nm}/summary.json"))
    pr = f"{chk}/{nm}/probe.json"; probe = json.load(open(pr)) if os.path.exists(pr) else []
    behind = [p["hidden_share"] for p in probe if p["type"] == "behind"]; front = [p["hidden_share"] for p in probe if p["type"] == "front"]
    objs, masks = [], {}
    for r in rep:
        if not r.get("object") or r.get("status") not in ("accepted", "flagged"): continue
        objs.append(dict(id=r["object"], name=r["object"].replace("_", " "), tags=["occluder", r["kind"]], flag=("" if r["status"] == "accepted" else r.get("why", "flagged"))))
        if r["status"] == "accepted":
            png = open(f"{chk}/{nm}/masks/{r['object']}.png", "rb").read(); b = bl[r["object"]]
            masks[r["object"]] = dict(url="data:image/png;base64," + base64.b64encode(png).decode(), groundY=b["groundY"], depth=b["depth"], areaPx=b["area_px"], feather=1, name=r["object"].replace("_", " "), tags=["occluder", r["kind"]])
    note = (f"Midday repaint: blockout depth only (ControlNet 0.7, Ghibli LoRA), no lantern or glow words, 'midday sun, clear blue sky'. Automatic check: {sm['accepted']} of {sm['objects']} objects accepted (green masks), {sm['flagged']} flagged for a hand mask. "
            + (f"Godot probe: Pip behind accepted shapes {len(behind)} spots, mean hidden {sum(behind)/max(1,len(behind)):.0%}; in front of them {len(front)} spots, mean hidden {sum(front)/max(1,len(front)):.0%}." if probe else "No accepted shapes, so no probe."))
    doc = dict(title=f"{S[slug]['name']} (midday, depth-only)", scene=S[slug]["name"], sceneId=S[slug]["id"], source="thread", status="pending", repaint=False, note=note,
               painting=IDS[f"N{i:02d}"], thumb=IDS[f"M{i:02d}"], depth=IDS[f"D{si:02d}"], w=1344, h=768, created=1797448000000 + i, objects=objs, masks=masks)
    js = json.dumps(doc, separators=(",", ":")); open(f"{out}/wick-{slug.replace('_', '-')}-noon.json", "w").write(js); print(nm, len(js))
