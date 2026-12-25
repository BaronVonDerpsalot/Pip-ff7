# Recipe: the kart test drive

One kart, three laps, against the clock (THE-336). It answers whether the driving is fun and whether the frame rate holds on the PC and the phone, before Tidesend's circuit is drawn. The plan it belongs to: `docs/plans/kart-racing.md`.

## Drive it
F1, Fights and minigames, "Kart test drive" (or run `scenes/kart/kart_test.tscn`). Talk or up to go, down to brake, hold RB / Shift round a bend to drift, fart to boost. On a phone it goes by itself and the on-screen buttons read Go, Boost and Drift. The card at the end gives lap times and the frame rate; the full log is in `user://perf` and Documents/PipPerf (`fps-logging.md`).

## Where things are
- `data/kart/<id>.json`: the lap, as points `[x, z, height, half width]`, with `start` (which point), `jumps` (`[metres round, height, ramp length]`) and `away` (`[x, z, radius]`: big things to hide). Everything else follows from it: road, barriers, arrows, bot.
- `scripts/kart/kart_course.gd` reads it. `kart_body.gd` is all of the driving, with no scene and no physics engine; the feel is the numbers at its top. `kart_game.gd` is the race, camera, HUD and card. `kart_set.gd` stands up the barriers and the grey-box road. `kart_model.gd` and `kart_pip.gd` are the stand-in kart and Pip sat in it.
- `kart_test.gd` is the front page. It puts the player's run and save folder aside, opens Wickwater under a cover, holds the whole loop loaded (`stream_at` = the lap's middle) and gives everything back on leaving.
- `kart_place.gd` clears the streets: villagers within 85 m hidden, and small things inside the barriers.

## Change the feel
`GRIP` and `GRIP_DRIFT` (how fast the slide follows the nose), `TURN` and `TURN_DRIFT_MIN/MAX` (how tight), `TOP` and `TOP_BOOST`, `TANK_DRIFT` (how fast drifting fills the tank). Then `only=kart`: a bot must still get round both laps without hitting a barrier.

## Lay a circuit on real streets
1. `godot --headless --path . res://scratch/kart/blockers.tscn -- bl.json` lists what stands in the town.
2. Draw the points, then `python3 scratch/kart/plot.py bl.json out.png data/kart/x.json` to see them on the map and `python3 scratch/kart/overlaps.py bl.json data/kart/x.json` for what is inside the barriers.
3. `res://scratch/kart/shot.tscn -- <dir> <id>` drives it by bot and takes ten pictures.
What the Wickwater loop taught: a street with 3.7 m either side of the middle is just wide enough for one kart at speed, and too tight for four. Bends under 6 m in radius need the brake.

## The phone copy
`tools/android/build_apk.sh --kart <keystore> [out.apk]` opens straight on the front page and installs as its own app, "Pip kart test", beside the game (`delivery.md`, "Android build").

## Gotchas
- 2026-12-25: boulders and grass on the road are the ground cover, drawn as MultiMeshes only where there is a picture: headless probes never see them. The tiles are kept between visits, so edit a copy.
- 2026-12-25: turn `disable_3d` on while the town loads under a cover: 10 seconds instead of over a minute in the cloud.
- 2026-12-25: a minigame that moves its own camera must run before its host (`process_priority = -1`), or the picture is a frame behind the kart.
