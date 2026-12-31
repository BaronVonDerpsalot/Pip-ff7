# Recipe: joining one Tidesend district to the next (THE-378)

How Pip walks from one district into another with no loading screen. For any town drawn on the map tool (`town-map.md`); Wickwater streams its own way
(`scene-builder-3d.md`). The walk today is the whole town: all eight districts and the Strand road, everything but The Divide and its road in plain grey (31 Dec 2026). Proved in the cloud. The user judged the road's length good on 29 Dec; the seam itself has no verdict yet.

## How it works
- **Each district stays a map and a scene of its own.** `scripts/towns/tidesend.gd` (`scenes/grey/tidesend.tscn`) holds the one Pip is in. When he comes
  within 95 m of a way out it builds the one beyond, a little a frame, and past 140 m it takes it down again (both further on the better quality tiers). Never more than two at once, so
  a town of eight costs the phone no more than two.
- **Between them is a pass:** each map's last 28 m past its edge, cut into a road between two banks. The two maps meet at the seam in the middle. `TownGround.PASS` and the join's own
  numbers say what the ground does there, so both sides match and neither has to know the other.
- **At the seam he changes hands.** The district he is in always stands with its corner at the middle of the world, so both are moved, and
  he, the camera and the water carry on. That is why no district's code has to know where it is: write it in its own metres, as before.
- **The one he has left is asleep:** still seen and solid, but nothing in it runs. Its people stand still.

This was chosen over the shared town builder (`town-builder.md`) because that only knows discs and straight streets, and The Divide's quest, people
and race all work in the map's own metres. Loading a district behind a fade was turned down because the outdoors is to be loadless (DECISIONS, 2026-12-19).

## A road with fights on it
The pass alone is 56 m, 8 s of running, which is no room for a fight. So a road is **a map of its own between two districts**, joined at both ends
like any other: `scripts/towns/strand_road.gd`, map `strand_road`. About 330 m of track, 48 s at a run without the passes, 56 with. The user is happy with its length (DECISIONS, 2026-12-29); its bends they haven't mentioned. What stands beside it: `road-dressing.md`.
- **Each road gets a reason to leave it** (the user, 2026-12-29). Here it is "The way round": 241 m from the middle clearing by the hollow, back in past the far clearing. The hollow holds a chest (pin `loot`; what is in it isn't chosen) and the road's hardest fight, asleep: creep to the chest, or fight. Going round also misses the third fight.
- Its two ways out must be over 235 m apart in a straight line, so that the district behind is put away before the one ahead is begun.
- **Clearings** are the spaces on its map, 25 to 30 m across: `clearings()` gives them to the fights, nearest The Divide first. Move one on the map and what stands in it moves too.
- **Hills** hold him in because `_hill_stop()` in `strand_road.gd` lets him go no more than 4 m up one. Steepness alone doesn't: going slantwise he gets up 17 m (2026-12-29). `strand_road.tscn -- --check` runs him at them from everywhere.
- To change its length or bends, edit `tools/town_map/maps/strand_road.json` (or draw it in the map tool) and bake it. Nothing else has to change.

## Join two districts
1. Each map needs an exit pin where the road leaves, on **opposite sides** (one east, the other west), with roads about as wide as each other.
2. `data/town_maps/joins.json`: a row in `districts` (name, scene) and one in `joins` (`a` and `b`, each `[district, exit]`). `half`, `rise` and `bank` change the pass.
3. The district's script reads its map with `TownGround.read(id, joins)`.
4. `godot --headless --path . res://scenes/grey/tidesend.tscn -- --check` must say PASS all (two minutes, one of them a run along the whole Strand road; it runs The Divide's Strand join). It prints every long
   frame. `python3 tools/run_tests.py tidesend` checks that every join fits. `-- --shot=<dir>` under `xvfb-run` takes seven pictures.

## Building a district without stopping the game
Its building runs in `_raise()`, and three things keep that smooth. Leave one out and the frame it lands in is long:
- `await _breath()` between pieces. Built the ordinary way it does nothing.
- `await _apart(work)` for work that touches nothing in the scene: it goes on another thread.
- The ground is made solid in 32 m squares, one at a time.

In the cloud The Divide, people and all, takes 4 s to build this way, with most frames under 33 ms and one of 67. Not measured on the phone.

## Other kinds of join
Only the pass is built. Each of these is a change to `TownGround._cut`, and the seam and the handing over stay as they are:
- **A street:** a low `bank` and a wide `half`, with houses along it.
- **An estuary:** a negative `rise`, and the road on it a bridge. `_cut` keeps the pass dry, so that part has to go.
- **A cave:** the pass with a roof piece over it. It would hide the next district best.

A cliff or a creek may run off a map's edge anywhere the pass isn't: `keep` says how far to each side of it the banks go on.

## Saving
- What a town remembers is in the player's save, in `GameState.towns`: `divide` (DivideQuest), `kart` (KartMemory), `tidesend` (which district). A new district adds a key.
- The place saved is in the district's own metres, so a save survives the towns being laid out differently.
- **Until the story reaches Tidesend it keeps saves of its own**, in `user://saves_tidesend/`, and puts the player's run back when he leaves. When the story does
  get there, drop `_try_out` from `tidesend.gd`.
- Progress from before (up to Pip Divide 13) is brought over once.
- `the_divide.tscn` by itself is for checks: it saves nothing. Play `tidesend.tscn`.

## Still to do before the Strand is dressed
- The Divide's dusk (Tad's evening) belongs to The Divide, so the pass is shut until Pip has been to bed. The hour should belong to the whole town.
- The Divide's song plays on next door.

## Gotchas
- **A district with several ways out** builds the neighbour he is nearest to, and swaps it once another is 25 m nearer (`SWAP`). New joins go at the end of `joins.json`: the check takes each district's first.
- **Some roads are under water** (2026-12-31): the Sunken Quarter's and the drain into the Sluice Works open only at low tide. `--join` turns the tide to low first.
- **A sleeping body falls out of the physics** (2026-12-28): a node that isn't processed takes its solid shapes with it, unless `disable_mode` is `KEEP_ACTIVE`. The map's
  edges are left that way on purpose, or the neighbour's edge would stop him.
- **Moved solid ground is only there from the next step** (2026-12-28): `tidesend.gd` runs after the districts for that reason. Any earlier and he drops through.
- **A pattern drawn from world position jumps when a town is moved:** give the shader a `home` uniform and `move_to` fills it in.
- **`--fixed-fps` hides long frames:** time the building without it. `tidesend.tscn -- --check` fails under it too, because he outruns the building.

- What goes with Pip (his hat and bought things, Firefly) is not carried across a seam: each district builds its own Pip and its own her. `scratch/tidesend_wear/probe.tscn` walks him out and back and says what he has on either side (29 Dec: the Strand road had neither).
- **Drawn ground that stops at its edge can be seen under** (2026-12-31): from low down the hills were hollow. `TownGround._hem` carries the drawn edge down past the water. It is only drawn, and nothing stands on it. Pictures: `scratch/hill_edges/look.tscn`.
