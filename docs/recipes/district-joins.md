# Recipe: joining one Tidesend district to the next (THE-378)

How Pip walks from one district into another with no loading screen. For any town drawn on the map tool (`town-map.md`); Wickwater streams its own way
(`scene-builder-3d.md`). The walk today is the whole town: all eight districts and the Strand road, everything but The Divide and its road in plain grey (31 Dec 2026). Proved in the cloud. The user judged the road's length good on 29 Dec; the seam itself has no verdict yet.

## How it works
- **Where the districts stand, and the open country between them, is `one-map.md`** (31 Dec 2026). It replaced the walled passes and the seams.
- **Each district stays a map and a scene of its own.** `scripts/towns/tidesend.gd` (`scenes/grey/tidesend.tscn`) holds the one Pip is in and builds all the others
  behind him, a little a frame (`one-map.md`, "What gets built").
- **At an edge he changes hands.** The district he is in always stands with its corner at the middle of the world, so all are moved, and
  he, the camera and the water carry on. That is why no district's code has to know where it is: write it in its own metres, as before.
- **The one he has left is asleep:** still seen and solid, but nothing in it runs. Its people stand still.

This was chosen over the shared town builder (`town-builder.md`) because that only knows discs and straight streets, and The Divide's quest, people
and race all work in the map's own metres. Loading a district behind a fade was turned down because the outdoors is to be loadless (DECISIONS, 2026-12-19).

## A road with fights on it
A road with fights is **a map of its own between two districts**, joined at both ends like any other: `scripts/towns/strand_road.gd`, map `strand_road`. About 330 m of track, 48 s at a run. The user is happy with its length (DECISIONS, 2026-12-29); its bends they haven't mentioned. What stands beside it: `road-dressing.md`.
- **Each road gets a reason to leave it** (the user, 2026-12-29). Here it is "The way round": 241 m from the middle clearing by the hollow, back in past the far clearing. The hollow holds a chest (pin `loot`; what is in it isn't chosen) and the road's hardest fight, asleep: creep to the chest, or fight. Going round also misses the third fight.
- **Clearings** are the spaces on its map, 25 to 30 m across: `clearings()` gives them to the fights, nearest The Divide first. Move one on the map and what stands in it moves too.
- **Hills** are only hills in the game: he can climb out over them. On its own (`strand_road.tscn`) there is nothing beyond, so `_hill_stop()` still lets him go no more than 4 m up one,
  and `-- --check` runs him at them from everywhere. Steepness alone doesn't stop him: going slantwise he gets up 17 m (2026-12-29).
- To change its length or bends, edit `tools/town_map/maps/strand_road.json` (or draw it in the map tool) and bake it. Then run `world.py` (`one-map.md`).

## Join two districts
1. Each map needs an exit pin where the road leaves.
2. `data/town_maps/joins.json`: a row in `districts` (name, scene) and one in `joins` (`a` and `b`, each `[district, exit]`).
3. `data/town_maps/world.json`: its corner in `at` and the road in `roads`, then `python3 tools/town_map/world.py` (`one-map.md`). The district's script reads its map
   with `TownGround.read(id, joins, _corner(id))`.
4. `godot --headless --path . res://scenes/grey/tidesend.tscn -- --check` must say PASS all (under two minutes; `--check=road` runs the whole Strand road). It prints every long
   frame. `python3 tools/run_tests.py tidesend` checks that every join fits. `-- --shot=<dir>` under `xvfb-run` takes nine pictures.

## Building a district without stopping the game
Its building runs in `_raise()`, and these things keep that smooth. Leave one out and the frame it lands in is long:
- `await _breath()` between pieces. Built the ordinary way it does nothing.
- `await _apart(work)` for work that touches nothing in the scene: it goes on another thread.
- **The other thread can ask the drawing things** (a mesh, its size), and only the main one answers. `_apart` answers for a slice of each frame (`_serve`); left to the engine it is one
  answer a frame, and The Divide took 24 s to stand instead of 7 (1 Jan 2027). For the same reason a game closed with such work going hung for good: `_finish_apart` sees it out
  (`scratch/district_loading/quit_mid.tscn`).
- The ground is made solid in 32 m squares, one at a time.
- **A `NoiseTexture2D` makes its first picture on the spot** when a shader first needs it, threads or not (72 ms on crossing in, 1 Jan 2027): make it while building (`Look3DAtmosphere.warm_one`).
- **The trail's path graph is worked out again when a district moves**, which ran for 8 s after he walked in. It is now done ahead of time, for the place the district will move to (`_show_near` in `tidesend.gd`).
- **`find_children` over a whole district at every breath** costs more the more stands: keep a list from `node_added`.

In the cloud The Divide costs about 2 s of the game's own time this way and the others well under 1 s each, spread over many frames (1 Jan 2027). Not measured on the phone.

## Saving
- What a town remembers is in the player's save, in `GameState.towns`: `divide` (DivideQuest), `kart` (KartMemory), `tidesend` (which district). A new district adds a key.
- The place saved is in the district's own metres, so a save survives the towns being laid out differently.
- **Until the story reaches Tidesend it keeps saves of its own**, in `user://saves_tidesend/`, and puts the player's run back when he leaves. When the story does
  get there, drop `_try_out` from `tidesend.gd`.
- Progress from before (up to Pip Divide 13) is brought over once.
- `the_divide.tscn` by itself is for checks: it saves nothing. Play `tidesend.tscn`.

## Still to do before the Strand is dressed
- The Divide's song plays on next door.

## The hour is the whole town's
- `TadDay.hour_now()` says day or dusk from what is kept, and `tidesend.gd` (`_keep_the_hour`) gives it to the district he is in and those standing by.
  Ask it, or `TownDusk.found(town)`. Don't turn one district's light by itself, except in the scene that brings the evening.
- A district that is put by has handed in its environment, so `TownDusk` asks `_env()` for it. What all districts share (the sun in `TownEffects`, the
  rooms in `WindowRooms`) follows the awake one only.
- The first evening still keeps him in The Divide. Later ones don't: `TadDay.homeward()` is the trail and the strip in every other district.
- `TownDusk.held` is the review list's own light (an item's `light`), and wins until he leaves Tidesend.

## Gotchas
- **A district with several ways out** builds the neighbour he is nearest to, and swaps it once another is 25 m nearer (`SWAP`). New joins go at the end of `joins.json`: the check takes each district's first.
- **Some roads are under water** (2026-12-31): the Sunken Quarter's and the drain into the Sluice Works open only at low tide.
- **A sleeping body falls out of the physics** (2026-12-28): a node that isn't processed takes its solid shapes with it, unless `disable_mode` is `KEEP_ACTIVE`. The map's
  edges are left that way on purpose, or the neighbour's edge would stop him.
- **Moved solid ground is only there from the next step** (2026-12-28): `tidesend.gd` runs after the districts for that reason. Any earlier and he drops through.
- **A pattern drawn from world position jumps when a town is moved:** give the shader a `home` uniform and `move_to` fills it in.
- **`--fixed-fps` hides long frames:** time the building without it. `tidesend.tscn -- --check` fails under it too, because he outruns the building.

- What goes with Pip (his hat and bought things, Firefly) is not carried across an edge: each district builds its own Pip and its own her. `scratch/tidesend_wear/probe.tscn` walks him out and back and says what he has on either side (29 Dec: the Strand road had neither).
- **Drawn ground that stops at its edge can be seen under** (2026-12-31): from low down the hills were hollow. `TownGround._hem` carries the drawn edge down past the water. It is only drawn, and nothing stands on it. Pictures: `scratch/hill_edges/look.tscn`.
