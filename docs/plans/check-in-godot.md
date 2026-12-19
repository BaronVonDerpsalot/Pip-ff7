# Check in Godot: 3D work waiting for your eye (19 Dec 2026)

Read-only list of the recent 3D work nobody has judged yet. Status lives on the board; this is only where to look and how. Say what you see on each issue (or "fine"), and its Owner label is already `User`.

**Setup.** Pull main first (`git pull`), then open the project in Godot 4.7 and let it import (about a minute the first time, the new models are big). Use the Compatibility renderer, as the project does. `F6` plays the scene that is open in the editor, `F5` plays the whole game from the title screen. To open a scene: double-click it in the FileSystem dock, or Scene > Open Scene (Ctrl+Shift+O) and type the name.

**Reaching a scene in the full game.** `F5`, then press `F1` (pad: Select) for the debug menu, pick Places or Scenes to jump to. The painted screens are no longer listed there (the user said he never wants to teleport to them); reach them by walking, or from the Rough run page's hub jumps. It ignores `release.json`, so Wickwater screens work even though the gate is shut. Esc or B steps back out of the menu.

## 1. Whole 3D look, Market Square: THE-177, THE-181, THE-182, THE-193
One scene covers all four.

- **Open and play** `res://scenes/market_square_3d_atmos.tscn` (F6).
- **Controls:** the Market Square probe keys. Enter changes view, Tab changes camera (painted, low street, orbit), Shift+Tab changes light (day, golden, dusk), PgDn toggles the paint pass. Walk with the usual move keys.
- **Frame rate:** add `--fps` (Project > Run args, or Debug > Customize Run Instances > Main Run Args) or open the F1 menu's FPS readout. THE-177 measured 60 fps at 1080p on your laptop for the plain look; the atmosphere version has not been measured on the PC.
- **Look at:**
  - THE-177: do the Meshy buildings, painted cobble and sky read as the target look overall.
  - THE-181: is the grass too bright (it is still a vivid lime). Dirt and cobble too.
  - THE-182: trees, bushes, hedges, tufts and reeds are flat painted cut-out cards. Check they read well from the game camera and the low camera (they look flat from the orbit camera, known). The ring of sphere bushes round the fountain is still the old look.
  - THE-193: anime sky, toon water on the fountain, distance gradient fog, our wind sway, dialled-back paper overlay. Say how it feels and the frame rate. `--clouds` as a run arg turns cloud shade on (not chosen yet).
- **Side by side with before:** `res://scenes/market_square_look.tscn` (the look without the atmosphere node; `--kenney` shows the old Kenney houses). Before and after sheet to read without Godot: `docs/probes/look3d/the181_182_before_after.jpg`.

## 2. Minigames as map creatures: THE-192 (marked Done, never eyeballed)
Twelve creatures, one per minigame. Placement is `data/minigames/spots.json`; recipe `docs/recipes/minigame-spots.md`.

- **Run:** F6 on the screen below in the editor (the debug menu no longer lists painted screens), or reach it by walking. Walk Pip next to the creature, press `talk` (A / E / Space / Enter), play, then **hold Esc or B for about 0.7 s** to leave (a tap in the rhythm games). Pip should be back where he stood.
- **Look at:** is each spot a sensible place, is the creature a good host (they are guesses, creatures are small).

| Minigame | Screen id (`res://scenes/screens/<id>.tscn`) | Host |
|---|---|---|
| Frog duet | `m1_lilypad_pool_morning_01` | frog |
| Mushroom snake | `m1_light_in_mist_morning_01` | firefly |
| Keep the band awake | `h1_bandstand_day_01` | frog |
| Frog choir (tune) | `h1_festival_games_dusk_01` | frog |
| Stone skimming | `h1_back_jetty_dusk_01` | donkey |
| Fart flight | `h1_marsh_edge_boardwalk_day_01` | beetle |
| Symbol sudoku | `h1_quiet_signs_day_01` | badger |
| Platformer | `h1_courtyard_south_afternoon_01` | beetle |
| Dance-off | `h1_festival_dusk_01` | frog |
| Conduct the choir | `h1_frog_homes_day_01` | frog |
| Lullaby tiptoe | `h1_hyp_pond_edge_night_01` | firefly |
| Mushroom stacking | `h1_market_day_01` | badger |

The first two are Prologue; the rest are Wickwater. Each game also runs on its own: `res://scenes/minigames/<name>.tscn` or `res://scenes/rhythm/<name>.tscn` with F6 (leave with Esc as usual).

## 3. Platformer: THE-174
- **Open** `res://scenes/minigames/pip_platformer.tscn` (F6), or play it from the south courtyard host above.
- It opens on a **level picker**: Up/Down, Jump (`talk`) to play, Cancel or a win goes back to it. Ten levels sit in `data/platformer/levels/`; **none of the nine converted ones has ever been played.**
- **Controls:** left/right run; `talk` (A, Space, Enter) jumps, hold for higher; `fart` (X, Q) lets out a green cloud that kills walkers and costs gas (HUD), in the air it is one extra jump.
- **Look at:** feel (wide gaps may need run and jump retuned), fart reach, gas cost and refill (constants at the top of `scripts/minigames/platformer.gd`), and the look.

## 4. Overworld side spots: THE-147
Nothing to open. It is a paper plan, not built: `docs/plans/overworld-side-spots.md` (fifteen spots plus the Wallow stamps card). Read it, and answer its open questions (fruit stack home, mushroom snake collectibles vs the ice cream clash, wreck and nest as one spot or two). It is parked for Christmas (the overworld is not in the build), still In Review.

## 5. House set and the 21 Meshy models: THE-190
**No game scene shows any of them yet.** None is placed in a square. Ways to see them:

- **Without Godot:** project files `meshy-batch/all-26-sheet.jpg` (all of them on one sheet), `batchA-sheet.png`, and `houses/wick_types_2_to_5_meshy.jpg`, `houses/wick_single_meshy_vs_trellis.jpg`.
- **In the editor:** double-click a `.glb` in the FileSystem dock (opens as an inherited scene with a 3D view; orbit with middle-mouse, scroll to zoom). The recolour node on a house: add `HouseModel` (`scripts/town/house_model.gd`) to a scene, set `model`, and play with the roof and trim hue; presets are `HouseModel.PALETTES`.
- **Several at once:** `tools/houses/glb_sheet.gd` renders GLBs side by side, `godot --rendering-method gl_compatibility --path . --script tools/houses/glb_sheet.gd -- out.png a.glb b.glb`. `tools/houses/recolour_sheet.tscn -- <glb res path> <out.png>` renders every palette of one house.

The 21 (all under `res://assets/`):
- `houses/wickwater/`: `single`, `shop`, `stilt`, `inn`.
- `houses/garden_village/`: `round_cottage`, `potting_shed`, `terrace_house`, `greenhouse_shop`.
- `houses/lowmere/`: `waterlogged_house`.
- `houses/stilt_village/`: `boardwalk_shop`, `net_shed`, `boathouse`, `inn`, `fisher_hut`.
- `creatures/baddies/`: `crawler`, `giant`, `stalker`, `wraith` (T-pose except the crawler).
- `props/costume/`: `basket`, `hat`, `wig`.

**Look at:** do they match the Wickwater look; a thin grey ground slab stays under some; are the two stilt houses (`houses/wickwater/stilt` and `houses/stilt_village/inn`, and Wickwater `stilt` vs `inn`) near-identical because of a mix-up (the handoff says to check this before you judge); roofs and trim clear enough to recolour. Text-only made these, not from a FLUX reference, so they may look slightly out of place beside the concept-led houses (`docs/recipes/house-models.md`, section 3).

— Code, B
