# The town map tool: lay a town out from above

For drawing or changing a district's ground before it is built in 3D. Why it exists and what comes next: `../plans/town-map-tool.md`.
The page: https://claude.ai/artifact/AwpyhEqTX3pBkYW3pxb9rG (wgv's artifact). Source: `tools/town_map/`.

## What is where
| File | Holds |
|---|---|
| `maps/<district>.json` | The first draft, in metres: `shapes` (water, mud, land, high, space), `ways` (a line with a width, a kind and when it is open), `pins` (exits, buildings) |
| `geo.js` | Curves, houses, walks, warnings. No page in it, so other tools can use it |
| `app.js`, `town.css`, `index.html` | Drawing, dragging, the panel, undo, saving |
| `test.js` | `NODE_PATH=$(npm root -g) node tools/town_map/test.js [shots dir]`, must say PASS all (about 15 s) |

## Read what the user has drawn
His changes live in the page's own database, never in the repo by themselves. Read `maps/divide` with `db_get` (slug
`5089fa8b-8a5d-47eb-9905-30fc9dae6e69`): `json` is the whole map in the same format as the file. No document there means he hasn't changed
anything. `versions/` holds the copies he kept by name. `maps/divide.json` stays as the first draft, which the page can go back to.

## Walk round it in grey
1. Save the document's `data` (or the map itself) to a file, then `NODE_PATH=$(npm root -g) node tools/town_map/bake.js <file> data/town_maps/divide.json tools/town_map/maps/divide_try.json`.
   The last file holds paths of ours to try (the Loft Walk). They are not on his map: leave it out once he has drawn his own or said no.
   It writes the curves, the same houses the page shows, and the page's walking times to check against.
2. `godot --headless --path . res://scenes/grey/the_divide.tscn -- --check` walks every road at every tide and with the gate freed: must say PASS all (about a minute; `--check=low,mid`,
   `--check=high,freed` and `--check=rest` side by side are quicker, with `--fixed-fps 60` before `--path`).
   `-- --shot=<dir>` under `xvfb-run` takes twelve pictures.
3. In the game: F1, Fights and minigames, "The Divide, plain grey". Talk turns the tide, frees the gate at either end, and rides the ferry.

`scripts/towns/town_ground.gd` answers how high the ground is and where Pip may walk, for any drawn shape and any tide; `scripts/towns/grey_town.gd`
is the scene. It is separate from the town builder (`town-builder.md`) on purpose, so nothing in Wickwater changed. The builder takes `TownGround` over
once he likes the layout.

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
