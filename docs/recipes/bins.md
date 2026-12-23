# Searchable rubbish bins

An in-joke that has to ship: Pip hates searching bins, the player (a hoarder) can't resist. Code: `scripts/bin_search.gd` (`BinSearch`). Words: `lines/bins.txt`. Items: `lines/menu.cfg` (`old_boot` and the other junk).

## Rules
- A bin searches once (flag `bin:<x>_<z>`, from where it stands). The count is `bins_searched`; all of it is in GameState flags, so saves keep it.
- First bin ever: Pip grumbles (`bin_first`) but it holds 2 bog mint and 25 pebbles, so bin raiding is justified.
- Every bin after gives one junk item (`BinSearch.JUNK`, picked from the bin's id), with a `bin_find_<item>` line.
- Every 5 to 10 searched bins (`GAP_MIN`, `GAP_MAX`, picked by the count) Pip complains: `bin_grumble_1` to `_5`, more exasperated each time; the fifth repeats.
- Some bins are taken: after 2, 4, 6, 9, 12 and 15 searched bins the next one has Dustin in it (`scripts/bin_dweller.gd`, `lines/dustin.txt`). A visit isn't a search and doesn't count as one. The sixth bin becomes Pip's own.

## Placing bins
- A placement `{"t": "bin", "at": [x, z], "yaw": 0}` in a square's `place` list (hand files) or in `extra."<District>:c".place`. The builder draws Kenney's `trashcan.glb` (CC0, `assets/fancy_world/furniture`), adds a small blocker and makes it a story spot with the id `bin:<id>`; Talk goes through `Story3D.talk`, which hands bin ids to `BinSearch`. `tools/district3d/scratch/add_bins.py` made the first 31; run `layout.py` after any change.
- A bin too near a stall or a person loses the Talk to them. The Wickwater `--story` probe checks every bin: built, clear talking spot, and the nearest thing to talk to from it.

## Check
- `godot --headless --path . res://tests/run_tests.tscn -- only=bins` (first useful, later naff, tiers escalate, once each, save and load, placements).
- `godot --headless --fixed-fps 30 --path . res://tools/dustin_probe/probe.tscn` plays all six visits and Pip's own bin.
- `godot --headless --path . res://scenes/wickwater_3d.tscn -- --story` searches twelve real bins by walking up and pressing Talk.
