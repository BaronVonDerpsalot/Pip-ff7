"""Contact sheets and the summary table for the LoRA bake-off."""
import json, os, collections, numpy as np
from PIL import Image, ImageDraw
CFGS = ["none", "art", "ghibsky", "instantx", "gh1bli", "stack"]; SC = ["market_square", "old_willow", "toads_gate"]
OUT = "/mnt/project-files/segmentation-bench/lora-bench"; os.makedirs(OUT, exist_ok=True)
W, H = 520, 296
for cond in ("std", "stress"):
    for sc in SC:
        s = Image.new("RGB", (W * 3, (H + 16) * 2), "white")
        for i, c in enumerate(CFGS):
            f = f"lora/{sc}__{cond}__{c}.png"
            if not os.path.exists(f): continue
            x, y = (i % 3) * W, (i // 3) * (H + 16)
            s.paste(Image.open(f).convert("RGB").resize((W, H)), (x, y + 16)); ImageDraw.Draw(s).text((x + 4, y + 2), f"{sc} {cond} {c}", fill="black")
        s.save(f"{OUT}/sheet_{cond}_{sc}.png")
m = json.load(open("lora_metrics.json")); fl = json.load(open("lora_floor.json")) if os.path.exists("lora_floor.json") else {}
agg = collections.defaultdict(list)
for k, v in m.items():
    sc, cond, cfg = k.split("__"); row = dict(v); row.update(fl.get(k, {})); agg[(cond, cfg)].append(row)
lines = ["| Condition | LoRA | Sharp | Sat | Ghibli (CLIP) | Depth r | Floor IoU | Floor prec |", "|---|---|---|---|---|---|---|---|"]
for cond in ("std", "stress"):
    for c in CFGS:
        rs = agg.get((cond, c), [])
        if not rs: continue
        g = lambda key: ("%.2f" % np.mean([r[key] for r in rs if key in r])) if any(key in r for r in rs) else "-"
        lines.append(f"| {cond} | {c} | {np.mean([r['sharp'] for r in rs]):.0f} | {g('sat')} | {g('ghibli')} | {g('depthr')} | {g('iou')} | {g('prec')} |")
open("lora_table.md", "w").write("\n".join(lines) + "\n"); print("\n".join(lines))
