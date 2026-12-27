# The 3D overworld: size, minimap, placement, biomes and side spots

Brainstorm of 2026-12-17, a proposal for the user to correct. Nothing here is decided until it has a line in `docs/DECISIONS.md`; picks are marked **Picked** once made. It covers the 3D map between the regions, not the painted region screens. The user pulled the build into M8 (see "Splitting the build").

## Settled ground
- Painted regions joined by a 3D overworld, FF7-style; side quests dotted around it; story points at chokepoints or near a region (DECISIONS 2026-12-11).
- The eleven chokepoints are canon for M8: A1 to A4 (Wickwater to Tidesend: the map reveal, the turning signpost, the wrong lights, first sight of the stilts), B1 to B4 (Tidesend to Tendwell: the far sluice, mud to grass, the sliding terraces, the grey tunnel), C1 to C3 (Tendwell to Lowmere: the road down, the swirl meadow, he's waiting). Text: `docs/story/returns/story-return-ho-20261208-1352-d3bcf0-overworld-route.json`. Since 2026-12-27 Pip leaves the far sluice (B1) in Tad's plane and lands at mud to grass (B2); B3 and B4 are still walked (`pilot-mentor.md`).
- No random fights inside regions; random encounters belong to the overworld (2026-12-16). Firefly is with Pip on the overworld and lights dark places with Godot lights.
- Each region has two roads to the overworld; first arrival is always by the main road; after the region's boss either road works, or a popup asks (2026-12-16, THE-141).
- Each region has its own default light: Wickwater golden late afternoon, Tidesend hazy morning, Tendwell high-summer noon, Lowmere overcast (2026-12-17).
- What exists: `scenes/overworld_fancy.tscn` (the Rough run's default: a 360 m road through the four regions in a 96 m wide band, props scattered from a seed by rules per area in MultiMesh chunks, chase camera), `overworld_3d.tscn` and `world_map_test.tscn` (real Lake District heights on chunked meshes, curved horizon). Minigame mock-ups in `docs/minigames/` (stone skimming, frog duet, fart flight, mushroom snake, symbol sudoku).

## 1. Size, camera and movement (**Picked 2026-12-17: A, compact map, high camera**)
| Option | What it is | Time between regions | Cost |
|---|---|---|---|
| **A. Compact map (recommended)** | FF7 scale: regions stand as small models Pip walks up to; the land is about 1.2 by 0.8 km; routes wind through three stretches with open pockets beside them | 1 to 3 minutes on foot, longer with side spots | Low to medium: the fancy overworld already does most of it |
| B. Big roam | Full-scale land, eye-level camera, regions far apart | 5 to 10 minutes | High: every metre needs dressing, and the painted regions stay the heart of the game anyway |
| C. Node map | Paths between dots, no free walking (Mario 3 style) | Seconds | Lowest, but side spots lose the "find it" part and encounters feel bolted on |

With A: a high chase camera about 50 degrees down, fov about 50, turning in 45-degree steps on the shoulder buttons (two new input actions), so the minimap can stay north-up. Pip walks and runs as now (5.5 and 11 m/s). Roads are safe; random encounters happen off the road, more often the further from it, so walking the road is the calm choice and side spots cost a little danger. A later ferry or raft across Tidesend's water can be a shortcut once Tidesend is done (optional; the airship stays THE-96's next chapter).

Shape: one route Wickwater, stretch A, Tidesend, stretch B, Tendwell, stretch C, Lowmere. Each stretch is a wide band (not a corridor) narrowed at each chokepoint (the fork island, the terraces, the tunnel), so the chokepoints gate progress and the pockets between them hold the side spots. Later stretches stay locked by the chokepoints until the story opens them; earlier ones stay open for backtracking.

## 2. Minimap (**Picked 2026-12-17: inked paper map, fills as you walk**)
Recommended: a small round map in a corner, north-up with Pip as an arrow, drawn as an inked paper map in the game's look rather than a satellite view. It shows ground, roads, water and icons near Pip; a button (`map`) opens the whole land full screen. It reveals what Pip has seen: unexplored land stays blank paper and fills in as he walks (a fog mask the save keeps). Icons: regions and their roads, chokepoints once reached (the next story goal gets a small marker), save points, and side spots as a "?" once seen and their own icon once visited. A setting hides it.

How: bake one top-down picture of the land from the built map (an orthographic camera, run once, stylised with a paper-and-ink shader), draw it in the corner through a mask, and paint the fog into a small image at runtime. No second live camera, so it costs almost nothing on the web build.

Alternatives: no minimap and only the full map (most FF7), or a live top-down camera (exact but looks like a debug view and costs a second render).

## 3. Placing things: rules plus a seed, reroll, pin and direct (**Picked 2026-12-17: map board view, Godot scatters**)
Three layers, each with its own control:
1. **Hand-placed**: the regions and their two roads, the chokepoints, the route and the side spots. Placed by hand, never rolled.
2. **Rule-placed landmarks**: windmills, rock arches, ruins, lone trees, shrines, signposts. Each kind has rules (biome, distance from the road, spacing, how many per stretch) and the placer picks spots from a seed. A reroll gives new spots; a pinned one keeps its spot through every reroll; dragging one pins it where it's dropped.
3. **Scatter**: grass, trees, rocks, reeds, by density per biome from one seed per stretch (what the fancy overworld does now). Reroll only; nobody places a tree by hand.

Where it lives, recommended: the map board gets an Overworld view (top-down, the land's outline, roads and biome zones), where the user drags the hand-placed things, sees the rolled landmarks, rerolls a stretch, pins or drags any landmark, and exports `tools/map_board/specs/overworld.json`. Godot reads that file and rolls the scatter itself from the stretch seeds, with a debug key to reroll and look. The board works from any device and any thread can edit its data; the Godot editor needs the PC and Ziva.

Alternative: all in Godot, as an editor tool with Reroll and Pin buttons in the inspector, on the PC only.

## 4. A look per region on the overworld (**Picked 2026-12-17: biome and light follow the region**)
The land around each region wears that region's look, and the stretches blend from one to the next across a border band, so walking the route is the same light journey as the regions:
- **Around Wickwater**: meadows and reed marsh, festival leftovers on the road (lantern posts, bunting on fences), golden late afternoon.
- **Stretch A to Tidesend**: marsh turning to tide flats; then cypress, still water, Spanish moss, low mist, hazy morning.
- **Stretch B to Tendwell**: "mud to grass" (already a beat), terraces uphill, then hedgerows, fields, orchards, beehives, bright noon.
- **Stretch C to Lowmere**: the swirl meadow, dead reeds, slate outcrops, purple smoke in the hollows, overcast.

Each biome is a prop kit, ground colours, a sky and sun, fog and a grade, and ambient particles (pollen, mist, smoke), cross-faded by Pip's position. The light follows the region, as a mood rather than a clock: walking from Wickwater's dusk to Tidesend's morning reads as a night passing. The alternative is one sky for the whole overworld and only the ground and props change.

## 5. Side spots (**Picked 2026-12-17: about 15 spots, stamp card**)
Places off the main road, never needed for the story. Kinds:
- **Lore**: a ruin, mural or shrine with a lore book or sign (Story Room filler, `docs/recipes/world-filler.md`).
- **Loot**: a hidden cache behind a landmark, a burrow, a sunk boat.
- **Fun**: a minigame stand (stone skimming at a pond, frog duet, fart flight, mushroom snake), a race, a riddling hermit.
- **Folk**: a travelling trader, a hermit with a short errand chain, a lost villager from a region.
- **Challenge**: a lair with one optional tougher fight.
- **Vista**: a hilltop with a short camera move and a postcard.

Reward rules, recommended: about four per stretch plus one or two near each region (about 15 in all); each spot gives one main kind of reward; nothing the story needs is ever only there; rewards grow by stretch; every spot also gives a stamp in a "Wallow stamps" card, with a prize for a full card; in-jokes (the In-jokes milestone) live mostly here. A spot shows on the minimap as "?" once seen. The full list of fifteen, the stamp card and the open questions are in `docs/plans/overworld-side-spots.md` (a proposal for the user to correct).

## Splitting the build (after the picks)
Three threads, Sonnet, each with a Backlog issue:
1. **Land, camera and biomes** in Godot: grow the fancy overworld into the picked size, route and stretches, the camera, biome blending and off-road encounter zones; then the minimap and full map on top, since they need the land.
2. **Placement on the map board**: the Overworld view, `overworld.json`, rules, reroll, pin and drag, and the Godot reader. Independent of 1 until they meet at the file format, which this doc fixes first.
3. **Side spots on paper**: the list of about 15 spots with kind, stretch, reward and lore, as a Story Room return and sidecar entries. No code; runs in parallel.

**Picked 2026-12-17:** built inside M8 now, as THE-145 (1), THE-146 (2) and THE-147 (3).
