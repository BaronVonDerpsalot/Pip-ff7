# A new town on the shared builder (THE-344)

Read with `scene-builder-3d.md` (the layout, heights, lakes) when a new region needs its own walkable town.
**Never copy `wickwater_3d.gd`.** If the builder can't do something, add it to the builder.

## What is whose
| File | Holds |
|---|---|
| `scripts/district_3d.gd` | Builds squares and streets from a layout, streams them, walks Pip. No town's facts. |
| `scripts/town_3d.gd` | What any town has going on: steam and smoke, wildlife, night, lake lanterns, water, place sounds, grass, jetties. Also `--check`. |
| `scripts/towns/town_kit.gd` | What a town brings besides its map: houses, named places' houses, remarks. |
| `scripts/towns/wickwater_kit.gd`, `scripts/wickwater_3d.gd` | Wickwater's kit, set pieces and probes. |

## Steps for a new town
1. Map: a board spec and a hand file (`tools/district3d/`), then `layout.py` writes `data/districts/<town>.json`.
2. Kit: `scripts/towns/<town>_kit.gd` extends `TownKit`. Set `id`, `houses` (at least 12 if its district looks use
   Wickwater's numbers; otherwise the numbers wrap round), `barks_path`, `stall_barks`, `street_crowd`. Set the rest only if wanted.
3. Scene: `scripts/<town>_3d.gd` extends `town_3d.gd`; `_setup` sets `layout_path`, `town_kit` and `open_walk = true`.
   Its own set pieces go in `_attach_set_pieces`, its own sounds in `_sound_spots`.
4. `godot --headless --fixed-fps 60 --path . res://scenes/<town>_3d.tscn -- --check` must say PASS.

The smallest working one is `tools/town_probe/second_town.gd` with its `.json`.

## Data kept in shared files, keyed so towns don't mix
- **Square ids must be unique across all towns** (give each district new letters). Routines, villagers, pokes, extra props and
  landmarks are all found by square id.
- District looks: add a row per new district name in `scripts/district_look.gd`. Its map colour: `TINTS` in `world_map_view.gd`.
- Props and pokes by square: `NewModels.EXTRAS`, `Pokes.PLACES`, `TownLandmarks`.
- Story: `lines/story_3d.txt`. A `== trigger`, `carry` or `race` block is Wickwater's unless it says `town: <id>`.
- Wiring outside the town: the way in and out, `release.gd`, the title (`title_world.gd`), the debug menu's places.

## Changing the builder without changing a town
Take two fingerprints before the change and one after, then compare:
`godot --headless --fixed-fps 60 --path . res://tools/town_probe/fingerprint.tscn -- --out=<file>` (about 25 s), then
`python3 tools/town_probe/compare.py before1.txt before2.txt after.txt`. It lists what moved, went or appeared.
