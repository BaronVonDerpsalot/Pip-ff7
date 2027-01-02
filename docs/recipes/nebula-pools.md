# Recipe: nebula pools, and the paint on Pip's feet

What they are for: `docs/plans/tidesend-wilds.md`, "Wonders". The cards are THE-455 and THE-462. The Divide has two: one by Loft Walk with children
playing in it, and a quiet one behind Tanners' Back. The user wants them "more often than a one off", but not every puddle. A test pool stands in
`scenes/grey/nebula_pool.tscn` (Review item 353, or F1, Minigames and fights, "Nebula pool"). Talk swaps night and day, Run swaps a close camera
for the game's own distance, and Fart held for a second times it.

- `scripts/wonders/nebula_pool.gd` is a pool: `NebulaPool.make(reach, shore)`, where `shore` gives metres in from its edge. `splash` makes rings.
- `scripts/wonders/nebula_feet.gd` is the paint on him: `NebulaFeet.on(model, world)`, give it `height` and `in_pool`, call `dip` while he
  wades. `WEARS` (300 s) is how long he wears it, `TRAIL` (45 s) how long a print lies there. His model isn't changed: the coat is one more pass
  after his ink line, and finds his legs from where the bones are.
- **Another one in any Tidesend town:** draw a shape on the map's `nebula` layer (`"h": 0, "late": true`) on level ground off the lanes, and bake the one
  map again (`one-map.md`). The ground dips by itself (`TownGround._hollow`), grass and rocks keep out, and `scripts/wonders/nebula_pools.gd` does the
  water, the paint, the splashes and the time of day. `scratch/nebula_divide/scan.tscn` lists level, open spots.
- **The children** are `scripts/wonders/nebula_play.gd`: who they are (`CAST`), which pool (`POOL`) and the jumping. Their lines are `dv_splashers…` in
  `lines/divide.txt`. `scratch/nebula_divide/play.tscn` plays all of it with real presses and keeps pictures (`-- --out=<dir> [--night]`).
- Both take `set_night(1 to 0, sun_way)`. Night glows, day glints. All the paint shares `nebula_paint.gdshaderinc`.
- **No bloom.** The game runs without it, and a full-screen pass would cost far more than the pool. Each flash's halo and its red, green and blue
  split are painted into its own little square (`nebula_glint.gdshader`), and a flash that is out has no size.
- **How bright by day:** `gain` in the glint shader (the big flashes), `glitter` in the pool's (the shards).

## Measuring
`godot --path . res://scenes/grey/nebula_pool.tscn -- --measure` looks low over the water with the pool filling the picture, times the graphics
card with everything, without the pool and without the feet, by night and by day, prints it and keeps it in `user://nebula_gpu.txt`. Only the
user's laptop can answer it. A cloud run proves that it runs; its numbers mean nothing.

`-- --film=<dir> [--time=day] [--at=pool|walk|close|feet|game] [--only=40,90]` with `--fixed-fps 30` saves stills.

## Gotchas
- **A new thing on a map must not move the old ones** (2027-01-01): `TownScatter` and the crowd draw from one run of random numbers, so a question asked
  before a draw moves every rock after it. Leave things out after their numbers are drawn (`_in_a_pool`), and bring people out last.
  `scratch/nebula_divide/layout.tscn -- --out=<file>`, with and without the shape, says what moved.
- **The talk camera can end up under a walkway** (2027-01-01): `frame_two` only asks whether it can see. `NebulaPlay.look` also keeps clear of boards.
- **Flashing** (settled 2027-01-01, THE-462): no more than 3 flashes a second over any quarter of a 10 degree window (WCAG 2.3.1). Film it with
  `--film=<dir> --png --bare` and add `--run`, `--spin` (the camera stick held over), `--time=day`, `--at=game` or `--plain` (the control), then run
  `python3 tools/flash_check.py <dir>`. `--bare` makes the land one grey, or the ground going past is counted too.
  Before: the shards flashed over 84 to 96% of a window while he moved, against 5 to 40% without them. An earlier count of 2 had missed it.
  Three things keep it down, so don't undo them: shards thin out the faster the picture slides (`NebulaPool._steady`) and all blaze when it is still,
  rings come no closer than `RING_GAP`, whoever makes them, and a ring has one crest. Now 5 to 18% at worst, by day and by night, running and turning.
- **In the town the walls count, not the pool** (2027-01-01): a pan across The Divide's planks and shingle marks 60% of a window by itself. Look at where the marks are
  before blaming the pool.
- **At the game's own camera distance** (12 m) his feet are a few pixels: the trail and the light on the ground carry it there, not the coat.
- **A picture's 256 greys show as dashes** in threads this thin, so the night's threads come from worked-out noise.
- **Compatibility** takes colours as shown, not as light: everything goes through `shown(colour, OUTPUT_IS_SRGB)`.
