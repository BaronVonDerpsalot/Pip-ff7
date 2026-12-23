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

## A game on a stage in the village (2026-12-22, the five music games)
A spot with `"stage": {"at": [x, z], "yaw": deg}` plays on that patch of a square instead of a lake's edge; at yaw 0 the camera looks north. Optional: `clear` (metres round it where villagers, their shadows and words are out of sight, default 16), `light` (a name in `LIGHTS`, put back afterwards) and `"strings": false` (takes down the bunting that would cross the camera). Afterwards Pip is back beside the host.
- Base classes: `StageGame3D` (Pip, cards, HUD, sounds, bursts, shockwaves, shake) > `NodOff3D` (Keep the Band Awake, The Frog Choir) and `RhythmStage3D` (Dance-off, Lullaby Tiptoe). The frog duet is a plain `StageGame3D`. Stage space: +z toward the camera, metres.
- `brings_pip()` true means the game walks (or hops) Pip to his place itself, for a stage in water.
- `camera_mark()` is asked every frame, so a game may pan and shake.
- Village probe with pictures: `xvfb-run -a godot --path . --resolution 960x540 res://scenes/wickwater_3d.tscn -- --stage-games --game=dance_off --shot=<dir>` (about 2 min a game; without `--game` all five). Arena pictures: `scratch/stage_games/shot.tscn`. How hard a nod-off game is: `scratch/stage_games/sim.tscn`, which plays whole sets by hand as five kinds of player.
- Gotcha: `Input.action_press` makes no event, so a game that listens in `_unhandled_input` never hears it. A probe must send `Input.parse_input_event`.

## Skimming's polish (THE-232)
- Sounds are one-shot players on the Effects bus (`assets/audio/skim/`); each skip is pitched a step higher and quieter with distance.
- The jetty at a lake spot is `SkimJetty`, built by `wickwater_3d.gd` for every `host: place` spot without a `stage`. Scenery only.
- The best score is the save flag `skim_best`.
- The camera chases the stone (`FOLLOW_BEHIND`, `FOLLOW_MOST`) and goes back to Pip `PLOP_WATCH` seconds after it sinks.
- Rings are drawn by the water shaders (`lake_water.gdshader`, `stone_skim_lake.gdshader`), broad enough to read at 20 m.

## A 2D game in a 3D place
Fart flight, Hello snap, symbol sudoku and Mushroom Snake still play in 2D, with live 3D round and in them:
- `LiveSet` (`scripts/minigames/live_set.gd`): one of the platformer's 3D settings (`platformer_backdrop.gd`, by name) behind a 2D game.
- `KitForms` (`scripts/minigames/kit_forms.gd`): shapes made in code with the village's paint and ink (bulrushes, ice creams, herons, clouds, the sudoku symbols). `KitForms.Sheet` renders them live into one picture that a 2D `draw_` call takes pieces from. Swap one for a Meshy model by changing its function here.
- `FlightWorld`: fart flight's sky, clouds and marsh, scrolling with the game.
- `PipTalkPose` (`scripts/pip_talk_pose.gd`): talking, mouth shapes, teasing and small idle turns for `PipLive3D`, bones moved in code on top of the clip that is playing. Get it with `pip.talk_pose()`.
- Music of a game's own: `own_music := true`, and play it on the Music bus. Mushroom Snake's waltz is written by `tools/music/mushroom_waltz.py`.

## Mushroom stacking (THE-16, 2026-12-23)
- `StackBoard` (`scripts/minigames/stack_board.gd`) is the rules with nothing drawn, so tests play it straight. `StackForms` makes the seven mushrooms in code. `scripts/rhythm/mushroom_stack.gd` is the picture, sound and buttons, hung on a `LiveSet` camera, one unit to a cell.
- Tune feel with its exports: `fall_time`, `lock_delay`, `repeat_after`, `repeat_every`. Easy mode stretches the first two.
- Its sounds are made by `tools/audio/make_stack_sounds.py`, in E, and pitched down for the second track. Its music: `music.md`.

## Gotchas
- (2026-12-23) A result card that takes the same button as the game gets answered by the last press of the game. Ignore the button for a moment first (`CARD_GUARD` in skimming and zorbing).
- (2026-12-23) Ink on a `KitForms` shape stretched long goes thick and spiky at the ends. Bake it (`KitForms.baked`) and the line is even.
- (2026-12-23) Kenney's cube clouds look like cubes from below or close up. Use `KitForms.cloud`.
- (2026-12-23) Pip's arms raised straight up vanish behind his head: stop at about 72 degrees.
- The 2D prototype's own green sweet spot (20 degrees) plopped below full power because a stone hitting steeper than 28 degrees sank. `MAX_IMPACT` is now 34, so 20 degrees at 0.9 power gives about 9 skips (maths checked in `tests/test_minigame_3d.gd`).
- Cloud screenshots: `scratch/skim3d/shot.tscn` under `xvfb-run` with `--resolution 1920x1080` renders the arena in software.
- Frame time cannot be measured in the cloud (llvmpipe). Use F7 (`recipes/fps-logging.md`) on the PC.
- A probe of the lake runs in under a minute in the cloud with `--rendering-method gl_compatibility`; Forward+ on the software Vulkan driver did not finish Wickwater in 10 minutes.
