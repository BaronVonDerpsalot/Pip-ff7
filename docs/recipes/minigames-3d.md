# Recipe: a fully 3D minigame (the contract and its two hosts)

Plan: `docs/plans/minigames-3d.md`. First game on it: stone skimming (THE-231). Built 2026-12-21.

## The contract
`scripts/minigames/minigame_3d.gd` (`Minigame3D`, a `Node3D`): `camera_mark()` returns `{position, look_at, fov, glide}`, `enter(host, anchor)` builds the set, `exit()` returns a result dictionary, `finished(result)` is emitted when a round ends. `Minigame3D.make_pip(parent, elevation, height)` hangs the live Pip as a flat sprite (like the platformer) and returns `{root, live}`; step `live` every frame. Input is the input actions only; meters and prompts are a flat HUD on a `CanvasLayer`.

## The arena host
`scripts/minigames/minigame_arena.gd` (`MinigameArena`): sky, sun and a camera. It builds `game_script`, calls `enter`, glides the camera from a pull-back to the mark. A scene in `scenes/minigames/` is just this node with `game_script` set, so it runs standalone (F6), from `MinigameLink` and from the debug menu like every other game. `spots.json` says `"dimension": "3d", "host": "arena"`.

## The place host
`scripts/minigames/minigame_place.gd` (`MinigamePlace`): the game runs in the live district, no load (first use: skimming at Lantern Lake, THE-234). A spot in `spots.json` says `"host": "place"`, `"square"` (the square it is built with, needed when it stands outside the rim) and `"lake"`; its game needs `"script"`. The district (`_play_in_place`) works out the anchor from the lake (`lake_anchor`: dry land by the waterline, -z over the water), Pip walks there, the camera glides to `camera_mark` (the game's own space) and stays, and holding Esc/B leaves (`MinigameLink.start_here`). Before `enter` the host sets `place_pip` and `place_water`; in the arena both are null and the game builds its own set. Probe: `wickwater_3d.tscn -- --lake-game` (12 s headless, add `--shot=<dir>` with a display).
- The arena scene is still what the debug menu and the old painted jetty screen open.
- Not built: the world bubble (nothing outside the view is frozen while playing), and the frame rate is unmeasured on the PC.

## Skimming's polish (THE-232)
- Sounds are one-shot players on the Effects bus (`assets/audio/skim/`); each skip is pitched a step higher and quieter with distance.
- The jetty at a lake spot is `SkimJetty`, built by `wickwater_3d.gd` for every `host: place` spot. Scenery only.
- The best score is the save flag `skim_best`.
- Rings are drawn by the water shaders (`lake_water.gdshader`, `stone_skim_lake.gdshader`), broad enough to read at 20 m.

## Gotchas
- The 2D prototype's own green sweet spot (20 degrees) plopped below full power because a stone hitting steeper than 28 degrees sank. `MAX_IMPACT` is now 34, so 20 degrees at 0.9 power gives about 9 skips (maths checked in `tests/test_minigame_3d.gd`).
- Cloud screenshots: `scratch/skim3d/shot.tscn` under `xvfb-run` with `--resolution 1920x1080` renders the arena in software.
- Frame time cannot be measured in the cloud (llvmpipe). Use F7 (`recipes/fps-logging.md`) on the PC.
- A probe of the lake runs in under a minute in the cloud with `--rendering-method gl_compatibility`; Forward+ on the software Vulkan driver did not finish Wickwater in 10 minutes.
