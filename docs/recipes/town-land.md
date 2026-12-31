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
| way of kind `stream` *, with `h` and `to` | runs level at `h`, then drops to `to` over its last 5 m. Goes under a street through a pipe |
| shape on `cliff` *, with `h` | a block of rock with turf on top at `h`. Optional `cave` {w, tall, line} right through it, and `brook` {w, line, to} over its edge |
| way with `climb` * (0 to 1) | a boardwalk up a cliff: at the top by that share of its length |
| way with `over: "bridge"` * | a street that is now over water: planks, rails and piles |
| shape on `sand` *, over the edge of the `water` | a beach (`town-map.md`, "A beach") |
| `side` * (1 or -1) on a street | houses on that side only |
| `late: true` * | added after the district was dressed: every tree and boat that isn't in its way stays where it stood |

## Adding some to a district that is already built
1. Draw drafts over a picture of the game from above, and measure them against what must survive: `scratch/divide_land/` (`above.gd`, `check.py`).
2. `scratch/divide_land/layout.tscn` lists where every model stands. Run it before you start and compare after: only what the new land covers may change.
3. Add the shapes with a script that leaves the drawn lines alone (`into_map.py`). A district the user has hand-tuned is never baked again.
4. Check: `the_divide.tscn -- --check=land` runs the climb, the cave both ways and the isles, and pushes at every edge, wall and bank. Then the roads, `rest`, `quest`,
   `folk`, and `tidesend.tscn -- --check`. Pictures: `scratch/divide_land/views.tscn`.

## Gotchas
- The ground has one height at each spot, so a cliff and a cave are separate solid pieces. `stand()` and `can_walk()` have to be told how high he is; left out, they mean the top.
- Quest scenes are framed by trees, and one list of random numbers places them all. Anything new draws from its own list, and asks `water_before()` and `ways_before` where the
  old dressing asks. Moving one random draw to before another call that also draws moved every boat.
- A stream cut right beside a road left a bank Pip could step off and then couldn't step back up from (his step is 0.45 m). It now stops 0.8 m short of a street.
- The check used to allow steps he can't really climb (0.62 m); it now uses his own.
- Looking at the whole ground in one frame costs about 90 ms, seen as a hitch by whoever walks over from the next district. Look only round each pond.
- The cave has no real lamps: its corners carry how near a jar is, and the shader glows by it. The jar model hangs from its top, so stand it a jar's height up.
- `tidesend.tscn -- --check` times real loading against game seconds, so run it by itself: beside three others it runs out of time and fails with no slow frame.
