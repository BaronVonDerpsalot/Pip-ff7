"""Extended blockouts for every scene of a region (THE-161), the mk_ext4.py recipe applied to all scenes:
roads and kerbs run to 120 m, outer plane 1 cm lower, roads 25 cm, kerbs 5 cm, ground x3 for low cameras (they look over the rim;
Old Willow lost its high camera at x8) and x8 for the rest. Writes one spec file for all scenes (render.gd renders every spec in it)
and meta.json (name, env, cam, artPrompt, role counts) for the prompts and the checks.
usage: python3 mk_all.py <wick_specs.json from spec2board.js> <out_dir>"""
import collections, json, math, os, re, sys
END = 120.0
spec_f, out = sys.argv[1:3]; os.makedirs(out, exist_ok=True)
D = json.load(open(spec_f)); specs = []; meta = {}
def slug(s): return re.sub(r"[^a-z0-9]+", "_", s.lower().replace("'", "")).strip("_")
for v in D.values():
    if not v.get("spec"): print("no spec", v["name"]); continue
    sp = json.loads(json.dumps(v["spec"])); cam = v.get("cam") or {}
    # the board's own ground and roads, before the painting extensions: the game walks on these (check.py reads walk_boxes)
    sp["walk_boxes"] = json.loads(json.dumps([b for b in sp["boxes"] if b["role"] in ("ground", "path")]))   # a copy: the loop below edits the boxes in place
    mult = 3 if cam.get("h") == "low" or v.get("env") == "int" else 8
    for b in sp["boxes"]:
        u = (math.sin(math.radians(b["yaw"])), math.cos(math.radians(b["yaw"])))
        if b["role"] == "outer": b["y"] = -0.01; b["h"] = 0.06
        elif b["role"] == "ground": b["w"] *= mult; b["d"] *= mult
        elif b["role"] in ("path", "kerb") and b["shape"] == "box" and b["d"] >= 20:
            c = b["x"] * u[0] + b["z"] * u[1]; start = 0.0 if b["role"] == "path" else c - b["d"] / 2
            newc = (start + END) / 2; b["x"] += u[0] * (newc - c); b["z"] += u[1] * (newc - c); b["d"] = END - start
        if b["role"] == "path": b["h"] = 0.25
        if b["role"] == "kerb": b["h"] = 0.05; b["y"] = 0.31
    s = slug(v["name"]); sp["id"] = s; specs.append(sp)
    meta[s] = {"board_id": v["id"], "name": v["name"], "district": v.get("district"), "env": v.get("env"), "cam": cam, "mult": mult,
               "artPrompt": v.get("artPrompt"), "props": v.get("props"), "kind": sp.get("kind"),
               "exits": [e.get("toName") for e in sp.get("exits", [])], "roles": collections.Counter(b["role"] for b in sp["boxes"])}
json.dump({"specs": specs}, open(f"{out}/specs.json", "w"))
json.dump(meta, open(f"{out}/meta.json", "w"), indent=1)
print(len(specs), "scenes")
