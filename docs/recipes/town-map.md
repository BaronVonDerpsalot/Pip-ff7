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
anything. `versions/` holds the copies he kept by name. Before building from it, write it over `maps/divide.json` and commit.

## Change the page
Run the test, then publish the five files to the same slug, keeping the paths. Never write `maps/divide` in the database: it is his.
Keep `format: 1` readable, or convert it on load.

## Gotchas
- Walks are measured over the drawn paths only, cutting corners as Pip would, so they come out shorter than the drafts' figures. In the game he may also cross grass.
- A way's end follows another way only if it sits on it (within half its width and 2.5 m). A street that has come loose shows in "Worth a look" when an exit can no longer be reached.
- Houses are a guess at how built-up it feels. Each street seeds its own, so moving one leaves the others alone.
