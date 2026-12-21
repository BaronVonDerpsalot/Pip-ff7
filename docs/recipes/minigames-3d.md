# Recipe: a fully 3D minigame (the contract and the arena host)

Plan: `docs/plans/minigames-3d.md`. First game on it: stone skimming (THE-231). Built 2026-12-21.

## The contract
`scripts/minigames/minigame_3d.gd` (`Minigame3D`, a `Node3D`): `camera_mark()` returns `{position, look_at, fov, glide}`, `enter(host, anchor)` builds the set, `exit()` returns a result dictionary, `finished(result)` is emitted when a round ends. `Minigame3D.make_pip(parent, elevation, height)` hangs the live Pip as a flat sprite (like the platformer) and returns `{root, live}`; step `live` every frame. Input is the input actions only; meters and prompts are a flat HUD on a `CanvasLayer`.

## The arena host
`scripts/minigames/minigame_arena.gd` (`MinigameArena`): sky, sun and a camera. It builds `game_script`, calls `enter`, glides the camera from a pull-back to the mark. A scene in `scenes/minigames/` is just this node with `game_script` set, so it runs standalone (F6), from `MinigameLink` and from the debug menu like every other game. `spots.json` says `"dimension": "3d", "host": "arena"`.

## Not built yet
The in-place host (the live district, a held camera, the world bubble). It needs real open water: the Lantern Row jetty spot is a paved plaza, so skimming starts in the arena.

## Gotchas
- The 2D prototype's own green sweet spot (20 degrees) plopped below full power because a stone hitting steeper than 28 degrees sank. `MAX_IMPACT` is now 34, so 20 degrees at 0.9 power gives about 9 skips (maths checked in `tests/test_minigame_3d.gd`).
- Cloud screenshots: `scratch/skim3d/shot.tscn` under `xvfb-run` with `--resolution 1920x1080` renders the arena in software.
- Frame time cannot be measured in the cloud (llvmpipe). Use F7 (`recipes/fps-logging.md`) on the PC.
