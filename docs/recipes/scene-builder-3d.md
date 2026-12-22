# The shared 3D scene builder (THE-178, THE-70)

How a region's 3D world is made from the map board, and how to change it. The Lantern Market test's own notes (sizes, streaming, gotchas) are in `lantern-market-3d.md`; they all still hold, because the builder is that test's machinery.

## The pieces
- `tools/map_board/specs/<region>.json`: the board's scene spec (districts, centre and tails, joins, gates, overworld roads; each scene's shot, kind, env and props). Written as in `region-specs.md`.
- `tools/district3d/<region>_hand.json`: what the board does not say. District origins and heights, tail directions, bends for long gate streets (`gate_via`), hand-laid districts (`hand`, e.g. `lantern_market_hand.json`), which painted interior each indoor scene's door opens, the two roads out, and extra placements per scene (`extra`: creatures, ponds, kit pieces; `drop_shapes` drops board shapes by index).
- `tools/district3d/layout.py <hand file> [--png plan.png]`: reads both and writes `data/districts/<region>.json`. Prints the counts, board scenes left out, joins left out and props it could not place; FAIL lines (overlapping squares, streets through squares, no room) exit 1. `--png` draws a top-down plan.
- `scripts/district_3d.gd`: the builder. Reads the data, streams squares and streets as chunks, walks Pip, doors, barks, minigame hosts, exits. `scripts/wickwater_3d.gd` (`scenes/wickwater_3d.tscn`) is the whole region; `scripts/lantern_market_3d.gd` builds one district of the same data (`district_only`) and keeps the THE-196 probes.

## How a board scene becomes 3D
- The district's centre is a big square at its origin; each tail is a spoke. Gate tails point at the district they lead to; the rest share the gaps, in spec order. A tail scene past a gate's square turns 60 degrees aside, so the gate keeps a straight run.
- An outdoor scene is a square: radius 15 (wide), 11 (mid) or 8.5 (close), centre 22, or bigger when its board shapes need room to walk round (their reach plus 4.5 m). A 24 m street joins it to the scene before it. Gate tails are laid first, so the way to the next district is never crowded out. Kind sets the dressing: plaza, junction and lane get a ring of houses, paving, lamps and bunting; yard gets houses and fences; clearing gets a ring of trees and grass.
- An indoor scene (env int) is a violet door on the rim of the square before it, cutting to a painted interior.
- Props: the board's words become kit pieces round the square (stall gets a frog stallholder and a bark; house-like words and lamps are already in the ring). Its shapes (block, cyl, roof, with @x:z, ^y, row, grid) are drawn as plain toon shapes, turned so the scene's way in (local +z) faces the street Pip arrives by, and they block Pip when they stand on the ground. A ground block 2.5 m tall and 4 m long or more is a building: it becomes a house model (inn from 9 m wide, shop from 6 m, else single) and a roof sitting on it goes with it. If the shapes stand in a street's mouth, the whole set swings round the centre until the mouths are clear (or as clear as they get).
- Doors go on the rim after the shapes, clear of street mouths, shapes and each other; props are placed after the doors.
- Joins become streets when the two squares are under 55 m apart and nothing is in the way. Gates become streets between districts; longer than 70 m they are country lanes (hedges, trees, lamps, no houses).
- Overworld roads become exits: a red arch, a bar across the road and a label; Talk there leaves for `exits.<road>.to` in the hand file (Wickwater: main back to the Prologue overworld (`prologue_overworld.tscn`), second to the end card). Pip starts 6 m inside the main road.

## Free CC0 props (THE-198)
- `assets/props_cc0/polyhaven/` holds 14 Poly Haven models (crates, barrels, buckets, baskets, benches, tables, stools, planters, lanterns), 3 MB in all, licences in `assets/props_cc0/LICENSES.md`. Add more with `python3 -I tools/fetch_polyhaven.py <out dir> <id>...` (1k glTF, one 512 px colour texture; the toon shader reads nothing else). CC0 only.
- They are off by default. `scenes/lantern_market_3d_cc0.tscn` (or any district scene with `-- --cc0`) dresses Market Square only: goods round each stall (`_cc0_stall`), cc0 clusters instead of the plain barrels (`_cc0_cluster`), and a ring of benches, planters, tables and lanterns (`_cc0_square`). The plain scene is untouched, so the two can be compared.
- The cloud proxy allows `api.polyhaven.com` and `dl.polyhaven.org`; quaternius.com pages load but the packs are Google Drive FBX, poly.pizza is refused.

## Walk area and exits (the design call)
Pip walks where the squares' discs and the streets' capsules are, minus blockers (houses, stalls, props, people, shapes). There is no drawn walk polygon: the layout is the walk area, so it can't drift from what is built. Exits are streets: every way out of a square is a street mouth, and a street that ends at a point is a gate (an arch into the next district) or a region exit. Heights: a square has `y`, a street runs `ya` to `yb`; raised squares stand on a mesa, raised streets on a causeway (a ramp when the ends differ), and a district may carry a climb (the Lantern Market's stair slope).

## Change something
- Move a district or a tail: edit the hand file (`origin`, `tail_angles` by the tail's first scene key), run `layout.py`, check its output says OK, commit the hand file and the regenerated data together.
- Add a scene: add it on the board and to the spec, run `layout.py`.
- A hand placement: `extra."<District>:<key>".place` with `at` in the scene's own coordinates (camera at +z), turned with the square like the board's shapes.
- Never edit `data/districts/*.json` by hand.

## Check
- `python3 tools/district3d/layout.py tools/district3d/wickwater_hand.json`: OK, plus notes.
- `godot --headless --path . res://scenes/wickwater_3d.tscn -- --probe`: builds every chunk, flood-fills the walk area from the overworld road on a 0.5 m grid, and checks every square, street, door, exit and minigame host is reachable, the 9 gates are streets, the hall stands on the hill, then walks Pip with streaming from the road into the Lantern Market. Prints PASS or FAIL lines.
- `res://scenes/lantern_market_3d.tscn -- --probe` (15 minutes headless) and `-- --build-only` (quick) still test the Lantern Market alone.
- `res://scenes/wickwater_3d.tscn -- --ground` (headless, seconds): builds every chunk and fails if two flat ground pieces (boxes or discs 0.2 m thick or less) sit within 2.5 mm of one height over the same ground, then checks the lamps are all on at the `night` light and off by day.
- `--shot=<dir>` on `wickwater_3d.tscn` takes one picture per main square (needs a display).

## Elevation and open walking (THE-208)
- Heights: `tools/district3d/wickwater_hand.json` has `"elev": {square id: metres}`; `layout.py` sets each square's `y` and every street between squares ramps from one end's height to the other's. A rise of 1.2 m or more on a street becomes a stair flight (0.3 m a metre, centred on the street), smaller rises a gentle ramp. Up to 6 m stands on the smooth terrain; above that it is the old mesa and causeway (Committee Hall).
- `scripts/district_terrain.gd` answers `height(p)` for Pip, the camera, props and the ground mesh: inverse-distance weighting from every square and street rim (paving exact, land between smooth), rolling hills in the meadow, pond bowls and the mountain rim. The ground is drawn in 48 m tiles from the same function; the old flat plane sits 0.6 m below it.
- Open walking: a subclass sets `open_walk = true` in `_setup` (Wickwater does). Pip walks anywhere inside the boundary circle (enclosing every square and street, plus a belt of trees and a rising rim). The land between is "meadow" chunks of 40 m, streamed like squares, with trees, rocks and ponds as blockers; they keep clear of squares and streets. Mesas and causeways stay cliffs: only their own square or street opens onto them.
- Probes: `wickwater_3d.tscn -- --terrain` (heights match, no cliffs, stair flight walked, reachability, boundary) and `-- --terrain --meadow` (also builds all meadow cells and flood-fills the whole circle, then walks a grass route with streaming). Pictures: `-- --shot=<dir> --terrain-shots` (needs a display; `xvfb-run` and Mesa work in the cloud).
- Gotcha: a packed array pulled out of a Dictionary with `as` is a copy; `(d[k] as PackedInt32Array).append(x)` does nothing. Read it, append, assign back.
- **Ground you can't see** (2026-12-21, THE-239): `_ground_y` (what Pip and props stand on) and the drawn land are built by separate code, so a change to one can leave props on an invisible hill. After any change to climbs, mesas, causeways, the terrain or the skyline, run `res://tools/ground_match/probe.tscn -- --nocap` (headless, 10 s): it drops a ray every 5 m over the region and lists each spot where the two differ.
- Gotcha: a greedy "steer at the waypoint" autopilot wanders round tree clusters for minutes; the terrain probe routes over the flood grid (breadth first, a waypoint every 2 m) instead.

## Gotchas
- Flood-filling cell by cell over every def or every blocker is far too slow in GDScript for a region; rasterize each def's and each blocker's bounding box instead (seconds).
- A headless autopilot steering straight at a waypoint circles round a big round blocker (the Organ's pond) for minutes without being "stuck": route probes along street mouths, and check the walk ends near its goal, not only that it never stalled.
- Board shapes are laid out for a painting, not for walking: a stage across a gate street's mouth or a hut over a door passed the board but blocked Pip. The flood fill finds these; `layout.py` now swings shapes and places doors round them.
- `layout.py` checks streets against squares but not streets against streets; two link lanes may cross, which is harmless (both are walkable).
- The board's `gates` name scenes; a gate end in a hand-laid district needs a `gate_points` entry, because its scene may be a street there, not a square.
- **Flat ground needs its own height per piece** (2026-12-19): a street's paving and a square's paving both topped out at 0.100, so where a street met a square the floor sparkled in radial stripes (z-fighting). `_ground_level(id)` colours touching squares and streets, each level 3 mm higher, inside fixed bands (square dirt, street dirt, square paving, street road). Any new flat ground piece must go through a level or the `--ground` probe fails it.

## Lakes (THE-234)
- `lakes` in the hand file: `[{id, name, away, from, r, beach}]` puts a lake beyond square `from`, in the direction from square `away` to `from` (Wickwater: Lantern Lake past Lantern Launch, r 62, so 124 m across). `layout.py` writes `lakes` (centre, r, `shore` = a beach spot facing the water for a skimming spot to stand on) and gives `from` an `open_arc`, so its house ring leaves the lake side open.
- The terrain makes a bowl (`Terrain.ponds` with `lake: true`, flatter inside 0.85 r), one flat water disc (`lake_water.gdshader`, one draw call) is drawn for good, trees keep out, and a circle blocker of 0.9 r stops Pip wading in. The terrain probe checks the lake centre is unreachable and the shore reachable; `-- --shot=<dir> --terrain-shots` adds `lake_shore` and `lake_from_jetty`.
- `_ground_y` follows the land below 0 (it used to stop at 0, so Pip hovered over hollows and shores), Pip stops where the water is over 0.12 m deep (`_in_deep_water`), and ground tiles with a shoreline use 2 m cells so the drawn bank matches `height(p)`. A square by the shore keeps its level.
- Gotcha (2026-12-21): a raised street running within a few metres of a square at another height makes a bank too steep to walk (OC.d1 at 2.5 m beside OC.e1 at 0: 1.05 m a metre). The terrain probe samples every 4 m, so it can miss one until the boundary circle moves the grid. Lowering the raised end in `elev` (OC.d1 is now 1.5) fixes it.
