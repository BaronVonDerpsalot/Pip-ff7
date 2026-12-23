# Lantern Market 3D district (THE-196)

How the district test is built and run. Result figures are on the Linear issue, not here.

## Run it
- Scene `scenes/lantern_market_3d.tscn`, script `scripts/lantern_market_3d.gd`. Since THE-178 it is built by the shared builder (`scripts/district_3d.gd`, which extends the Market Square probe script for its toon shader, ink lines and helpers) from the Lantern Market part of `data/districts/wickwater.json`; the district's layout is `tools/district3d/lantern_market_hand.json`. How the builder works: `scene-builder-3d.md`. The same district, joined to the rest of Wickwater, is in `scenes/wickwater_3d.tscn`.
- Flags after `--`: `--probe` (headless walk with pass/fail), `--build-only` (builds every chunk, prints slow steps), `--fps` (flythrough on the PC, prints average, 1% low, hitches), `--shot=<dir>` (needs a display), `--start=x,z`, `--light=day|golden|dusk`, `--run`.
- Controls: move actions, right stick for the camera (`camera_left/right/up/down`; Q/E and keypad 4/6 turn, keypad 8/2 tilt), run_toggle, Shift+Tab for light.

## Layout and sizes
- Squares A to E and eight streets are in `tools/district3d/lantern_market_hand.json` (metres, x east, z south); run `tools/district3d/layout.py` after changing it. Gates: south (Organ Courtyard), north (Committee Hall), east (Bandstand Green).
- Speed is the game's 1.5 Pip-heights a second times Pip's 1.15 m in this scene, 1.73 m/s walking (3.45 running). The probe scene's own 2.9 m/s is a shortcut: don't size from it.

## Gotchas
- Market Square's real dressed area is about 30 to 48 m, though its walk limit is a 34 m radius: measure the placed boxes, not the clamp.
- The ink-line twin of each mesh is built on first use and costs 25 to 100 ms. Pre-dress every model once at boot (the warm-up in `_build_next`) so no seam pays for it.
- A headless autopilot needs to steer round villagers and may start inside one: `_free` lets a body move out of a blocker it is already in.
- Chunks are built in 3.5 ms slices, but one step (a house or a creature) can run 25 ms even warmed.
- Probe, headless: about 15 minutes of wall time for all three routes. Use `--build-only` for a quick check.
- Chunk children are collected by child-count before and after each step, because the base helpers all `add_child` onto the root.
- Three or four single steps (the first stalls with a frog) take about 25 ms in the headless container whatever is warmed, and idle they take 1 ms. Cause not found. Judge hitches from `--fps` on the PC.
- The Meshy houses are 30 to 60 thousand triangles each, and each has an ink-line twin, so a square's ring of houses is the likely cost on a GPU: check draw calls and triangles in the PC run first.

## Round 2 (19 Dec): climb, interiors, barks, camera
- The climb: from z -48 north the land rises 0.12 m per metre to 12 m (`climb` in the hand file, `_climb_y`). One tilted slab with a paved strip, a flat plateau at the top. Chunk contents are lifted by `_ground_y` after each build step; chunks marked `sloped` skip their flat ground and bunting. Anything placed with an absolute mesh (bunting) sits at the origin and is skipped by the lift.
- Doors: a marker with `interior` set cuts to an existing painting (`assets/screens/<id>/<id>_bg.jpg`) on Talk, fade out and in; Talk again to leave. Workshop, sweet shop and the moth's nook borrow the toad interior and the two hut interiors until real ones are painted.
- Barks: one Label3D over the nearest NPC, first line on arrival, Talk scrubs, no auto-cycling.
- Camera: pulls in close to Pip when a house is in the ray (the earlier tilt-up over roofs was dropped at the user's request, 19 Dec).
- Pip's pace: `walk_speed_scale` (1.3). The probe runs at 1.0, which the sizes were set for.

## Round 3 (19 Dec)
- Stair Alley is one flight of 0.25 m steps up the middle of the slope (STAIR_HALF_W 4 m wide); `_ground_y` is stepped there, so Pip, NPCs and props climb with the treads. The old three loose staircase props are gone.
- Pip's speed is the base script's `speed_scale` (the debug menu's walk speed row edits it). This scene starts at 2.0: walking 3.45 m/s (the old run), running 6.9 m/s. The probe sets it to 1.0, so walk-time numbers are for the game's own speed; at 2.0 gate to gate is about 70 s.

## Round 4: finding the painted doors (19 Dec)
- `_door()` marks each painted-interior door with a violet lit frame, a violet ring, a violet label and a tall translucent light beam (visible to 160 m). Minigame hosts stay gold.
- We have 8 painted interiors in `assets/screens/*_interior_*`; every one now has a door (`INTERIORS` list in the script, doors in the hand file). Three in A and B are the tavern-style huts; the five extra ones (shed, ferry hut, beached cabin, drowned cellar, sluice) are borrowed from other regions as placeholders until Lantern Market gets its own.
- The probe visits each square, checks all 8 doors exist and each stands in the open with a free spot beside it.

## Story (19 Dec, THE-197)
Conversations, cutscenes and quests play here from the lines files: `story-3d.md`. Probe: `-- --story`.

## Round 5: pop-in (19 Dec)
- Whole models popped in because chunks loaded only within 60 m of a square's edge while the camera sees 400 m. Now LOAD_DIST 110 m, UNLOAD_DIST 145 m (district_3d.gd; `load_dist`/`unload_dist` vars).
- `--residency` (headless, Lantern Market or Wickwater) builds everything in range at 60, 100, 130, 160 and 200 m from the busiest spot and prints chunks, nodes, static memory and build time. Lantern Market is 13 chunks, about 2.8k nodes in all; Wickwater at the busiest spot is 18 chunks at 60 m, 31 at 100, 36 at 130, 42 at 160 (1.7k, 3.7k, 4.3k and 6.2k nodes). Headless can't measure triangles or draw calls: judge those with `--fps` on the PC.

## Frame rate (19 Dec)
- Compare settings inside one run: `res://scratch/fps/fps_parts.tscn -- --map=wickwater --only=none,all --shots=<dir>` (fixed viewpoints, vsync off). Separate walking runs of the same setting differed by up to 2x on the PC, so don't trust a single one.
- Ink lines stop at 45 m (`FAR_INK_M`), and on Low and Medium so do small things at `Quality.prop_distance`. Buildings always draw to the full load distance.
- The atmosphere's animated sky redrew the reflection map every frame (about 1 ms); it is now incremental.
- The atmosphere's gradient-fog quad paints the pre-transparent screen copy, so it hid `Label3D` text and door beams. Fixed 20 Dec: the quad no longer writes depth, `Look3DAtmosphere` gives every `Label3D` render priority 110 (fog is 100), and the door beam material uses `Look3DAtmosphere.OVERLAY_PRIORITY` too. Any new transparent thing that must show through the haze needs that priority. Probe (needs a display): `xvfb-run godot --path . res://tools/fog_overlay_probe/probe.tscn`; fails on the old code, passes now.

## The bandstands
`scripts/bandstand.gd` draws both stands of Bandstand Green in place of the map board's block, poles and roof. The floor, the posts and the front stay where the board put them, because the festival's cameras and cast are set to them (`Cinema3D.STAGE`). To dress another board shape the same way, add its spot to `STANDS`. Bumping is still the board shapes' business. Seen in the festival scene (2026-12-22): every shot still frames, and the one of Pip from the stage now looks out under the canopy.
- (2026-12-22) `SurfaceTool.append_from` brings an index list. Triangles added by hand to the same tool have none and are never drawn, so keep them in a tool of their own and call `index()`.

## Things right against the camera
With a house behind it the camera comes in to 4 m, so whatever stands there fills the picture. Lamp posts and town trees step aside through `_clear_near` (`visibility_range_begin`, measured to the mesh's middle), cords and flags through `FairyLights.near_fade`. Give a new tall, thin prop one of the two. A `Label3D` that shows speech goes in the group `speech`, and `_fit_speech` shrinks it inside 9 m. Plants draw with `scripts/ground_cover.gdshader`, which also thins the ones standing between the camera and Pip (`window_m` is how wide a gap); a new plant in `NATURE_PIECES` gets it by itself.
