#!/usr/bin/env python3
"""Pulls Wickwater's barks out of the Story Room export into data/lantern_market/barks.json (first lines only), so the
3D districts can speak them: the Lantern Market's own, and the other districts' pools (tools/district3d/wickwater_hand.json
"crowds"). Run by hand: python3 tools/lantern_market/extract_barks.py"""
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
    # the other Wickwater districts (THE-165)
    "crowd_h1_pond_tiptoers", "bark_courtyard_tiptoe_toad", "bark_courtyard_dusk_frog", "bark_gate_greeter",
    "bark_old_glimmerwick", "bark_lamplighter_frog_log", "crowd_h1_off_duty_lamplighters", "bark_deaconess_mopp",
    "crowd_h1_band_fans", "bark_band_drum", "bark_band_pipes", "bark_band_strings", "bark_band_festival", "bark_barrow_commentator",
    "bark_game_lilypads", "bark_game_nutshells", "bark_game_ringtoss", "bark_after_tidier_frog",
    "bark_tree_committee_squirrel", "bark_signpost_toad", "bark_tansy_quickbough",
    "bark_frog_neighbour", "bark_dowager_greeb", "bark_net_toad", "bark_lily_rows_fairy", "bark_boardwalk_lamplighter",
    "bark_old_hob", "bark_fork_toad", "bark_brother_mulch",
    "crowd_h1_festival_visitors", "bark_festival_gate_watch",
]
# Lines the game has moved on from since the export (THE-274): bark id -> {line number: new text}.
CHANGED = {
    "bark_barrow_commentator": {
        3: "Forty pebbles and a cheer, that's the prize. Committee couldn't agree on a bigger one, so the rest of the prize is us.",
    },
}
# Barks made from another, for a `== bark_swap` in lines/story_3d.txt: new id -> (the bark it starts from, its new lines
# from line 2 on).
AFTER = {
    "bark_washing_frog_after": ("bark_washing_frog", [
        "Her Moistness down the end has got all three back out of the reeds. I said they'd turn up. Tadpoles always turn up.",
        "Not one of them in the water butt, mind. I'd looked.",
    ]),
}
# Barks written for the game itself, not in the export: Monarch's Rec (THE-301).
OWN = {
    "bark_rec_frog": {
        "at": "a thin frog playing ping pong in the mud",
        "lines": [
            "I've lost four balls today. They're not gone. They're resting.",
            "I had longer legs when we started this game.",
            "My serve's coming along. My left boot isn't."
        ]
    },
    "bark_rec_keeper": {
        "at": "the hedgehog who looks after Monarch's Rec",
        "lines": [
            "Monarch's Rec. The monarch came once. We never found the other slipper.",
            "There's grass under there. I've seen drawings.",
            "The far table's free. Mind the deep end.",
            "I rake it every morning. It closes up behind the rake."
        ]
    },
    "bark_rec_otter": {
        "at": "an otter playing ping pong in the mud",
        "lines": [
            "Eleven nil. Or nil eleven. The scoreboard sank.",
            "You don't need to be good. You need to be quick, before your feet go.",
            "Best surface in Wickwater. Nobody's ever slipped. Nobody's ever moved.",
            "If you find a ball in there, it's ours. If you find a shoe, also ours."
        ]
    },
    "bark_rec_watcher": {
        "at": "somebody watching the ping pong from the edge",
        "lines": [
            "I'm not playing. I'm just stuck.",
            "It was a dry summer, the year they put the tables in.",
            "Best of three, they said. That was Tuesday."
        ]
    }
}
raise SystemExit("barks.json is kept by hand now (docs/recipes/npc-routines.md, 'What passers-by say'): this would write over it.")
out = {}
for s in data["scenes"]:
    if s["id"] in WANT:
        out[s["id"]] = {"at": s.get("at", ""), "lines": [l["text"] for l in s["lines"]][:6]}
for bark, lines in CHANGED.items():
    for n, text in lines.items():
        out[bark]["lines"][n] = text
for bark, (start, lines) in AFTER.items():
    out[bark] = {"at": out[start]["at"], "lines": out[start]["lines"][:2] + lines}
out.update(OWN)
missing = [w for w in WANT if w not in out]
assert not missing, missing
(root / "data/lantern_market/barks.json").write_text(json.dumps(out, indent=1, ensure_ascii=False) + "\n")
print("wrote", len(out), "barks")
