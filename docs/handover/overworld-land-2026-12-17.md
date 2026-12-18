# Handover: overworld land, camera and minimap (THE-145), 2026-12-17

Written because quota ran out mid-build. Branch `claude/project-thread-vh5f41`, draft PR (see its page). Nothing merged. Model used: Sonnet, high effort, save mode.

## What is done and ran in Godot (cloud, Compatibility, screenshots looked right)
- `scripts/overworld_layout.gd` (class `OverworldLayout`): reads `tools/map_board/specs/overworld.json` (format `pip-overworld-v1`, recipe `docs/recipes/overworld-json.md`, made by THE-146's thread). Road distance field, walkable margin, coast and pond distances, biome weights, exit spots. The JSON copy in this branch is the default file from THE-146's draft PR 209 (identical when copied); on conflict keep theirs.
- `scripts/overworld_fancy.gd` rewritten: terrain chunks from the layout (roads, ponds, sea, hills outside the band), water sheet, four region models (`scripts/overworld_regions.gd`: box and prism towns per region), landmarks placed as the file lists, scatter rolled per chunk from each stretch's `scatterSeed` (debug key backslash rerolls), roadside lanterns and orchards, gates and rings, Pip, chase camera (17 m, 50 degrees, fov 50) turning in 45-degree steps (`camera_left` Z / LB, `camera_right` X / RB), movement relative to the camera, off-road random encounters (fight via `Combat.TURN_SCENE`, Pip put back where he stood), triggers as before (rings play their scene, gates enter regions, Lowmere ends).
- `scripts/overworld_looks.gd`: four region looks (Wickwater golden late afternoon, Tidesend hazy morning, Tendwell noon, Lowmere overcast) blended by Pip's position onto the sun, ambient, fog, grade and drifting motes; the ground shader blends the same four looks by place (`overworld_ground.gdshader`), props take region greens (`overworld_prop.gdshader`; the Kenney nature kit's own colours are cyan and pastel).
- `scripts/overworld_minimap.gd` + `overworld_paper.gdshader`: inked paper map baked once from the land's own height and road functions (no second camera), fog image that fills as Pip walks and is saved in the GameState flag `ow_fog`, round corner minimap (north-up, Pip arrow, region and ring icons, next-goal ring) and a full map on `map` (M / pad Y). Options menu toggle "Overworld minimap" (`GameSettings.minimap`).
- New input actions `camera_left`, `camera_right`, `map` added to `project.godot` by the engine's own ProjectSettings API (18 added lines, nothing else changed), and listed in `GameSettings.REMAPPABLE`.
- Walk test (a probe calling the real `_walk`): Wickwater to Lowmere at walk speed is 231 s (about 77 s per stretch), no stuck frames. Build time about 3 s.

## Not done / not checked
1. **Smoke tests not run** (`godot --headless --path . res://tests/run_tests.tscn`). Likely things to check: `test_input` (new actions need pad and key, they have both; `debug_reroll` is added at run time by `LookTrial.add_key`), `test_options`, `test_scenes` (loads every scene; the overworld builds in 3 s, the test waits 10 frames then frees it), warnings in the new scripts. Run the import twice first.
2. **Encounter round trip** (overworld, fight, back at the same spot) was being probed when quota ran out; the code path is `_encounter()` in `overworld_fancy.gd` with static `_resume`. Not verified. Fights fire after 40 m walked and 80 to 150 charge, charge grows with distance off the road beyond 12 m. `@export var encounters` turns them off.
3. Minimap not judged on the PC: needs the user's eye (ink look, size, icons), as do the region looks and the region models.
4. Region models are placeholders (boxes); hedges and fences from the Kenney town kit were dropped (cyan palette).
5. Not built: second-gate popup (THE-141; both gates currently enter the region and Pip comes out at the gate the story leaves by), side spots (the layout's `sideSpots` is empty; code draws a "?" and map icon for any listed), ferry, ambient-sound, Tendwell terraces are only a stepped height rule.
6. Look tuning left: Wickwater reads yellow-olive, Tidesend and Lowmere flat and milky, Lowmere needs more ruins and violet smoke. Props: `DENSITY_SCALE` in `overworld_fancy.gd` scales the file's densities.
7. Linear THE-145: claimed In Progress; no completion comment yet. Not set Done (needs the user's look: walk Wickwater to Lowmere, see the looks change, see the minimap fill).

## How to run and test
- Cloud: Godot 4.7.2 from `godotengine/godot-builds` (recipe `docs/recipes/godot.md`, "cloud threads can get Godot from GitHub"), copy the repo without `.git`, import twice. Screenshots: `xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 --path . --resolution 1280x720 res://<probe>.tscn`. A probe instantiates `scenes/overworld_fancy.tscn`, sets `encounters = false`, teleports Pip with `ow._pip.position = ow._on_ground(x, z)` and saves `get_viewport().get_texture().get_image()`. Keep probes 10 m or more from rings and gates or a story scene opens. A `-s` probe can't see autoloads; use a scene.
- PC: open `scenes/overworld_fancy.tscn` (or the title's Rough run). Z / X turn the camera, M opens the map, backslash rerolls the scatter.

## Gotchas learned
- The Kenney nature kit's materials are flat colours that read pastel and cyan; foliage must be remapped (done in `overworld_prop.gdshader`).
- Per-vertex smoothstep road weights alias into stairs on the road edge; the ground now carries distance in `COLOR.r` and cuts the edge in the fragment shader.
- The camera at 50 degrees shows no sky and only about 60 by 40 m, so mood comes from light, fog and grade; terrain beyond about 150 m of a road is never built.
- Input actions go in with `ProjectSettings.set_setting("input/<name>", {...})` plus `save()` from a headless script: clean 18-line diff, no hand edit. Set the events' `device = -1`.
- Same file in two branches: `overworld.json` is copied here; THE-146's board export wins on conflict.
