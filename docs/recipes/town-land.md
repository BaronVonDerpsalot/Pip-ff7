# Recipe: natural landscape in a Tidesend district

Ponds, an estuary, streams, cliffs and a cave you can run through. First built in The Divide (THE-377, 2026-12-28). Draw the features before the
houses where you can (`build-a-part.md`, step 3). Code: `scripts/towns/town_ground.gd` (heights, still water), `scripts/towns/town_rock.gd` (cliffs and
caves), `_landscape()` in `town_dressing.gd` (planting). Loose rocks, gravel and shrubs: `town-scatter.md`.

## What the map file can say
Each is an entry in `data/town_maps/<id>.json`. The map page can't draw the ones marked * yet: write them in by hand or by a script.

| Entry | What it makes |
|---|---|
| shape on `water`, `mud`, `land` | the tide's water, mud that is bare at low tide, an isle. An estuary is all three |
| shape on `pond` *, with `h` | water that never moves, `h` metres up. The bank is brought to just over it all round |
| shape on `nebula`, `late`, `h` 0 | a nebula pool, knee deep, on level ground (`nebula-pools.md`) |
| way of kind `stream` *, with `h` and `to` | runs level at `h`, then drops to `to` over its last 5 m. Goes under a street through a pipe |
| shape on `cliff` *, with `h` | a block of rock with turf on top at `h`. Optional `cave` {w, tall, line} right through it, and `brook` {w, line, to} over its edge |
| way with `climb` * (0 to 1) | a boardwalk up a cliff: at the top by that share of its length |
| way with `over: "bridge"` * | a street that is now over water: planks, rails and piles |
| shape on `sand` *, over the edge of the `water` | a beach (`town-map.md`, "A beach") |
| `side` * (1 or -1) on a street | houses on that side only |
| `late: true` * | added after the district was dressed: every tree and boat that isn't in its way stays where it stood |

## Up and down
All optional, so a map without them is as flat as it was. Heights are metres over an ordinary street.

| In the map | What it does |
|---|---|
| `z` on a way: one height for each point as drawn | the street climbs, and the ground is cut or filled to it. A bridge with `z` leaves the ground alone |
| `h` on a `space` | a square up on a terrace |
| `run` on a `high` shape | metres its slope takes (18 if left out). Small is a bluff |
| `z` on an exit | how high the road leaves the map. `world.py` carries it on into the country outside (`one-map.md`) |
| `h` on a building | how tall it is |

- Keep the lap at about one in six or gentler. Pip walks up to 52 degrees and steps 0.45 m.
- Where two ways meet, give both the same height there, or there is a step nobody can climb.
- To pass under a way it needs `up`, not `z`: only a raised way counts as a roof as well as a floor.
- A path over the mud needs a `mud` shape under it, or it lies on the deep bed under water.
- A bridge beside dry ground cuts the ground dead at its edge. Where nothing is under it, make it a street.

## Adding some to a district that is already built
1. Draw drafts over a picture of the game from above, and measure them against what must survive: `scratch/divide_land/` (`above.gd`, `check.py`).
2. `scratch/divide_land/layout.tscn` lists where every model stands. Run it before you start and compare after: only what the new land covers may change.
3. Add the shapes with a script that leaves the drawn lines alone (`into_map.py`). A district the user has hand-tuned is never baked again.
4. Check: `the_divide.tscn -- --check=land` runs the climb, the cave both ways and the isles, and pushes at every edge, wall and bank. Then the roads, `rest`, `quest`,
   `folk`, and `tidesend.tscn -- --check`. Pictures: `scratch/divide_land/views.tscn`.

## Gotchas
- **Ground poking through a road** (2026-12-31): a road is a strip laid from sample to sample, so a hump between two samples stood up through it and Pip
  caught his feet. The drawn and solid ground is now put down a few centimetres wherever that would happen (`TownGround._under_ways`); `height()` is unchanged.
- The ground has one height at each spot, so a cliff and a cave are separate solid pieces. `stand()` and `can_walk()` have to be told how high he is; left out, they mean the top.
- Quest scenes are framed by trees, and one list of random numbers places them all. Anything new draws from its own list, and asks `water_before()` and `ways_before` where the
  old dressing asks. Moving one random draw to before another call that also draws moved every boat.
- A stream cut right beside a road left a bank Pip could step off and then couldn't step back up from (his step is 0.45 m). It now stops 0.8 m short of a street.
- The check used to allow steps he can't really climb (0.62 m); it now uses his own.
- Looking at the whole ground in one frame costs about 90 ms, seen as a hitch by whoever walks over from the next district. Look only round each pond.
- The cave has no real lamps: its corners carry how near a jar is, and the shader glows by it. The jar model hangs from its top, so stand it a jar's height up.
- `tidesend.tscn -- --check` times real loading against game seconds, so run it by itself: beside three others it runs out of time and fails with no slow frame.
