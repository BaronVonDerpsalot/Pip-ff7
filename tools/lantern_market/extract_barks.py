#!/usr/bin/env python3
"""Pulls the market-relevant barks out of the Story Room export into data/lantern_market/barks.json
(first lines only), so the 3D district can speak them. Run by hand: python3 tools/lantern_market/extract_barks.py"""
import json, pathlib
root = pathlib.Path(__file__).resolve().parents[2]
data = json.load(open(root / "docs/story/data.json"))
WANT = [
    "bark_stall_berries", "bark_stall_carver", "bark_stall_cloth", "bark_stall_pots", "bark_stall_rope",
    "crowd_h1_market_hagglers", "crowd_h1_tub_watchers", "crowd_h1_squirrel_gossips", "crowd_h1_froglets",
    "crowd_h1_festival_helpers", "crowd_h1_bench_grumblers", "crowd_h1_sweethearts", "crowd_h1_light_watchers",
    "bark_courtyard_gossip_squirrel", "bark_festival_frog", "bark_festival_squirrel", "bark_festival_lamplighters",
    "bark_young_lamplighter", "bark_arch_squirrel", "bark_after_tidier_squirrel", "bark_washing_frog",
    "bark_sign_painter", "bark_lane_dusk_squirrel", "bark_boat_frog", "bark_tub_prodder",
]
out = {}
for s in data["scenes"]:
    if s["id"] in WANT:
        out[s["id"]] = {"at": s.get("at", ""), "lines": [l["text"] for l in s["lines"]][:6]}
missing = [w for w in WANT if w not in out]
assert not missing, missing
(root / "data/lantern_market/barks.json").write_text(json.dumps(out, indent=1, ensure_ascii=False) + "\n")
print("wrote", len(out), "barks")
