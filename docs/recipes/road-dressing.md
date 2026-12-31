# Recipe: dress a road between two Tidesend districts (THE-403)

What stands beside the road between one fight and the next. First done on the Strand road (2026-12-30), at the user's word: "I'd dress the way between
first, as that covers more places in one go." The road's shape and joins: `district-joins.md`. Its fights: `road-fights.md`. The look itself: `tidesend-look.md`.

## How it works
`RoadDressing` (`scripts/towns/road_dressing.gd`) is `TownDressing` for a place with no houses. A road is cut into **stretches**, each with a **mood**:

| Mood | What it is |
|---|---|
| `kept` | near a district: jar lamps on a string, a rope fence, flower boats, benches |
| `oaks` | great oaks both sides that meet overhead, ferns, fallen logs |
| `toll` | oaks and cypresses, stones, crates: room for one odd building |
| `shore` | few trees, driftwood, nets, crab pots, lamps again |
| `deep` | dark and close, toadstools up to Pip's shoulder |
| `hill` | open and sunny, stones and drifts of flowers |

On top of that come a few **things** there is only one of, with words on a sign if wanted. The wood behind, the reeds and the grass are the town's own.

Each mood names its own trees (`kinds`), and some of the wood behind is swapped for others (`WOOD`). The kinds beyond oak and cypress are
`willow`, `birch`, `blossom_tree`, `rowan`, `snag` and `stool_tree` in `tools/plank_kit/road.py`.

## Things to find off the road (THE-436)
`FINDS` in `strand_road.gd` is one thing to wear to a stump: [item, where on the map]. Walking up to it picks it up, and puts it on him if he
has nothing there. A new one is a model in `posy.py`, its `[item.*]` in `lines/menu.cfg`, and a line in `FINDS`. The road's `-- --check`
says whether each is dry, off the way and can be walked to. Pictures: `scratch/strand_loot/look.tscn` and `wear.tscn`.

## Dress another road
1. In its script (like `strand_road.gd`): `STRETCHES` and `THINGS`, in metres along each way from the map's edge. Leave out the clearings.
2. Name its clearings in `_earth()`, so they are trodden bare. Nothing solid stands within 3.5 m of one: the fight's camera is there.
3. A new mood is one row in `MOODS`. A new model is a function in `tools/plank_kit/road.py`, then `python3 tools/plank_kit/build.py road` and an import. A solid one needs its size in `FLAT`.
4. Look at it: `scratch/road_look/walk.tscn` takes a picture every few metres (its header has the settings). Then `-- --check` on the road, and
   `scratch/road_fights/in3d.tscn` with `--only=0` to `3`, for what is behind each fight.

A district that is still plain but extends `strand_road.gd` (the Strand) puts the plain drawing back with the overrides at the top of `strand.gd`.

## Gotchas
- (2026-12-31) `loft`'s list of colours goes round the rings, one a strip, not up them: for bands, call it once a band.
- (2026-12-31) A smooth cushion of leaves in any colour but green reads as a toadstool. Blossom is green heaps with white flowers on them.
- (2026-12-30) A square of earth drawn from its outline alone comes out as patchy grass, because "how far inside the lane" is only known at its corners. `TownGround.trodden` puts rings of corners inside.
- (2026-12-30) A model that is all leaves has no ink line, and its `ink` comes out of the file as an empty node, not a mesh.
- (2026-12-30) Ferns in the trees' green vanish in the grass. They wear a cooler `wash`.
- (2026-12-30) Pictures cost far more than building here (the road builds in 4 s, a picture at 1280 by 720 takes about 5): two frames a picture, three runs side by side.
- Budget: about a million triangles in the busiest view, against the town's two.
