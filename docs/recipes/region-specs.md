# Recipe: plan a region's scenes on the map board

Turns a region's settled story into a scene plan the user can import into the Map planning board and then correct by hand. First done for Wickwater (THE-139, 2026-12-16); clone it for Tidesend, Tendwell and Lowmere on Sonnet. No painting, no pods.

Where this sits in building a whole region: the plan behind step 3 of `build-a-part.md`; the ground itself is now drawn on the town map tool (`town-map.md`). This page dates from before the move to 3D (2026-12-18). The 3D builder reads the scenes, shots, kinds, props, joins and gates; `artPrompt` and "Cameras" only matter to the parked painting pipeline, so skip them.

## Inputs
- `docs/DECISIONS.md`, 2026-12-16 lines: the region's name, districts, centre, signature, canon quests and which district each sits in. They win over anything older.
- `docs/story/story-all.md`: the region's beats (search the old hub name, e.g. "Hub 2", "stilt village") and its cast under "Characters". `docs/story/world-ideas.md` holds what is not settled; leave that out or mark it in notes as a guess.
- `docs/story/map-plan.md`: the old board export. Its `h1_`/`h2_`/`h3_` screens are real repo screens; when a new scene is the same place, say so in the scene's notes (`Like h2_sluice_house_day_01.`).
- `tools/map_board/specs/wickwater.json`: the worked example, written by `wickwater_gen.py` beside it (helpers for scenes, tails and the close-shot hero scaling). Copy its shape, not its places.

## The spec
One JSON file, `tools/map_board/specs/<region>.json`:

```
{"regions":[{name, purpose, notes, flavour, style:[...],
  districts:[{name, purpose, notes, style:[...],
    centre:SCENE, tails:[{type, name, scenes:[SCENE, ...]}], joins:[["key","key"]]}],
  districtLinks:[["District","District"]],
  gates:[["District:key","District:key"]]}]}
SCENE = {key, name, shot, kind, env, props, purpose, pip, artPrompt, notes?, overworld?}
```

- **Size**: 5 to 8 districts (whatever DECISIONS says), about 60 to 80 scenes, 10 to 15 per district. Lowmere is small: 1 or 2 districts, about 10 to 20 scenes.
- **Centre and tails**: each district has one centre (its square, `key` "c") and 5 to 9 tails. A tail is 1 to 3 scenes in walking order away from the centre (the importer keeps 12 tails and 6 scenes a tail). Tail `type` is the exit's type: shop, quest, vista, secret, minigame, lore, landmark, home, shortcut or street.
- **Districts connect by gates.** The region's centre district gets one `street` tail per neighbouring district; its end scene is gated to that district's centre or to one of its street scenes. Add a few gates between outer districts too, so the region is a ring, not a star. Every gate's two districts also go in `districtLinks` (that draws the district-level line).
- **Joins** are cut-throughs inside a district (tail end back to the centre or to another tail). Two to six per district.
- **Region-wide quests**: thread them through scene notes (Wickwater: "Bunting piece 3 of 6", "On the barrow race loop") and spell the whole route in the district's or region's notes.
- **Roads to the 3D overworld**: every region has two by default (the user, 2026-12-16), each a road in its scene's blockout that leads nowhere on the board, on the centre or a side street. `"overworld": "main"` is where Pip first arrives, and is in and out; `"overworld": "second"` opens both ways once the region's main quest or boss is done, at the far side of the region. `in`, `out` and `both` exist for odd cases. The checker wants exactly one main road.
- **Flavour**: the region's building style and blockout colours, picked from familiar tropes: `lantern` (Wickwater: flared, tiered jade-green roofs with red trim and gold), `bayou` (Tidesend: crooked plank shacks with lean-tos, browns and greens), `garden` (Tendwell: steep cottage roofs and chimneys, cream and green), `drowned` (Lowmere: broken roofless walls, slate and grey). The user can change it in the region's Details. Roof shapes reach the paintings through depth, colours through the colour start image (`blockout.md`).
- **Names**: plain, cosy English, the canon voice. No real-world places, no humans, no "people" in prompts (the checker flags these words). Any hint of a culture lives in buildings and festivals, never names.
- **Shots**: about a third close, a third mid, the rest wide. Close: one thing fills the frame (a stall, counter, doorway, throne). Mid: a lane or yard. Wide: squares, vistas, long streets. Centres are wide.
- **artPrompt** starts `Close shot:` / `Mid shot:` / `Wide shot:` and leads with the subject, one or two sentences for that scene only. The district and region `style` phrases carry the shared look; don't repeat them.
- **props** use the board's words: stall, shopfront, house, hut, barn, tree, oak, bush, rock, barrel, crate, lamp, sign, bench, fence, lowwall, pond, fountain, well, log, mushroom, stump, heap, stilt, pillar, arch, bridge (with `x2` counts), and shapes: `block WxDxH @x:z ^y`, `cyl DxH @x:z`, `roof WxDxH @x:z ^y`, optionally `row N step S` or `grid CxR step S`. Metres; the camera looks at about (0, 0, -1).
- **Close shots need a hero shape** near the middle, big enough to fill the frame: about 4 to 6 m wide at `@0:-2` (a 2.4 m stall reads tiny). Wickwater's generator scales the hero shapes of close shots by 1.8; the checker refuses a close shot without one.
- `env` is `int` for interiors (the sketch still draws an outdoor ring; the painting prompt is what makes it a room).

## Game data (proposed 2026-12-16)
The spec holds places only. NPCs, quest steps, pickups, gate conditions, fights, music and variants go in a sidecar, `tools/map_board/specs/game/<region>.game.json`, checked with `python3 tools/map_board/game_check.py specs/<region>.json`. Format, the gap counts and what is still open: `docs/map-board-game-fields.md`. All four regions have one; the board does not read them yet (waits on the storage split).

## Cameras
Every scene gets a painting camera before import, picked by its look (`look` on a scene, else from its shot and kind):
```
node tools/map_board/pick_cameras.js tools/map_board/specs/<region>.json [sheet_dir]
```
It imports the spec into a blank board, finds each scene's way in (the exit back towards the centre; for a centre, a gate from another district or the overworld road) and writes `"camera": {h, d, a}` into the spec. The looks, settled on Wickwater's sketches (2026-12-16):
- **square** (centres): high and wide, from just off the arrival road.
- **grand** (the Organ, gates, giant trees, the hall and bathhouse fronts): low, looking up; a clearing gets the mid distance so the subject isn't tiny.
- **lane** (most mid shots): high with the long lens, nearly straight down the way in, so the path leads into the picture and the houses flank it. Mid height or a diagonal over 12 degrees put a ring house's roof across the foreground.
- **close**: mid height, close, straight down the way in onto the hero; a diagonal put a house in front.
- **overlook** (bridges, balconies, tree tops, picnic banks): high and wide down the way in.
- **room** (interiors): mid, square-on like a stage set.
Mark the grand and overlook scenes by hand with `look`; the rest come out right by default. Regenerating the spec from a generator drops the cameras, so run this after it.

## Check, then look
```
python3 tools/map_board/spec_check.py tools/map_board/specs/<region>.json
```
It prints districts, scene and shot counts, dead ends (one exit; fine for a shop, an interior or an overworld exit) and every problem the importer would hide (bad keys, unknown props, missing hero, unreachable scenes, real-world words). Fix until it says OK.

Then import it into a blank board with Playwright and sketch the close shots and centres, as THE-139 did: copy `board.html`, insert `window.__dbg={get S(){return S},growApply,boSpec,boDraw,dump,fullRender,save,SEED};` just before `function growFinish(`, open the copy, empty `S.items` and `S.links`, call `growApply(null, spec)`, draw each scene with `boDraw(canvas, boSpec(it), "color")`, and tile the pictures into one sheet about 1,500 px wide. Look at it: each close shot's hero should be the biggest thing in the middle. `growApply` returns the card and link counts; the cross-district scene links should equal the number of gates.

## Put it on the board
The user imports it: Export > paste the spec > Apply, at the whole-plan level. It adds cards and replaces nothing; Undo removes it.

If the user wants the board cleared first (as for Wickwater), a thread can write the board itself. The board is no longer one document (2026-12-16; `board/main` hit the 256 KiB cap): it is the collection `board`, one document per district. Layout and tool: `tools/map_board/boardstore.py` (docstring) and the README, "Storage".
1. `db_list board` with `as_file` from the artifact (slug in project memory). `python3 tools/map_board/boardstore.py join <dump.jsonl> board.json` rebuilds the whole board JSON (prints the counts). Save a copy to `/mnt/project-files/map-board/<region>/board-backup-<date>.json` (the board's Export > Replace restores it).
2. Keep every scene whose `bo.lock` is set (a hand-edited blockout) and the board's `props` (custom prop shapes): move those scenes into a "Kept blockouts" region with the same ids, so review-queue entries that point at them still work.
3. Build the new board from the Playwright import (`dump()`), add the kept cards, set `updated` to now, save as `board.json`.
4. `python3 tools/map_board/boardstore.py changed board.json <dump.jsonl> out/` writes only the documents that differ, with `manifest.json` (path and `ifVersion` of each, and the documents to delete). Send them with `db_write_files` (`set`, with that `ifVersion`; at most 50 files and 960 KiB a call), then delete anything under `delete` with `db_write`. Only the documents that changed are touched, so a thread working in another region is not overwritten; if a write is refused for `ifVersion`, re-dump and run `changed` again.
Adding a region does not need the whole board: write the new region's documents (`split` gives them all; keep the `r~`/`s~` ones for the new region only) with no `ifVersion`.

## Gotchas
- The importer lays each district out radially (2026-12-16): centre in the middle, tail i as a spoke. Card positions set the blockout's exit directions, so the old left-to-right rows made every centre's roads fan out to one side. Tail order in the spec is the order round the square, clockwise from the top.
- Scenes in different districts can only be linked with `gates` (added 2026-12-16); `joins` only see keys in their own district, and `districtLinks` only link district cards.
- The importer silently drops tails past 12, scenes past 6 a tail, districts past 10, names past 60 characters and prompts past 900. The checker flags all of these.
- `board.html`'s script is wrapped in an IIFE, so a test page can't reach `S` or `growApply` without the `__dbg` line above.
- The live artifact must carry the same `board.html` as main before republishing (compare `list_files` sha256 with `git show origin/main:tools/map_board/board.html | sha256sum`).

- Storage is one db document per district (see "Put it on the board"); the old 256 KiB cap on the whole board is gone, so no trimming of cards is needed. A district's document is split into parts by the page and `boardstore.py` past 150 KiB, and the cap still applies to one card (a 3D blockout with thousands of shapes): keep a card well under 100 KiB.

## Depth ranges
Nothing to do. A scene with no hand-set range uses the learned rule in the board (`DEPTH_RULE` in board.html, table in tools/map_board/README.md), worked out from the user's own ranges on 2026-12-16. The user then checks a district in the board's Depth view and drags any that look off; a hand-set range always wins. If the user later hand-sets many ranges in a new region and they drift from the rule, re-fit it the same way: read `board/main`, compare `by: "user"` ranges with the percentiles of what each camera sees, per shot type.
