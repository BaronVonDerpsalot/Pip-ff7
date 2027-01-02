#!/usr/bin/env python3
"""Writes each export preset's exclude_filter from release.json, so a build carries only what is open.

    python3 tools/build/set_regions.py [--check]

Run by tools/build/build.sh before exporting. --check only reports what it would write. The Web preset leaves out
BASE and the painted screens of any region shut in `regions`. The Windows presets (export feature `christmas`) are
3D-first: they leave out every painted screen that release.json's `christmas` block doesn't list by id, bar the few
pictures in KEEP_ART, and the creatures, props and test scenes in the DROP lists. What is left out is named, never
what is kept, so a new villager or prop ships by itself. tools/build/check_build.py proves nothing needed is gone.
How-to: docs/recipes/release.md.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = ["tools/*", "docs/*", "tests/*", "scratch/*", "private/*", "*christine.ogv", "*christine_qr.*", "*christmas_present.*", "assets/screens/market_test/*", "scenes/creature_lineup.tscn",
        "scenes/market_crowd_test.tscn", "scripts/creature_lineup.gd", "scripts/market_crowd_test.gd",
        "scenes/screens/index.tscn"]
REGION_PREFIXES = {
    "prologue": ["m1_"],
    "wickwater": ["h1_"],
    "tidesend": ["r12_", "h2_"],
    "tendwell": ["r23_", "h3_"],
    "lowmere": ["r34_", "h4_"],
}

# Paintings the 3D game still shows, from screens it never opens (paths under assets/screens/).
KEEP_ART = [
    "marsh/marsh_willow_bg.jpg",          # title, credits, rhythm games
    "marsh_wide/marsh_wide_bg.jpg",       # platformer, fart flight
    "boardwalk/boardwalk_bg.jpg",         # lullaby
    "stream/stream_bg.jpg",               # frog choir
    "h1_hyp_pond_edge_night_01/h1_hyp_pond_edge_night_01_bg.jpg",  # lullaby
    "h1_bandstand_day_01/h1_bandstand_day_01_bg.jpg",  # tune the choir, keep the band awake
    "wick/market_square/bg.jpg",          # market square 3D's palette
    "h1_market_day_01/h1_market_day_01_bg.jpg",          # on the sweet shop's walls
    "h1_festival_dusk_01/h1_festival_dusk_01_bg.jpg",
    "h1_sq_reed_bed_day_01/h1_sq_reed_bed_day_01_bg.jpg",      # on the cat's walls
    "h1_lane_washing_dusk_01/h1_lane_washing_dusk_01_bg.jpg",
]
# Road fights are in the game (scenes/combat/turn_based.tscn); these foes aren't yet, nor are these trial looks and unused creatures.
DROP_CREATURES = ["baddies", "bog_organ_swirl", "fitchwell_cel", "foreman_cel", "grunt_green",
                  "grunt_pale", "grunt_purple", "murk_brute",
                  "murk_wraith_choir", "squirrel_cel_a", "the_clog",
                  "warden_club", "warden_whip", "warrior_shroom", "warrior_shroom_cel",
                  "minion_mouldling", "shroom_brute", "shroom_stalker", "shroom_jailer", "shroom_captain"]
# Folders and pictures no scene opens any more: early looks and the battles' backdrops (THE-306).
DROP_ART = ["assets/town3d_trellis/*",
            "assets/creatures/*/trial/*", "assets/creatures/*/repaint/*", "assets/combat/backdrops/*", "assets/tests/*",
            "assets/generated/the177_house_*", "assets/generated/the177_inn*", "assets/generated/the177_shop*",
            "assets/generated/the177_stall*", "assets/generated/the177_tower*"]
DROP_PROPS = ["acorn_trinket", "club", "cold_store_key", "factory_lever",
              "factory_valve", "ice_lolly", "king_staff", "murk_pot", "reed_clump", "sword", "twig",
              "whip"]
# Test and trial scenes that would open with pieces missing (the debug menu lists whatever scenes are in the build).
DROP_SCENES = ["scenes/combat/battle_lab.tscn", "scenes/combat/combat_spike.tscn", "scenes/creature_*", "scenes/market_crowd_*", "scenes/npc_*_test.tscn",
               "scenes/prop_fitting.tscn", "scenes/motion_overlay_test.tscn", "scenes/fluid_*test.tscn",
               "scenes/object_fx_test.tscn", "scenes/save_toad_test.tscn", "scenes/wick_tour.tscn",
               "scenes/wickwater_3d_free_houses.tscn", "scenes/overworld_*.tscn", "scenes/world_map_test.tscn"]


def screen_ids(prefix):
    return sorted(p.stem for p in (ROOT / "scenes/screens").glob(prefix + "*.tscn"))


def region_filter(regions):
    parts = list(BASE)
    for region, prefixes in REGION_PREFIXES.items():
        setting = regions.get(region, False)
        for prefix in prefixes:
            if setting is True:
                continue
            if setting is False:
                parts += [f"scenes/screens/{prefix}*", f"assets/screens/{prefix}*"]
            else:  # a list of screen ids: keep those, leave out the rest of the prefix
                for sid in screen_ids(prefix):
                    if sid not in setting:
                        parts += [f"scenes/screens/{sid}.tscn", f"assets/screens/{sid}/*"]
    # The ten checked Wickwater scenes live under scenes/screens/wick/ (THE-161): closed with Wickwater.
    if regions.get("wickwater", False) is False:
        parts += ["scenes/screens/wick/*", "assets/screens/wick/*"]
    return parts


def interiors():
    """The rooms the 3D districts' doors open onto: paintings named by `interior` in data/districts/."""
    ids = set()
    for path in (ROOT / "data/districts").glob("*.json"):
        ids |= set(re.findall(r'"interior": "([a-z0-9_]+)"', path.read_text(encoding="utf-8")))
    return [f"{i}/{i}_bg.jpg" for i in sorted(ids)]


def folder_filter(folder, keep, prefix=""):
    """Excludes for everything under assets/screens/<folder> except the kept files. An exclude beats an include in
    Godot, so the siblings of a kept file are left out by name."""
    out = []
    for p in sorted(folder.iterdir()):
        rel = prefix + p.name
        if p.is_dir():
            if any(k.startswith(rel + "/") for k in keep):
                out += folder_filter(p, keep, rel + "/")
            else:
                out.append(f"assets/screens/{rel}/*")
        elif p.suffix not in (".import", ".uid") and rel not in keep:
            out.append(f"assets/screens/{rel}")
    return out


def christmas_filter(regions):
    screens = [s for ids in regions.values() if isinstance(ids, list) for s in ids]
    keep = KEEP_ART + interiors()
    parts = [b for b in BASE if not b.startswith("assets/screens/") and b != "scenes/screens/index.tscn"]
    for p in sorted((ROOT / "scenes/screens").rglob("*.tscn")):
        rel = p.relative_to(ROOT).as_posix()
        if p.stem not in screens and not rel.startswith("scenes/screens/wick/"):
            parts.append(rel)
    parts.append("scenes/screens/wick/*")
    shots = ROOT / "assets/screens"
    parts += [e for e in folder_filter(shots, keep) if e.split("/")[2] not in screens]
    parts += [f"assets/creatures/{c}/*" for c in DROP_CREATURES]
    parts += [f"assets/creatures/props/{p}*" for p in DROP_PROPS]
    return parts + DROP_ART + DROP_SCENES


def main():
    release = json.loads((ROOT / "release.json").read_text(encoding="utf-8"))
    web = region_filter(release["regions"]) + ["local_music/*"]  # private sounds never go on the web
    christmas = christmas_filter(release["christmas"]["regions"])
    path = ROOT / "export_presets.cfg"
    out = []
    for block in re.split(r"(?=^\[preset\.\d+\]$)", path.read_text(encoding="utf-8"), flags=re.M):
        if "exclude_filter=" in block:
            parts = christmas if re.search(r'^custom_features=".*\bchristmas\b', block, re.M) else web
            if re.search(r'^custom_features=".*\bfirstplay\b', block, re.M):
                parts = BASE + ["data/review/*"]  # the first play of Tidesend: the whole game is in it (release.gd)
            elif re.search(r'^custom_features=".*\bgift\b', block, re.M):
                parts = parts + ["data/review/*"]  # the user's review list stays out of the gift
            block = re.sub(r'exclude_filter="[^"]*"', lambda m: f'exclude_filter="{", ".join(parts)}"', block)
            print(f'{re.search(r"^name=(.*)$", block, re.M).group(1)}: {len(parts)} exclude entries')
        out.append(block)
    if "--check" not in sys.argv:
        path.write_text("".join(out), encoding="utf-8")


main()
