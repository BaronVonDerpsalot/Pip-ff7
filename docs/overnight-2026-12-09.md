# Overnight run, 2026-12-09

Mark asked for one big overnight batch on 9 Dec. It ran as several threads in parallel, under one override of the usual rules: every change went on its own branch as a **draft PR**. Nothing was merged. Nobody touched Pip's Blender rig, LFS assets, `DECISIONS.md` or the board, and no files were deleted.

Every PR was probed in the cloud with Godot 4.7.2 (headless, xvfb for screenshots), so "it runs" is checked. How it **looks and feels** is yours to judge. Each check below takes under 2 minutes: pull the branch, let Godot import, do the steps. The PR itself has more detail.

## Merge order and clashes
These pairs edit the same lines. Whichever merges second needs a small hand merge:

| PRs | Where |
|---|---|
| #38 / #45 / #49 | `pip.gd`, `pip_live3d.gd`, `screen.gd`, `villager.gd` |
| #37 / #46 | `villager_live3d.gd` (#38 and #49 also touch `villager.gd`) |
| #33 / #45 | `pip_toon.gdshader`, `pip_hull.gdshader` |
| #48 / #51 | `marsh.tscn` |

A suggested order is the small fixes first (#40, #36, #38), then #52, #56, #44, then the trials you keep. Everything else merges cleanly in any order.

## The five tasks Mark set
**#35 Market crowd: walk mask and idles.** Villagers keep to the cobbles (a polygon mask over the painting, with the well cut out), and when they stop they stand, look around, or pair up and chat. Probe: 54,000 position samples, none off the mask.
- Check: run `scenes/market_crowd_test.tscn` (F6) for 30 s. Nobody should walk onto the stalls or the well, and some pairs should nod at each other. Press F to see the mask.
- Decide: villagers on the lane behind the well are drawn over it. It needs a hide shape like the screens have. Is that worth doing for a throwaway test?

**#37 A kit creature on a screen, like the mole.** `scenes/creature.tscn` picks a folder from `assets/creatures/` and has skin, tint, build and props in the inspector. It is drawn live in 3D the way the mole is, so it gets the screen's light, shadow, reflection and depth occlusion.
- Check: drag `scenes/creature.tscn` into the marsh's `World` near Pip, set `creature` to squirrel, add a prop, then F6. It should face Pip as he walks round it. Don't save the marsh afterwards.
- Decide: **#33 overlaps with this.** #33's `KitCreature` is for 3D scenes (crowds and lineups) and has swirl eyes, glow and bloat; #37 is the 2D-screen route. Keep both, or pick one.

**#52 Code health.** Godot 4.7.2's checker now reports 0 warnings, down from 8 (integer divisions marked as meant, plus one unused parameter). A search found no dead code. Seven smoke tests in `tests/` check that every scene and screen runs with no errors, that exits lead to real entries, that conversations exist and that input bindings are set up.
- Check: run `Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/run_tests.tscn` from the repo. It should end "7 passed, 0 failed".
- Decide: a fresh clone's first import logs 32 "Failed loading resource" lines, because the creature kit commit added `.import` files for textures but not the pngs. Commit the pngs from your PC, or drop those `.import` files? Also, once #44 lands, add `tests/*` to the export filter.

**#56 Recipes checked against the code.** These were stale: the mole is live 3D now, the repainted screens' hide-Pip shapes come from SAM 3 on RunPod, stills come from ComfyUI rather than Flow, and the music loop numbers' file was wrong. The style browser is marked retired. Docs only.
- Check: read the diff (5 files, 12 lines).
- Decide: should the switched-off Affinity shapes from the old paintings (`Occ_layer2` on the boardwalk, `Occ_layer1_1/2` on the marsh) be deleted? Is MimicPC still part of `/occlusion` now that RunPod does it?

**#27 This file.**

## Added at Mark's request, done by other threads
**#31 Combat spike, action and turn-based.** Pip against a murk blob. Walk into it to fight, and Y/Tab swaps the mode.
- Check: run `scenes/combat/combat_spike.tscn` (F6). Bonk with A, dodge with B, and fart with X once the gas is ripe. Then press Y and play the turn-based fight.
- Decide: which one wins (the other is binned). The spike is no longer the side track (DECISIONS, 9 Dec), so keeping either needs a DECISIONS line.

**#33 Creature kit variants.** `KitCreature` has skin, tint, build, props, swirl eyes, glow and bloat, and comes with a probe sheet of the cast next to Pip.
- Check: run `scenes/creature_probe_sheet.tscn` (F6). Then select Villagers > Twitch and tick Swirl Eyes.
- Decide: the glow look, the bloat look, whether to keep the old `creature_lineup.tscn`, and the overlap with #37.

**#30 Dialogue font shortlist.** Four fonts: Nunito, Alegreya, Patrick Hand and Fredoka.
- Check: run `tools/font_shortlist/font_shortlist.tscn` (F6). Left and right switch the font.
- Decide: which font. Nothing is logged yet.

**#36 Boardwalk corner.** Pip now glides along slanted walk-area edges, so he no longer catches below the far exit.
- Check: on the boardwalk, push straight up by the dogleg.
- Decide: the glide applies on every screen. If it feels too slippery anywhere, drop 75° from `SLIDE_ANGLES`.

**#38 Camera elevation per screen.** Each screen gets a Camera Elevation setting for live 3D Pip and the villagers, default 22°, so nothing changes until you set one.
- Check: set the marsh root's Camera Elevation to 40, then F6.
- Decide: which screens, if any, want a different elevation.

**#40 BuildPipFrames keeps uids.** Run from a script, it now leaves `pip_frames.tres` and `mole_frames.tres` byte-identical.
- Decide: nothing.

## Other draft PRs opened tonight
| PR | What | Check (F6 on the scene unless noted) | For you to decide |
|---|---|---|---|
| #39 | Title screen and credits, ending "for Christine" | `scenes/title_screen.tscn` | Credits wording; whether the slice starts on it |
| #41 | Minigame: mushroom-trip snake | `scenes/minigames/mushroom_snake.tscn` | In-engine pull-out instead of a Flow clip? |
| #42 | Rhythm: beat clock with tap-along calibration | `scenes/rhythm/rhythm_menu.tscn` | Keep it (needs a DECISIONS line) |
| #44 | Smaller web and Windows builds (web 134 → 96 MB), phone findings | Web export, `index.pck` ~62 MB | Keep the kit out of builds; park the phone? |
| #45 | Idles: left alone, Pip sits, lies back, sinks | Marsh, put the pad down 40 s | Sinking only on wet ground? |
| #46 | Save toad: a confused toad saves the run | `scenes/save_toad_test.tscn`, talk to the toad, rerun | Toad or shrine; his lines |
| #47 | Minigame: fart flight | `scenes/minigames/fart_flight.tscn`, tap X | Tuning on the pad |
| #48 | Look trial: paw prints in the mud | Marsh, F4 in game | Keep? |
| #49 | Boiling paper: Pip's grain redraws with his lines | Marsh, untick `boil_paper` to compare | Strength. (Its note that `debug_live3d` is missing is wrong: it's in `project.godot` on main.) |
| #50 | Minigame: symbol sudoku | `scenes/minigames/symbol_sudoku.tscn` | Difficulty; pencil marks |
| #51 | Look trial: puddle splashes | Marsh, F5 in game | Shader puddles or painted ones |
| #53 | Villager variety: 50 recoloured market villagers | `scenes/market_crowd_variety.tscn`, left/right flips colours | Palettes; named skins out of crowds? |
| #54 | Look trial: reeds lean away from Pip | Marsh, F6 in game (inside the running game, not the editor's F6) | Keep? Future screens would need cut-out grass |
| #55 | Minigame: stone skimming | `scenes/minigames/stone_skimming.tscn` | Placeholder pond art |

Not drafts, opened tonight for the Story Room: #28, #29, #32, #34 and #43.

## Screenshots
Probe screenshots from this batch are in the project files under `overnight-2026-12-09/`. Several PRs also show theirs inline.
