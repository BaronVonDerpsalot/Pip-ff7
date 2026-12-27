# Recipe: the Jammed Gate quest and Get the Washing In

The Divide's main quest (THE-368), out of `docs/plans/divide-story.md`. Later Tidesend districts can copy its shape.

## What is where
- `scripts/towns/divide_quest.gd`: how far Pip has got, the levers, the handle in the mud, the wet footprints, the words at the top of the
  screen (`next_step`), every quest scene, and `check()`. It keeps itself in `user://divide_quest.json`, with who has said what, until the
  story reaches The Divide; then it belongs in GameState and `lines/quests.txt`.
- `scripts/towns/washing_game.gd`: the minigame, played on the tenement itself. Decks and stairs come from the building's own `trail`.
- `scripts/towns/divide_folk.gd`: which talk comes next (`next_for`) and the choices on them (`_asks`). `LATER` lists talks only the quest plays.
- `scripts/towns/the_divide.gd`: the hooks: `_near`, `_ride`, `set_tide`, `_tide_level`, `murk_blows_off`, `light_up`, `_as_he_left_it`.

## Who sets the tide
- The levers and the race, nobody else. While the quest needs the water somewhere (`DivideQuest.tide()`), `set_tide` sends it there whatever
  a race's winner wanted; race day itself (`folk.away`) is let through.
- While the gate is jammed the middle tide sits at `STUCK`, so the west bank is mud and the east is wet.
- `_water_goes` starts from a level where there is something to see, so a race can't have done the lever's work already.

## Check it
`godot --headless --fixed-fps 60 --path . res://scenes/grey/the_divide.tscn -- --check=quest`: four orders with races in between, each scene once,
the memory file, the levers and mud within reach, and three players at the washing. Pictures of every line:
`scratch/divide_quest/scenes.tscn -- --out=<dir> washing|rod|ferry|winch|flood|gate|morning|game` (run the parts side by side, `--fixed-fps 60`).

## Gotchas
- **The town's water has holes where there's land** (2026-12-27): raising `_water` over a building showed nothing. The washing game has a sheet of its own.
- **Anything to find on a building's front goes outside the rail and unshaded** (2026-12-27): behind the rail, washing was lost among forty painted doors.
- **`Node3D` as the type of a helper that owns typed arrays** (2026-12-27): setting `folk.view = []` failed at run time until `folk` was a `DivideFolk`.
- **Don't re-bake `data/town_maps/divide.json`** (2026-12-27): it came from the user's drawing in the map page. New ways were baked from
  `tools/town_map/maps/divide_try.json` and only those entries copied in.
