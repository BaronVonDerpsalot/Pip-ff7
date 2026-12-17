# Handover: Overworld view on the map board (THE-146), 2026-12-17

Written because quota ran out mid-way. Everything is on branch `claude/project-thread-0nm3t7`, PR 209. Nothing here is status; the board (Linear THE-146) is.

## Done (in PR 209, CI smoke-tests was running on the last head, docs and tools only)
- **Format** `pip-overworld-v1`: `docs/recipes/overworld-json.md`. Default file `tools/map_board/specs/overworld.json`. Code (default layout, road baking, landmark rolling, validation): `tools/map_board/overworld.js`.
- **Overworld view** in the map board: top bar, Overworld. Source `tools/map_board/overworld_view.html`, embedded into `board.html` between the OVERWORLD markers. Usage: `tools/map_board/README.md`, section "Overworld view".
- **Test**: `node tools/map_board/tests/overworld.test.mjs [shot.png]` (Playwright; needs `require('playwright')`, preinstalled in cloud containers). It passes: reroll, pin by dragging, reroll keeps the pin, undo, bends, reload, database write against a mock, exported file passes `node tools/map_board/overworld.js check`.
- Main was merged into the branch at 14:41 UTC (no conflicts), so the PR is mergeable.

## Left
1. **Merge PR 209.** The user already chose "Merge and republish" on the decision card (14:38 UTC), then asked to stop work, so it is not merged. Squash-merge once the `smoke-tests` check on the head is green (it only covers Godot; this PR touches no game files).
2. **Republish the board artifact** (slug `5b381761-6f65-4bee-a078-e9106d7736a2`, https://claude.ai/artifact/CGKWoM77W5nyRYuy24k5j7) from `tools/map_board/board.html` on main: `get_artifact` for the version, then `publish_files` with `as: "index.html"`, `shared_live` from `get_artifact`. The live page was published 01:54 UTC, from the same state as main commit 72ca19b3; main has only added to it since (occluder flag, jade palette), so publishing main's file loses nothing known. Capabilities stay (db, assets, sample, downloads); the view uses only `db` (collection `overworld`, doc `main`) and `downloads`.
3. **Same layout in Godot** (the issue's "Done when": reroll a stretch on the board, pin one landmark, see the same layout in Godot). The land thread (THE-145) owns the reader `scripts/overworld_layout.gd` on branch `claude/project-thread-vh5f41`; it carries a copy of the default `overworld.json`. After the artifact is republished: the user rerolls and pins on the board, **Download overworld.json**, commit it over `tools/map_board/specs/overworld.json`, run the Godot overworld and look for the pinned landmark. If the format changes, tell the land thread (THE-145).
4. The side spots (THE-147) will come as `sideSpots` entries; the board already edits them (kinds lore, loot, fun, folk, challenge, vista).

## Gotchas
- Edit `overworld.js` or `overworld_view.html`, then run `node tools/map_board/overworld.js embed`. `embed-check` says whether `board.html` is stale. Never hand-edit the embedded block.
- Inside the embedded JS, `</script>` and the OVERWORLD marker strings must be written split (`"<" + "/script>"`), or the page or the embed breaks.
- The view redraws on every press, so the browser never fires `dblclick`; the view detects a double press itself (`V.lastDown`).
- Derived fields (`chain`, `regions[].gatePos`, `roads`) are rebuilt by `bake`; `check` fails if a file's are stale, so always export from the board or run `gen`, never hand-edit roads.
- The board saves its Overworld layout to db `overworld/main` as `{json: <string>, updated, format}`; threads read with `db_get` and `JSON.parse(json)`. Last writer wins; no merge. It does not touch the `board/` documents.
- Landmark roll: `hash(seed, stretch, roll)`; Reroll bumps `stretches[].roll`. Pinned landmarks are never moved; dragging a landmark pins it.
