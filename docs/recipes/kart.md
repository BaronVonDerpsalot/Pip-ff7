# Recipe: karts (the test drive, and the race in The Divide)

One kart, three laps, against the clock (THE-336). It answers whether the driving is fun and whether the frame rate holds on the PC and the phone, before Tidesend's circuit is drawn. The plan it belongs to: `docs/plans/kart-racing.md`.

## Drive it
F1, Minigames and fights, "Kart test drive" (or run `scenes/kart/kart_test.tscn`). Talk or up to go, down to brake, hold RB / Shift round a bend to drift, fart to boost. On a phone it goes by itself and the on-screen buttons read Go, Boost and Drift. The card at the end gives lap times and the frame rate; the full log is in `user://perf` and Documents/PipPerf (`fps-logging.md`).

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

## The race in The Divide (THE-357)
F1, Fights and minigames, "The Divide", then talk to the starter with the chequered flag on the Landing. Three laps, three rivals, about a
minute and a half. When the first kart starts lap three the bell rings, the tide comes in over the short cut, and it is boarded up once it
is under water. Whoever is still on it is washed back to the road, losing seconds but no laps.
- `data/kart/divide_race.json`: who races, for which side, what they say, how each drives, and how long the tide takes. Agreed in
  `../plans/tidesend-racing.md`; new or changed lines go to the user first. Two against two once Pip picks a side on the starter's card (shut until `DivideFolk.knows_sides`), Morris (`side: other`)
  takes the one he turned down, and nobody blocks or leans on their own side. In a race for fun (`KartMemory.side` is "") nobody is on his side, Morris wears no hat, and no flags or tide change. The winning side's colours fly along the harbour, and the water
  rests at its height (`tide` under `sides`), also after a restart, until the next race. Leaving a race early changes nothing.
- `data/kart/divide.json`: the lap, and its `cut`. Traced, not drawn by hand: after a new map bake run `scratch/kart/town_plots.tscn` (lists what is
  solid) and then `python3 scratch/kart/trace_divide.py <plots.json> <picture.png>`.
- `kart_map.gd` (KartMap) is the small map of the lap on the right of the screen: north up, a dot each.
- `kart_race.gd` (KartRace, on top of KartGame) is the race; `kart_driver.gd` how a rival thinks, working the same pedals as Pip;
  `kart_town.gd` the starter, the choice, race day and the winner's flags; `kart_memory.gd` the grudges, in the player's save (`district-joins.md`, "Saving").
- The held drift is `KartBody.trick`, off in the test drive and switchable on the starter's card. Pressing drift jumps (`HOP_SECONDS`) with a very small fart of Pip's own (`KartGame._toot`, his alone, no speed, there before Tad's mod), then the stick draws the arc between `TURN_DRIFT_MIN` and `MAX`; letting go pushes, and holding on never spins. Pip's kart in the race also `holds_line`: one side until the button is let go, over bumps and walls, and full counter-steer is straight on (rivals don't, so their driving is as it was).
- The ladder: the first races are steering only (`KartGame.drifts`, rivals at `FIRST_RACES` of their pace), then Tad teaches the hop and drift
  then the fart mod. Tad's two lessons play on a garage visit once `KartGarage.lesson_due` says
  (finished races for a cousin, `KartMemory.sided`); the rivals' shares are `FOR_FUN`, `IT_COUNTS`, `PRACTISED`, then 1. The `PRACTISED` race is meant to be lost: the other side's drivers go at `HOPELESS` and never ease off (`hopeless_for`); his own side's don't.
- Once he has, the boost is held (`KartBody.builds`, `wind`; `WIND_*` are the numbers): a longer hold buys more seconds per tank and takes away more of the stick. A full one takes the whole tank, all three sections. To check the balance, `scratch/kart/race.tscn` takes `boost=small|big` or `farts=0`; at 29 Dec both sizes won and beat no farts by 7 to 10 s. `KartRace`'s autopilot builds its own inputs, so any new button must be added there too, or the bot silently never presses it.
- Before Tad has fitted the engine (the `tad_seat` flag) nobody boosts (`KartGame.farts`), and until Pip has been shown round (`tad_garage`) the menu and the winnings don't mention the garage.
- Walkways that cross the lap are sunk for race day (`KartTown._sunk`): the tide shows and hides them itself, so `visible = false` doesn't stick.
- Another town: its two data files, and a KartTown made in its `_ready` as `the_divide.gd` does.

Check it: `only=kart` (two tests race it at every tide). For numbers, `res://scratch/kart/race.tscn -- plan=turn cut=always pace=0.92 n=4` prints
laps, bumps and places; with xvfb and `shot=<dir> at=30,120` it takes pictures. `pace` is how well the bot drives: 1.0 wins, 0.88 to 0.92 comes 1st to 4th.

## The garage (THE-361)
Tad's upturned boat on the mudflats, on the right as you walk into The Divide; also "Tad's garage" on the race starter's card. The design is
`../plans/tidesend-racing.md`, "The garage".
- `data/kart/parts.json`: every part, how Pip comes by it (`from`), what it does to the driving (`drive`) and which of Tad's lines goes with it. The colours too.
- `kart_parts.gd` (KartParts): what he owns and the kart he built, as flags in GameState (`kart_part_<id>`, `kart_build`), so they are in the save.
- `kart_model.gd` builds a kart from parts, each a small function of boxes, drums and lofted skins. `kart_garage.gd` is the screen, a world of its own in a
  SubViewport, so any scene can add one and wait for `closed`. `kart_hut.gd` is the outside, and `tad_home.gd` the room and the plane (`plank-kit.md`, "Tad's plane and home").
- `KartBody`'s own shares (`own_pace`, `own_grip`, `own_turn`, `own_push`, `weight`, `boost_long`, `boost_hard`) are apart from `pace` and `hold`, which
  the race resets as it runs. All at 1 is the red kart exactly.
- A new part: a row in parts.json, a function in KartModel, a line of Tad's the user has agreed. Then the checks below.
- Parts come from talking twice to whoever has one, for now. When a helping quest is built (Nettle's washing, the Mudges' rod), give the part there instead.

Check it: `only=garage`, and `res://scratch/kart/builds.tscn -- all` for the lap time of all 27 karts, which should stay within half a second of each other.
Pictures: `builds.tscn -- out.jpg` (five karts), `garage.tscn -- <dir>` (outside, inside and the talk about the seat), `race.tscn ... build=bathtub,mangle,teapot,hat,teal`.

## The phone copy
`tools/android/build_apk.sh --kart <keystore> [out.apk]` opens straight on the front page and installs as its own app, "Pip kart test", beside the game (`delivery.md`, "Android build").

## Gotchas
- 2026-12-25: boulders and grass on the road are the ground cover, drawn as MultiMeshes only where there is a picture: headless probes never see them. The tiles are kept between visits, so edit a copy.
- 2026-12-25: a minigame that moves its own camera must run before its host (`process_priority = -1`), or the picture is a frame behind the kart.
- 2026-12-27: a box kart is 25 meshes, so four of them were 300 draw calls. `KartModel._melt` makes the plain pieces one coloured mesh.
- 2026-12-27: grass grows as Pip nears it, too slowly for a kart: KartTown grows the whole lap behind a cover first. A picture is the only check, since headless grows none.
- 2026-12-27: over-smoothing a traced loop shrinks it off its streets. Round the corners once, then only pull it back towards the street.
- 2026-12-27: two roads that touch (a short cut's mouth) need `KartCourse.spot()` to look past the end of the lane, or karts hit a wall that isn't there.
- 2026-12-27: a rival's build must leave `colour` out, or its kart turns red and nobody can tell the sides apart. Only a picture of a race shows it.
- 2026-12-27: `_melt` can't take a mesh it has already melted (no index), so hang everything on a node before its one `_melt`.
- 2026-12-27: `KartGame.enter` calls `begin()` itself, so anything a race needs at the start is set in `_lay`, not after `super(...)`.
- 2027-01-01: in the garage close-up the steering wheel hid Pip's mouth from a camera straight ahead, so the camera sits high and to one side. Check a face shot by picture.
