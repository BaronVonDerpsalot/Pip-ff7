# Platformer minigame (THE-174, polish THE-261)

A short side-view platformer, one of the Wickwater minigames: the beetle in the south courtyard starts it (`minigame-spots.md`). On its own: run `scenes/minigames/pip_platformer.tscn` (F6, or the debug menu's "Minigames and fights" page). Research and plan: `docs/research/platformer-minigame.md`.

## What is where
- `scripts/minigames/platformer.gd`: the scene. Real 3D (CC0 Kenney blocks in `assets/minigames/platformer/kenney/`, perspective camera), but play is grid maths on one plane, so there are no physics-body seams. Pip is `PipLive3D` hung in the scene as a sprite, run clip only (no jump or land clips: rig work, needs the user's yes), squash and stretch in the air.
- `scripts/minigames/platformer_backdrop.gd`: the 3D world behind each level, made of the game's own houses, trees and props at several depths, so the camera gives the parallax. `SETTINGS` holds the looks (pond, village, sea, night, snow...) and `FOR_LEVEL` says which level gets which; a new level gets the pond. Use only models the Windows build carries (`tools/build/set_regions.py` drops some, such as `reed_clump`).
- `scripts/minigames/platformer_level.gd`: reads a level JSON (a character grid, `checkpoints`, `secret`, and `meta` with title, author, licence, source). Format in its header.
- `data/platformer/levels/`: every level that ships (their `meta` is what the credits list). The level list is the first card; it reads this folder, so a new JSON dropped here appears (it shows 11 at a time and scrolls). The folder is in `export_presets.cfg`'s include filter. Convert new ones with `--out data/platformer/levels`, fit them (below) and add their credits line.
- Flow: the list, the level, "Made it!" with time, coins, tumbles and best time, then `talk` goes to the next level not finished. A tumble puts him back at the last checkpoint flag with his coins kept, without reloading the scene. A tap of `ui_cancel` opens the list with the level held (carry on, or `fart` to start again); from the list it leaves.
- Every level hides one ice cream (the user, 2026-12-22): in `LEFT` levels by going left at the start, in `HIDDEN` levels behind a false wall (`h` in the grid, which melts away as he walks in). Both lists are in `fit_levels.py`. The camera keeps the left room out of sight until he goes there (`left_room`).
- Controls use existing actions: `talk` jumps (hold for height), `fart` lets out a green cloud behind Pip that kills walkers (costs 34 gas of 100, refills 22/s, a `GasMeter`) and, in the air, is also one extra jump, which works with no gas. A dedicated jump action wants the editor or Ziva's `update_project_setting`, and a touch Jump button; not done.
- Saved flags: `platformer_best_<level id>` (tenths of a second), `platformer_secret_<level id>` and `pip_platformer_done`.

## Checking levels
- `python3 tools/platformer/check_levels.py` (needs g++, about a minute) tries every run, jump and fart from the start and from each checkpoint, checks the hidden ice cream can be got, and says which levels can't be finished and where Pip could get stuck. It leaves walkers out. Its movement numbers are a copy of `platformer.gd`'s: change both.
- `python3 tools/platformer/fit_levels.py` adds the one-way planks listed in `PLANKS` to converted levels with gaps Pip can't cross, adds the secrets, and writes every level's checkpoints. A new level needs a line in `LEFT` or `HIDDEN`. Run it after adding or converting a level, then the check.
- `python3 tools/platformer/make_level_01.py` rewrites level 1; run `fit_levels.py` after it for the checkpoints.
- `godot --headless --path . res://tests/run_tests.tscn -- only=platformer`: the list, a tumble, the win, leaving and carrying on.
- A crude bot (`autopilot` export) crosses level 1 with walkers off. To step it yourself, call `scene.step(1.0 / 60, {...})`.

## Converting SuperTux levels (`tools/supertux_import.py`)
1. `git clone --depth 1 https://github.com/SuperTux/addons` (zips in `repository/`; the cloud proxy allows it) and fetch `https://raw.githubusercontent.com/SuperTux/supertux/master/data/images/tiles.strf`.
2. `scan` lists convertible levels with their licence and what gets dropped; `convert --out data/platformer/candidates <addon>/<file.stl>...`; `sheet DIR --png sheet.png` draws them; `credits DIR` prints credits lines.
3. Tiles map by attribute: solid, ice and slopes become blocks (slopes flattened), one-way stays one-way, hurts and lava become spikes, water becomes air. Badguys: snowball-likes become walkers, spiky ones spikes, flyers and scripted things are dropped. Only licences containing CC-BY, CC-BY-SA or CC0 pass (a GPL / CC-by-sa dual licence counts, since CC-by-sa can be chosen); GPL-only is refused. Levels with a scripted goal get the flag at the right end.
4. A converted level's author and licence stay in `meta`. Add its line to `lines/credits.txt` under "Platformer minigame" (`credits` prints them).

## Gotchas
- (2026-12-22) Five of the ten converted levels couldn't be finished: SuperTux's moving platforms, swimming and longer jumps don't convert. Pip runs 7.5 cells/s and jumps about 3.5 cells (5 with the fart), so gaps over about 9 cells or climbs over 5 need a plank. Never ship a converted level without `check_levels.py`.
- (2026-12-18) Kenney downloads from kenney.nl are blocked in the cloud, but Kenney's GitHub repos clone: the Starter Kit 3D Platformer (MIT code, CC0 art) is `github.com/KenneyNL/Starter-Kit-3D-Platformer`.
- (2026-12-18) A fall onto an enemy counts as a stomp when his feet were above its middle a moment ago, not by his feet at the moment of overlap, or fast falls kill him.
- (2026-12-18) `reload_current_scene()` takes the old scene out of the tree at once, but the rest of `_physics_process` still runs with a null `get_viewport()`. The platformer no longer reloads itself; a minigame that does must return straight after.
- (2026-12-22) The press that starts a level or closes a card is still "just pressed" in the next physics tick, so Pip jumped. `_talk_fresh` waits for `talk` to be let go first.
- (2026-12-22) Kenney's flag flies along Z, so at rotation 0 a side-on camera sees only the pole (`FLAG_OUT`).
- **Who the walkers are**: `WALKERS` in `platformer.gd`: a murk blob, a goose and a snail from the creature kit, moved in code (`_move_walker`) round the same 0.8-cell box, so levels never need checking again after a swap. Only use creatures the Windows build keeps: it leaves out the grunts, the clog and the warrior mushroom.
