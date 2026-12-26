# Recipe: roads, cobbles and square floors (3D)

The floor of every square, street, lane and winding road is painted by one shader that knows where all the nearby roads
and circles are. So they run into each other, round off where they meet, and fray into the grass. Code:
`scripts/road_ground.gd`, `scripts/road_ground.gdshader`; the stones and the grass colour are in
`scripts/ground_common.gdshaderinc`, shared with `m3d_toon.gdshader`.

## How it works
- `RoadGround.setup` turns the layout (`squares`, `streets`) into shapes: a circle, or a line with a width. Each says how
  far its bare earth and its stones reach, in its district's colours. Nothing is placed by hand: a new road in the layout
  gets its mouth and its worn edges by itself.
- A road carries on from the square's rim to its middle (`_arrive`). That is what makes it meet the circle. A park gets a
  trodden path, and a country lane gets a short tongue of the square's stones.
- Each patch of floor is a plain mesh on the land, bigger than the road. The shader measures the distance to every shape
  near the patch. Patches overlap, but paint the same picture where they do, so there is no seam to line up.
- `earth_dist` and `stone_dist` give the same distances in GDScript, for what may grow where.

## To change the look
- Size of a cobble: `STONE_M` in the shader. Roundness of a mouth: `MOUTH_EARTH` and `MOUTH_STONE` (also the 7 and 6 in
  `earth_dist` and `stone_dist`).
- Width of bare earth beside a street: `VERGE`. Colours: `scripts/district_look.gd`.

## Gotchas
- **Paving is drawn over the ground** (2026-12-23, 12-24): `_ground_y` is the land, and paving and trodden earth sit `RoadGround.LIFT` (8.5 cm) above it. Stand people and small creatures on `District3D.stand_y(x, z)` (a creature placed by a square gets it through `on_ground`), and add the lift to anything thin laid flat (a puddle, a rope: `PAVED` in the rope walk), or the stones bury it. `tools/stand_probe/probe.tscn -- --squares=A,B` measures soles against the floor, `clips.tscn` every body in every standing clip.
- 2026-12-23: a road's edge must fade to exactly the land's own grass, or it shows as a slab again. Change the grass in
  `grass_ground` (the include), never in one shader alone, and give a new ground material `_turfed()`.
- 2026-12-23: reading the land's height for a whole square takes 5 to 28 ms, because each corner is worked out the first
  time it is asked for. `square_steps` spreads that over frames; `slow step in chunk` in the log says when a floor doesn't.
- 2026-12-23: `dFdx` inside a branch gives sparkles at the branch's edge. Take it once at the top of `fragment` and pass it in.
