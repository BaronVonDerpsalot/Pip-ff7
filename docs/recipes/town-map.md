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
1. Save the document's `data` (or the map itself) to a file, then `NODE_PATH=$(npm root -g) node tools/town_map/bake.js <file> data/town_maps/divide.json`.
   It writes the curves, the same houses the page shows, and the page's walking times to check against.
2. `godot --headless --path . res://scenes/grey/the_divide.tscn -- --check` walks every road at every tide and with the gate freed: must say PASS all (about 15 s).
   `-- --shot=<dir>` under `xvfb-run` takes twelve pictures.
3. In the game: F1, Fights and minigames, "The Divide, plain grey". Talk turns the tide, frees the gate at either end, and rides the ferry.

`scripts/towns/town_ground.gd` answers how high the ground is and where Pip may walk, for any drawn shape and any tide; `scripts/towns/grey_town.gd`
is the scene. It is separate from the town builder (`town-builder.md`) on purpose, so nothing in Wickwater changed. The builder takes `TownGround` over
once he likes the layout.

## Change the page
Run the test, then publish the five files to the same slug, keeping the paths. Never write `maps/divide` in the database: it is his.
Keep `format: 1` readable, or convert it on load.

## Gotchas
- One ground height at each spot: a path over a path can't be drawn or walked yet.
- Pip can't step up onto a raised path from its side, only at its ends, so a flood fill must test the short steps he takes, not whole metres.
- Walks are measured over the drawn paths only, cutting corners as Pip would, so they come out shorter than the drafts' figures. In the game he may also cross grass.
- A way's end follows another way only if it sits on it (within half its width and 2.5 m). A street that has come loose shows in "Worth a look" when an exit can no longer be reached.
- Houses are a guess at how built-up it feels. Each street seeds its own, so moving one leaves the others alone.
