# The town map tool: lay a town out from above

For drawing or changing a district's ground before it is built in 3D. Why it exists and what comes next: `../plans/town-map-tool.md`.
The page: https://claude.ai/artifact/AwpyhEqTX3pBkYW3pxb9rG (wgv's artifact). Source: `tools/town_map/`.

## What is where
| File | Holds |
|---|---|
| `maps/<district>.json` | The first draft, in metres: `shapes` (water, mud, land, high, space), `ways` (a line with a width, a kind and when it is open), `pins` (exits, buildings) |
| `geo.js` | Curves, houses, walks, warnings. No page in it, so other tools can use it |
| `app.js`, `town.css`, `index.html` | Drawing, dragging, the panel, undo, saving |
| `lap.py` | Says whether a baked district can be raced round ("Every district holds a lap", below) |
| `test.js` | `NODE_PATH=$(npm root -g) node tools/town_map/test.js [shots dir]`, must say PASS all (about 15 s) |

## Rough drafts to pick from
`tools/town_map/drafts/` makes several drafts a district in the same format, so a picked one goes straight to `bake.js` (THE-427: Tidesend's other six districts, 31 Dec 2026).
1. `python3 tools/town_map/drafts/tidesend.py <dir>` writes them. The big natural things (rock outcrops, boulders, gravel, thickets) are in `nature()`; each district's own small scatter is in `page.py`.
2. `NODE_PATH=$(npm root -g) node tools/town_map/drafts/bake_all.js <dir>` bakes them, scatters the small stuff and names any rock or thicket that sits on a street. Then `lap.py` on each file in `<dir>/baked/`.
3. `python3 tools/town_map/drafts/page.py <dir> <out.html>` builds the picking page. It stops if a draft has no lap.
4. The picked one: `python3 tools/town_map/drafts/tidesend.py --map reach B` writes `maps/reach.json`. From then on that file is the map. Bake it with `bake.js`.

## A plain district
`scripts/towns/plain_district.gd` walks any baked map in grey, natural things and all: a scene with that script and `map` set (`scenes/grey/market.tscn`; the dressed ones extend `looks_district.gd`, `district-looks.md`).
- `<scene> -- --check=low` (or `mid`, `high`, `land`) runs to every named place and along every open way, both ways, at that tide. One part takes 10 to 90 s, so run four side by side.
- `--shot=<dir>` takes the pictures listed in the map's `shots`: [name, x, y, facing x, facing y, tide].
- Heights: `town-land.md`, "Up and down". Joining it to its neighbours: a row in `joins.json` and its place in `world.json`, then `tools/town_map/world.py` (`one-map.md`; run that after any change to a district's map), then `tidesend.tscn -- --around=<district>` walks out and in again all round it.
- `lap.py` doesn't count paths that only low tide uncovers, so the Sunken Quarter fails it; its lap was measured on the draft.
- **A road out that joins nothing is blocked by something in the world**, never by a message that it isn't built (DECISIONS, 2026-12-31). The town
  does it by itself: any exit with no row in `joins.json`, bar the one he starts from, gets a wall of murk 12 m short of the edge (`TownGround._stop`). `says`
  on the exit's pin is the line he gets when he runs into it. Add the join and the wall is gone.
- **Gotcha** (2026-12-31): a way that can be run from end to end may still be one he can't get onto. The Floating Market's boats lay 2.5 m under
  their bridge and every check passed. The check now asks that every open way can be walked to from a road in, at its own height.
- **Gotcha** (2026-12-31): a railing can be drawn where it isn't felt. No check sees that, so look at a picture of every place where one way opens off a bridge.
- **Gotcha** (2026-12-31): the lap rule pulls every district towards an oval. A road that crosses itself, folds back or hangs off one long street passes it too.

## Read what the user has drawn
His changes live in the page's own database, never in the repo by themselves. Read `maps/divide` with `db_get` (slug
`5089fa8b-8a5d-47eb-9905-30fc9dae6e69`): `json` is the whole map in the same format as the file. No document there means he hasn't changed
anything. `versions/` holds the copies he kept by name. `maps/divide.json` stays as the first draft, which the page can go back to.

## Walk round it
1. Save the document's `data` (or the map itself) to a file, then `NODE_PATH=$(npm root -g) node tools/town_map/bake.js <file> data/town_maps/divide.json tools/town_map/maps/divide_try.json`.
   The last file holds paths of ours to try (the Loft Walk). They are not on his map: leave it out once he has drawn his own or said no.
   An entry there with the id of a way he drew changes that way instead of adding one: the Jammed Gate (`w12`) is 10 m wide that way, for racing.
   It writes the curves, the same houses the page shows, and the page's walking times to check against.
2. `godot --headless --path . res://scenes/grey/the_divide.tscn -- --check` walks every road at every tide and with the gate freed: must say PASS all (about a minute; `--check=low,mid`,
   `--check=high,freed`, `--check=rest` and `--check=land` side by side are quicker (all four: a part run says PASS all for that part only; `land` is the cliffs and caves), with `--fixed-fps 60` before `--path`).
   The Divide's people, quest, shop and callers are not in the plain run: `--check=folk`, `quest`, `shop`, `trouble`, one at a time.
   `-- --shot=<dir>` under `xvfb-run` takes twelve pictures.
3. In the game: F1, Minigames and fights, "The Divide" (that opens `tidesend.tscn`, with the next district joined on: `district-joins.md`). Talk turns the tide, frees the gate at either end, and rides the ferry.

`scripts/towns/town_ground.gd` answers how high the ground is and where Pip may walk, for any drawn shape and any tide; `scripts/towns/grey_town.gd`
is the scene in plain grey, and `tidesend_town.gd` dresses it (`tidesend-look.md`). It is separate from the town builder (`town-builder.md`) on purpose, so nothing in Wickwater changed. The builder takes `TownGround` over
once he likes the layout.

## A beach
`maps/strand.json` (Spawnbury's Strand, `scripts/towns/strand.gd`) is the first. Draw a `sand` shape over the water's edge, from a few metres inland to as far out as
the low tide should bare. `sand`, `side` and `climb` are only in the file so far: the page keeps them but can't draw them.
- The sand goes on 6 m past its drawn edge, under the low tide (`APRON`), so that there are shallows to paddle in at low too.
- It goes down 5 cm a metre (`BEACH` in `town_ground.gd`) to a flat bottom (`FLATS`): about 4 m of dry sand at high tide, 27 m at the middle one, and all of it at low. A map with no `sand` on it is untouched.
- He may paddle 25 cm deep (`PADDLE`) and no deeper. When the tide comes in on him it walks him back up at 8 m/s (`_wade` in `grey_town.gd`), round rock and houses, never lifting him.
- A `land` shape out on the sand is a bar that stays dry and is only reached at low.
- `strand.tscn -- --check=low`, `mid`, `high`, `sea` and `land` side by side take about a minute.
- **A pier over sand** is railed; its sides are boarded down to the sand until there is room to walk under. Without the boards he walked in under a deck he couldn't step up onto.

## Every district holds a lap
The user's rule (DECISIONS, 2026-12-27): any district's shape must be easy to turn into a racetrack. Firm for Tidesend, the default
for later parts, and Wickwater stays as it is. It is about the shape: it doesn't mean every district gets a race.

After a bake: `python3 tools/town_map/lap.py data/town_maps/<id>.json [picture.png]` finds the best lap and says PASS, or FAIL and
where. `--all` lists the others, `--test` checks the tool. The numbers are at its top, start from `../plans/kart-racing.md`, and are working
defaults until somebody has raced on them:
- **One closed loop of 500 to 700 m** of streets and bridges. It may need a quest finished first (a gate freed), never a tide, a ferry or a mud path.
- **10 m clear** between house fronts, or house and water. The street drawn on it can be narrower: things that can be hidden on race
  day may stand in the outer strip. Pinches may add up to 20 m, never under 6 m. A bridge counts at its own width.
- **One bend tighter than 6 m** at most.
- **Side streets meet it at a mouth**, so a barricade can close each. The tool counts them.

Look at these yourself, since the tool can't: a slope where it climbs, never real steps; about 3 m clear under anything that crosses
over; nothing solid in the 10 m that can't be hidden.

The Divide on 2026-12-27: 621 m by West Front, Under the Bluff, Quay Steps, Ledge Lane and the freed Jammed Gate. It passes since the gate went from 6 m to 10 m wide.
`maps/divide_try.json` also widens the Mud Cut from 3.5 to 5 m, as the race's short cut. His own drawing is untouched. At 6 m and over the bake drops houses beside it.

## Change the page
Run the test, then publish the five files to the same slug, keeping the paths. Never write `maps/divide` in the database: it is his.
Keep `format: 1` readable, or convert it on load.

## Solid ground, and paths over paths
`scripts/towns/town_walker.gd` (`TownWalker`) walks Pip with real physics, so he stands on whatever is under his feet. Anything drawn is solid once
it has a collision shape (`_solid` in `grey_town.gd`). It costs about 0.02 ms a frame, and a hundred floors one over another cost no more than one.
- Walls stop a capsule carried 0.45 m off the ground, and one ray down the middle finds the floor. That is why kerbs and seams never snag him: keep it.
- The plan (`TownGround`) still says where he may stand on bare ground: not in the water, nor on soft mud. It also places houses and floods the map
  for `--check`, so anything physics can block (rails, posts, a low underside) must be in `TownGround._bumps` as well.
- On the map tool, a street or bridge has "Raised over what it crosses". It joins the rest only at its two ends. Leave about 3 m clear below.
- Whatever he stands on carries him if it moves (the ferry).

## Gotchas
- Never rebuild a mesh while something moves: remaking the floating paths each frame cost 7 ms on a PC and stopped the phone dead (2026-12-27). A floating path is built once, holds its three tides in its UVs, and the material slides it between them (`floating_mesh`). `--check=rest` fails if a moving tide costs over 1 ms.
- After moving or adding a solid thing, wait two physics frames before testing against it.
- The invisible walls at the map's edge sit on their own layer (`TownWalker.EDGE`), or the camera stops at them.
- Walks are measured over the drawn paths only, cutting corners as Pip would, so they come out shorter than the drafts' figures. In the game he may also cross grass.
- A way's end follows another way only if it sits on it (within half its width and 2.5 m). A street that has come loose shows in "Worth a look" when an exit can no longer be reached.
- Houses are a guess at how built-up it feels. Each street seeds its own, so moving one leaves the others alone.

- **Gotcha** (2026-12-30): two mud shapes that only just meet leave a line between them that counts as deep water, and Pip can't cross it. Overlap them by a few metres.
- **Gotcha** (2026-12-30): the plan of the ground knows nothing of handrails, stairs or tenement floors. The trail asks the physics (`TownGuide.barred`); anything else that goes by `can_walk` alone will be wrong there.
- **Gotcha** (2027-01-01): where two high shapes overlap or meet, each ramps down from its own edge, so a ditch he can't climb out of forms between them. Run the middle one under its neighbour. `scratch/stuck/probe.tscn -- --map=<id> --out=<dir>` walks a district with his real physics and lists spots he can't get back from (slow on the big ones; `--box=` narrows it).
