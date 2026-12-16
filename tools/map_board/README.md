# Map planning board

`board.html` is the source of the interactive Map planning board artifact (drag and drop cards, exit lines, region > district > scene zoom, Export panel). It is a single page and needs no build.

Starting layout: the 2026-12-14 plan export (`docs/story/map-plan.md`, a proposal, not canon). Saved edits live in the artifact's own database, so they do not come back from this file; use the board's Export > JSON for those.

To use it in either Claude account: publish `board.html` as an artifact (title "Map planning board") and declare the capabilities `db`, `assets`, `sample` and `downloads`, which the page uses.

## Storage (2026-12-16)
The board lives in the artifact database as the collection `board`, one document per district, so the 256 KiB per-document cap applies to a district and not to the whole board (it was `board/main`, one document, and had filled up with four regions).
- `board/index` `{v:2, seedv, props, updated}`; `board/r~<regionId>`: the region card, its district cards, and every link between districts or between scenes of different districts (gates); `board/s~<districtId>`: that district's scenes and the links inside it; `board/<key>.2`, `.3`: overflow parts past 150 KiB. Each body is `{g, items, links, updated}`. Card ids, links, `bo`, depth ranges, flavours, `bo.lock`, `props` and `sceneId`s are exactly as before.
- The page reads the whole collection once (`onSnapshot`), then saves only the groups that changed. Before writing a group it reads it again and merges card by card and link by link: a card changed only elsewhere takes the other side, a card changed only here stays, changed on both sides this page wins. Changes written by threads while the page is open arrive live and are merged the same way (the sync label says "Updated from the board").
- A page that finds only the old `board/main` loads it and writes the new documents. `board/main` is now a stub; the pre-split copy is `boardbak/main-2026-12-16`, and project files hold another (`map-board/migration/`).
- Threads: `tools/map_board/boardstore.py` (`join`, `split`, `changed`, `counts`), recipe `docs/recipes/region-specs.md`. The review queue (`queue/<id>`) and its assets are unchanged. Heavy blockout or depth data could go to the asset store (32 MiB a file) if a card ever outgrows a document; nothing needs it yet (largest district document 13 KiB).

## Create with Claude (added 2026-12-14)
Regions, districts and the whole-plan view have a "Create with Claude" block in the Details panel. It reads the card's name and notes (plus its parents and what is already inside) and adds proposed child cards with exits: districts for a region, a centre with typed tails and cut-throughs for a district, a new region with districts for the whole plan. Everything is added as an Idea card and Undo removes it. Where Claude chat is not available, "Copy prompt" gives the prompt and Export > Import accepts the JSON reply as a spec (`{"regions":[…]}`, `{"districts":[…]}` or `{"centre":…,"tails":[…],"joins":[…]}`); a spec adds cards to the level you are viewing and replaces nothing. A region spec may also carry `gates` (`[["District:key","District:key"]]`), exits between scenes in different districts. Region plans live in `specs/`, checked with `spec_check.py`; how to write one is `docs/recipes/region-specs.md`.

## Region flavours and overworld roads (THE-140, 2026-12-16)
A region's Details has **Flavour**: a building style and a blockout palette every scene in the region inherits (`PipBlockout.FLAVOURS`: lantern, bayou, garden, drowned). The style reshapes each wall-plus-roof pair from box and gable parts only, so `render.gd` and the depth export draw it unchanged; the palette goes into the spec as `palette` (role to colour), which the sketch, the 3D editor and `render.gd` use. A hand-edited (locked) blockout keeps its shapes and takes the colours. A scene's Details has **Road to the 3D overworld** (main road, second road, or entrance, exit or both only): an extra exit road in its blockout, counted as an exit, that leads nowhere on the board. Specs set them with `flavour` on a region and `overworld` on a scene. A spec scene's `camera` (`{h, d, a}`, as the Details camera buttons store it) sets its painting camera; `pick_cameras.js` fills them in by look. Scene cards keep their own brainstorm chat and "Suggest next scenes".

## 3D blockout editor (THE-112)
A scene's Details panel has **Edit in 3D**. It opens a full-screen WebGL editor on the scene's blockout (the same boxes, cylinders and gables as the sketch; no libraries). Fly with W A S D, Q down, E up, right-drag to look, scroll to dolly, Shift for speed, F frames the selection. Click selects (Shift or Ctrl adds), double-click or G selects the parts that belong together, M/R/X pick Move, Rotate or Scale, Shift-drag lifts, Ctrl+Z/Y undo and redo, Ctrl+D duplicates, Delete removes. **Save as shot** makes the current view the scene's painting camera (a custom camera with its own near/far). The inset shows the depth image the painter gets from that camera; **Export depth** saves it as 1344x768 PNG (blur slider matches the paint script's depth blur). **Export JSON** writes `{specs:[...]}` for `tools/blockout/render.gd`; **Import** reads one back.

- Editing locks the scene's layout (`bo.lock`), so edits survive exit changes and every camera uses them. Boxes gain `oid` (stable id), `name`, `tags` and `locked`; `render.gd` ignores them.
- The **Pip stand-in** (`pip: {x, z, yaw, h}` on the spec) keeps Pip's size and spot per scene. It is never drawn into the depth image, the inset or the Godot render.
- Checked 2026-12-15: the editor's depth PNG and `render.gd`'s depth for the same spec and shot differ by 0.3 grey levels on average (correlation 0.998).
- Phase 1 draws the `jag` canopy option as a smooth cylinder (Godot renders the jagged one). `render.gd` draws only box, cyl, ellipse and gable; cones, domes, clumps, stairs, ramps, gates and any deformation reach the painter through **Export depth** or **Export OBJ**.
- Later phases (THE-113 to THE-118): extra shapes and per-object deformation (rough, taper, lean, twist, bulge), groups, copies, a prop shelf (saved props live in this browser's localStorage), an **Ask Claude** box with a Keep/Discard preview, scatter and ground tools, several shots per scene each with its own camera, depth range and Pip height, trigger zones, a drawn or guessed walk area, and a shot check with prompt hints and a last-painting overlay.
- Export JSON adds `walk` and `zones` (metres), per-shot `camera`, `pipElevation`, `pipH`, `walkPx` and `zonesPx` (1344x768 painting pixels), and `promptHints`. How the game uses them is THE-116 and THE-119.


## Mask tool and review queue (2026-12-16)
For hand-fixing the objects that hide Pip when the automatic pipeline gets them wrong, and for working through the paintings an art run produced.

**Review queue** (top bar, **Review**). One document per candidate painting in the artifact database, collection `queue/<id>`:
`title, scene, sceneId, shot, status ("pending" | "accepted" | "rejected"), repaint (true | false), note, painting / thumb / gallery / depth (asset ids), w, h, created, objects [{id,name,tags,flag}], masks {objectId: {asset, groundY, depth, areaPx, feather, name, tags}}, walk {format "pip-walkarea-v1", size [w,h], smooth, areas, holes, raw {areas,holes}, godot {width, WalkArea}, saved}`. `walk` is the walkable polygon drawn over the painting with the **Walk area** tool (T): rings of `[x,y]` in painting pixels, smoothed by `smooth` px, same form as a blockout export's `walkPx`; `raw` is what was drawn, `godot.WalkArea` is the biggest area as a `PackedVector2Array(...)` scaled to a screen `godot.width` wide. The tool's zip also holds `walk.png` (white walkable) for `tools/depth/walk_guess.py --from`. Holes are obstacles (Block_ shapes). A dashed yellow overlay shows the blockout's own walk area for comparison, with an agreement percentage.
Statuses and the repaint flag are what a thread reads to decide what ships and what is repainted. A scene card whose `sceneId` matches shows the painting instead of the blockout, with a light (green accepted, amber pending, red rejected) and a repaint chip. The Review view goes one painting at a time: **A** accept, **R** reject, **F** repaint flag, **Enter** fix with the wand, arrows or J K move; accepting or rejecting, and **Save, next pending** in the tool, open the next pending painting. Accepting makes a downscaled WebP gallery copy (`gallery`, 1280 px) beside the full-size painting.

- A thread **writes** a candidate with `upload_asset` (painting, 400 px thumb, optional depth map) plus `db_write set queue/<id>`; set `sceneId` (a board card id, from `board/main`) to get silhouettes. It **reads** back with `db_list queue`, and each saved mask with `read_asset` (`masks.<id>.asset`). The mask is an 8-bit grey PNG at 1344x768 named by the object id, white = object, feathered edge; threshold at 128 for a hard mask (`tools/depth/mask_shapes.py` reads `>=128`). **Download all** gives the same masks as a zip with `masks.json` (the manifest: id, name, file, tags, groundY, depth, areaPx, bbox).
- `groundY` is the painting row where the object meets the ground: Pip is hidden by the object when his feet are above that row. `depth` is metres from the camera to the object's foot, taken from the blockout.
- Without the database (opened as a plain file) the queue lives in memory for the visit only, and masks stay in `localStorage`.

**Mask tool** (opens from a queue entry, or **Masks** in the 3D editor). Wand with tolerance, sample size, contiguous, "stay within N px of the silhouette" and a depth weight; brush, smart brush (**Object select**: click an object or drag a little inside it and the whole object is cut out from your stroke, the colours round it and the painting's edges, live while you drag; tune with Search area, Spread, Edge sensitivity, Colour influence and Size bias; untick it for the older colour-flood brush), **Grow to edges (Q)** (searches a wider area round the same stroke, repeatable), eraser; New / Add / Subtract (Shift adds, Alt subtracts); grow, shrink, fill holes, smooth, invert; **Start from blockout silhouette** (the projected object), **Snap to edges** (marker watershed on the painting's edges, plus the depth map's when one is loaded); painting-edge and depth-edge overlays; zoom and pan; undo per object; feather; a **Pip preview** that stands a stand-in Pip, sized from the blockout, behind every mask whose ground line is below his feet. Keys are under the **?** button. Masks are kept as run lengths in `localStorage` while you work.
- Output format: grey PNG, not WebP. A feathered mask is smaller as PNG (45 KB against 76 KB lossless WebP in Chromium), and the pipeline reads PNG. Paintings can be WebP: lossless is 25% smaller than PNG (1.5 MB against 2.0 MB for a 1344x768 painting), quality 95 is about 0.48 MB.
- Test by driving `board.html` with Playwright: `MSK` (state, wandSel, snapEdges, openCand, Q) is exposed on `window`; the artifact calls (`claude.use("db")`, `"assets"`) can be mocked with `addInitScript` and `page.route("**/_blob/**")`.

## Depth range (near and far)

Each scene's main shot keeps its depth range in `bo.depth` `{near, far, by, t}`, which overrides the camera's own near and far everywhere (Details, Export specs, the 3D editor's main shot). `by` is `user` for a range set by hand, `fit` for the Fit button and `learned` for a rule applied from hand-set ranges; no `bo.depth` means the camera default (dist - 26 to dist + 70).

- The plot (scene Details, and the flyout) is a histogram of what the camera sees, x in metres, each bar painted in the grey it will get. Drag the orange (near) or blue (far) handle, drag inside the band to slide both, or type the numbers. Fit spreads the greys over the nearest 1% to 92% of what is seen (the far ground beyond goes black); Reset goes back to the default.
- Depth view (dock button "Depth") shows every card as its depth image with a range chip; a chip with a tick was set by hand. Click a chip for the flyout; `[` and `]` step through the district's scenes, Esc closes.
- Extra shots made in the 3D editor keep their range in their own custom camera.

Learned rule (2026-12-16, from the user's 24 ranges in Committee Hall and Organ Courtyard; applied to the other 51 scenes as `by: "learned"`; since then it is also the default for any scene without a range, `DEPTH_RULE` in board.html). Percentiles are of what the main camera sees, with the far surrounding ground left out:

| Shot | Near | Far |
| --- | --- | --- |
| Close (mid height) | 1% × 0.85 | 90% × 1.3, at most 40 m |
| High wide | 1% × 0.85 | 90% × 1.17 |
| Low (any distance) | 1% × 0.9 | 75% × 1.5 |
| Anything else | 1% × 0.85 | 90% × 1.25 |

Pond Square and locked blockouts were left alone.
