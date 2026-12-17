# Recipe: `overworld.json`, the 3D overworld's layout file

What the map board's Overworld view exports and the Godot overworld reads (THE-146 writes it, THE-145 reads it; design: `docs/plans/overworld-design.md` section 3, DECISIONS 2026-12-17). The file is `tools/map_board/specs/overworld.json`; the code that makes, rerolls and checks it is `tools/map_board/overworld.js` (one source, also embedded in `board.html`).

```
node tools/map_board/overworld.js gen          # rewrite the default layout
node tools/map_board/overworld.js check [file] # check a file; exit 1 on problems
node tools/map_board/overworld.js roll B       # reroll stretch B's unpinned landmarks in place
```

## Ground rules
- Format tag `"pip-overworld-v1"`. Anything new is added as an optional field; a reader ignores fields it doesn't know.
- Metres on the ground plane. `[x, z]` is Godot's x and z: **x east, z south**, origin at the land's centre, so north is -z. Heights are not stored: the land thread builds them. Angles are compass degrees (0 north, 90 east, clockwise): direction = `(sin a, -cos a)` in x, z.
- The file holds final positions for everything hand-placed and rule-placed, so Godot never rolls a landmark. Godot rolls only the scatter (grass, trees, rocks, reeds).
- **Derived** fields (`chain`, `regions[].gatePos`, `roads`) are rebuilt from the rest on every export; `check` fails if they are stale. A reader may use them as they are.
- Ids match the existing overworld: chain ids `H1`, `H2`, `H3`, `Lowmere` for the regions and `A1`..`A4`, `B1`..`B4`, `C1`..`C3` for the eleven chokepoints (what `Playthrough.arrive_marker` and `scripts/overworld_fancy.gd` already use).

## Top level
| Field | Meaning |
|---|---|
| `format`, `units`, `seed` | tag, a note on units, and the master seed the board's rolls derive from |
| `land` | `{size:[w,d], outline:[[x,z]...], water:[{id, name, poly}]}`. Outline is the walkable land (closed polygon, sea outside); `water` are ponds and flats inside it. Nothing is placed in water; roads don't cross it |
| `biomes` | `[{id, name, region, p, r, scatter:{trees, grass, rocks, reeds}}]`: blend circles. Weight at a point = `(1 - d/r)^2` inside `r`, normalised; with none in range the nearest by `d/r` wins. `scatter` is a starting density per 1000 m^2 for the scatter roller. `region` names the region whose look (light, sky, props) the biome wears; empty for the travelling biomes |
| `regions` | `[{id, chain, name, p, radius, gates:{main, second}, spurLength, gatePos}]`: the region model's centre and footprint. Each region has two roads in: `main` (first arrival) and `second`. `gates.*` is the compass angle where the road meets the footprint ring; `gatePos.*` is that point. Pip arrives beside the gate |
| `stretches` | `[{id: "A"\|"B"\|"C", name, from:{region, gate}, to:{region, gate}, band, scatterSeed, roll, path}]`: A Wickwater to Tidesend, B Tidesend to Tendwell, C Tendwell to Lowmere. `band` is the walkable half-width in the open. `path` lists the road's nodes in order: `{ref: "A1"}` (a chokepoint) or `{p: [x, z]}` (a free bend). `scatterSeed` is for Godot's scatter; `roll` counts rerolls of this stretch's landmarks |
| `chokepoints` | `[{id, stretch, name, p, half}]`: the eleven story gates on the route. `half` is the walkable half-width there; the band narrows to it and relaxes over 70 m either side |
| `sideSpots` | `[{id, name, kind, p, stretch}]`, hand-placed (THE-147 lists them; empty until then). `kind` is lore, loot, fun, folk, challenge or vista |
| `rules` | landmark rules: `{kind, biomes:[ids, empty = any], perStretch:{A,B,C}, roadMin, roadMax, spacing, scale:[min,max]}`. Distances in metres from the road centre; spacing applies between landmarks of the same kind (30 m between kinds) |
| `landmarks` | `[{id, kind, p, yaw, scale, stretch, pinned}]`: kinds `windmill`, `rock_arch`, `ruin`, `lone_tree`, `shrine`, `signpost`. `yaw` in degrees about up, `scale` a multiplier. `pinned: true` means the user placed or kept it; a reroll never moves it |
| `chain` | derived: story order, `["H1","A1",...,"H2",...,"Lowmere"]` |
| `roads` | derived, baked: `{id, kind, ...}` |

### Roads
- `kind: "route"`: `{id: "road_A", stretch, from: "wickwater.main", to: "tidesend.main", len, pts:[[x,z]...], half:[...]}`. `pts` run from the `from` gate to the `to` gate, one point about every 8 m (centripetal Catmull-Rom through the path nodes, resampled); `half[i]` is the walkable half-width at `pts[i]`, so the stretch's playable band is the road swept by `half`.
- `kind: "spur"`: `{id: "spur_wickwater_second", region, gate, len, pts}`: a region's gate that no stretch uses gets a short road to nowhere (Wickwater's second, Lowmere's second).
- First arrival is by `main`. After the region's boss either gate works, or a popup asks (THE-141); a region's `gatePos.main` / `gatePos.second` are the two arrival spots.

## What Godot does with it
- Build land from `land`, biomes from `biomes`, region models at `regions[].p`, roads from `roads`, markers at `chokepoints[].p`.
- Place `landmarks` exactly as listed (kind to model by a table in Godot).
- Roll scatter (trees, grass, rocks, reeds) itself from `stretches[].scatterSeed` and each biome's `scatter` density, keeping clear of roads, regions, chokepoints, landmarks and water. A debug key adds 1 to the seed and rebuilds.
- The default layout is a first guess at the compact map (about 1.2 by 0.8 km, 370 to 460 m of road per stretch, 1 to 1.5 minutes at a walk); scale and reshape it on the board, not in code.

## Board side
The Overworld view (top bar, THE-146) edits this document, stores it in the artifact database as `overworld/main` (a collection of its own, so the 256 KiB cap on `board/` is untouched), and exports it with **Download overworld.json** or **Copy**. A thread commits the exported file to `tools/map_board/specs/overworld.json`; **Import** reads a file back into the board.
