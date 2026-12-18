# Platformer minigame (THE-174)

A short side-view platformer, standalone like the band minigame; never gates the slice. Research and plan: `docs/research/platformer-minigame.md`. Not wired into the game flow: run `scenes/minigames/pip_platformer.tscn` (F6, or the debug menu's Scenes page).

## What is where
- `scripts/minigames/platformer.gd`: the scene. Real 3D (CC0 Kenney blocks in `assets/minigames/platformer/kenney/`, perspective camera), but play is grid maths on one plane, so there are no physics-body seams. Pip is `PipLive3D` hung in the scene as a sprite, run clip only (no jump or land clips: rig work, needs the user's yes), squash and stretch in the air.
- `scripts/minigames/platformer_level.gd`: reads a level JSON (a character grid plus `meta` with title, author, licence, source). Format in its header.
- `data/platformer/levels/`: every level that ships (their `meta` is what the credits list). A level picker shows at the start (`show_picker`; Up/Down and Jump, Cancel goes back to it, a win returns to it); it lists this folder, so a new JSON dropped here appears. The folder is in `export_presets.cfg`'s include filter. Convert new ones with `--out data/platformer/levels` and add their credits line.
- Controls use existing actions: `talk` jumps (hold for height), `fart` lets out a green cloud behind Pip that kills walkers (costs 34 gas of 100, refills 22/s, a `GasMeter`) and, in the air, is also one extra jump. A dedicated jump action wants the editor or Ziva's `update_project_setting`, and a touch Jump button; not done.

## Level 1 and the bot
`python3 tools/platformer/make_level_01.py` rewrites level 1. A crude bot (`autopilot` export) crosses it with walkers off; with walkers on it can die, so a person should judge the fight. Probing with a fixed step: call `scene._physics_process(1.0/60)` in a `-s` script with `scene.autopilot = true`.

## Converting SuperTux levels (`tools/supertux_import.py`)
1. `git clone --depth 1 https://github.com/SuperTux/addons` (zips in `repository/`; the cloud proxy allows it) and fetch `https://raw.githubusercontent.com/SuperTux/supertux/master/data/images/tiles.strf`.
2. `scan` lists convertible levels with their licence and what gets dropped; `convert --out data/platformer/candidates <addon>/<file.stl>...`; `sheet DIR --png sheet.png` draws them; `credits DIR` prints credits lines.
3. Tiles map by attribute: solid, ice and slopes become blocks (slopes flattened), one-way stays one-way, hurts and lava become spikes, water becomes air. Badguys: snowball-likes become walkers, spiky ones spikes, flyers and scripted things are dropped. Only licences containing CC-BY, CC-BY-SA or CC0 pass (a GPL / CC-by-sa dual licence counts, since CC-by-sa can be chosen); GPL-only is refused. Levels with a scripted goal get the flag at the right end.
4. A converted level's author and licence stay in `meta`. Add its line to `lines/credits.txt` under "Platformer minigame" (`credits` prints them).

## Gotchas
- (2026-12-18) The converter's sample levels have not been played. SuperTux's Tux runs and jumps further than Pip: gaps of 6 or more cells and 4-cell climbs can't be crossed (Pip: run 7.5 cells/s, jump about 3.5 cells). Tux's numbers were not read from his source; tune `RUN_SPEED` and `JUMP_SPEED` against a picked level.
- (2026-12-18) Kenney downloads from kenney.nl are blocked in the cloud, but Kenney's GitHub repos clone: the Starter Kit 3D Platformer (MIT code, CC0 art) is `github.com/KenneyNL/Starter-Kit-3D-Platformer`.
- (2026-12-18) A fall onto an enemy counts as a stomp when his feet were above its middle a moment ago, not by his feet at the moment of overlap, or fast falls kill him.
- (2026-12-18) Crash on hurt or death: `reload_current_scene()` takes the old scene out of the tree at once, but the rest of `_physics_process` still ran and `get_viewport()` was null (`_place_camera`). `_restart()` sets `_restarting` and the tick returns straight after. Any minigame that reloads itself needs the same.
