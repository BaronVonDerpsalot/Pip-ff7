# Brief: the Lantern Market 3D district test

From the brainstorm of 2026-12-19 (the user's words are quoted in `docs/DECISIONS.md`, lines dated 2026-12-19). A build thread starts from this. It is a test of whether 3D districts are fast, cheap and good; nothing here widens the scope beyond that one district.

## Goal
Rebuild the whole Lantern Market district as one walkable 3D space, using the existing Market Square (`res://scenes/market_square_3d.tscn`, probe in `docs/probes/market3d`) as the look reference. Use the district layout from the map board (`tools/map_board/`, Square map) only for who connects to whom, not for sizes.

## Settled
- Everything outdoors is walkable, streets between squares included. Building interiors are painted scenes (FLUX, no control models). A door or short fade is the cut. A few painted cinematics at chokepoints or proximity triggers are allowed.
- Size is measured in walking seconds at Pip's walk speed (1 Godot unit is 1 m). Targets to test, not measured: square 20 to 30 s across, district 2 to 3 minutes gate to gate. A market should run denser and shorter than open districts like the marsh.
- As loadless as possible. Plan for background streaming (Godot threaded loading). Fallback if it fails: a threshold with a marching-ants border line and a loading screen. Between regions, large open expanses that also serve as streaming seams.
- Gates and chokepoints are for story pacing, not for keeping loads small. Use the eleven canon chokepoints (A1 to C3, `docs/plans/overworld-design.md`) plus natural barriers (water, cliff, locked road).
- Look: keep the current look (Market Square, the style descriptors on the map board).
- Assets: reuse only. The existing models in `meshy-batch/glb/` plus kit pieces (repeated houses, fences, trees). No new Meshy spend; a new account with 1,300 credits comes later, once the need is known.

## Pass mark
- Frame rate: 50+ fps is the goal, a stable 30 on the user's PC is acceptable. Check with a headless or in-editor probe that prints pass/fail.
- Streaming works at the seams without a visible hitch.
- It does not feel sparse or empty. NPCs with barks fill it; the Story Room says it can keep barks coming.
- Record time and cost per square so the other districts can be planned from real figures.

## Where the story is
`docs/story/` (map-plan, world-ideas, story-all), `docs/story-room/` (start with `placement.md`, also `specs.md`, `hooks-shots.md`), the canon chokepoints above, and the live Story Room artifact (link in `docs/recipes/board-and-tools.md`, "Artifacts"). Open: how story-room beats, side quests and barks map onto 3D positions; check whether `placement.md` already covers it.

## First steps for the build thread
1. List the squares in Lantern Market and its exits from the board. Propose a merged, bigger layout and show it to the user before building.
2. Read Pip's walk speed and Market Square's size; turn the second targets into metres.
3. Build the ground and streets, dress with existing models, place NPC and bark spots from the story files.
4. Run the pass-mark probes. Report fps, memory, per-square time and cost.
