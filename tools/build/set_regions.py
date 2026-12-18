#!/usr/bin/env python3
"""Writes the export presets' exclude_filter from release.json, so a build carries only what is open.

    python3 tools/build/set_regions.py [--check]

Run by tools/build/build.sh before exporting. --check only reports what it would write. The static part of the
filter (tools, docs, tests, the creature kit...) is BASE below; screens are excluded by region prefix or, where
release.json lists screen ids for a region, by every other screen of that prefix. How-to: docs/recipes/release.md.
"""
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
BASE = ("tools/*, docs/*, tests/*, assets/creatures/*, assets/screens/market_test/*, scenes/creature_lineup.tscn, "
        "scenes/market_crowd_test.tscn, scripts/creature_lineup.gd, scripts/market_crowd_test.gd, "
        "scenes/screens/index.tscn")
REGION_PREFIXES = {
    "prologue": ["m1_"],
    "wickwater": ["h1_"],
    "tidesend": ["r12_", "h2_"],
    "tendwell": ["r23_", "h3_"],
    "lowmere": ["r34_", "h4_"],
}
# Screens that sit outside every region and are never in a release build's way: nothing to do for them.


def screen_ids(prefix):
    return sorted(p.stem for p in (ROOT / "scenes/screens").glob(prefix + "*.tscn"))


def build_filter(regions):
    parts = [BASE]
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
    return ", ".join(parts)


def main():
    regions = json.loads((ROOT / "release.json").read_text())["regions"]
    new = build_filter(regions)
    path = ROOT / "export_presets.cfg"
    text = path.read_text()
    out, n = re.subn(r'exclude_filter="[^"]*"', lambda m: f'exclude_filter="{new}"', text)
    print(f"{n} presets; {len(new.split(', '))} exclude entries")
    if "--check" in sys.argv:
        return
    path.write_text(out)


main()
