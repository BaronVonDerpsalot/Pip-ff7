# Recipe: Tidesend on one map (THE-439)

Every Tidesend district has one true place, with real open country between, and Pip can walk off any road and reach any of them over the hills.
Built 31 Dec 2026, in plain grey. Proved in the cloud; the frame rate on the laptop and the user's verdict are still to come. What a district is, and how it is built
gently next door, is `district-joins.md`. Drawing a district is `town-map.md`.

## How it works
- **One set of metres.** `data/town_maps/world.json` says where each district's corner is (`at`), with The Divide's at 0,0, x east, y south. It also
  holds the roads between them (`roads`, exit to exit), the coast, lakes, creeks and flats.
- **`tools/town_map/world.py` bakes the land** into `world_ground.json`: one height every 2 m, and the roads as laid. The first 28 m past a district's edge
  carry that district's own ground on; after that it eases into the wild's.
- **The wild is a place like any other** (`wild` in `joins.json`, `scripts/towns/wilds.gd`, its ground `wild_ground.gd`). It always stands. Whatever district is
  built stands in a hole left for it, and the rest show as plain boxes at their true places. The two draw the same heights where they meet, so there is no seam.
- **Whatever he is in has its corner at the middle of the scene**, and the others lie around it. `tidesend.gd` swaps them as he crosses an edge, anywhere along it.
- **What gets built** (THE-439; changed 2 Jan 2027 after an F7 log, THE-486): while he is about in a town, nothing but the wild. Out on the open road (`OPEN`), or within `SETTING_OUT`
  (80 m) of another, every district near enough to be drawn is built, nearest first, a few milliseconds a frame (`_time_to_build`, `_wanted`), and on a computer it stays standing. One
  half built when he turns back into a town waits there. One is drawn, in place of its plain box, from `SEEN` metres (200, times the quality's reach, 400 at most)
  and hidden past that. On phone and web only the near ones are built (`NEAR`, `FAR`) and they are still put away.
- **How fast he goes** (`GreyTown._footing`): a little quicker on a road (`ROAD_PACE`), slower off it (`ROUGH_PACE`), and slower again the steeper he climbs (`CLIMB`, `CLIMB_PACE`).
  Measured by `scratch/district_loading/slopes.tscn`: 7.4 m/s on a road, 6.5 off it, 5.6 up 1 in 2, 2.6 up 1 in 1.
- **Another thing that needs a height outside a district:** `WildGround.world_height(p)`, p in the world's metres. The waypoint's roads: `WildRoads`.
- **The bell tower** stands at the Quay, and is drawn up to 2.6 times as tall from far off so that everyone can steer by it. It is its right size within 80 m.

## Change it
1. Move a district, bend a road (`through`) or shift the coast in `world.json`.
2. `python3 tools/town_map/world.py --map=/tmp/world.png` (needs numpy, scipy and Pillow). It says PASS or FAIL for every road's length and steepness, and draws the whole map.
3. **Also run it after any change to a district's own map**: its edge is baked into the land. `python3 tools/run_tests.py one_map` fails if you forget.
4. Run the checks below.

## Checks
| Run | Says |
|---|---|
| `tidesend.tscn -- --check` (no `--fixed-fps`) | The Divide to the Strand road and back, then off into the wild, saved and loaded there |
| `tidesend.tscn -- --check=road` | the whole Strand road, that every district in sight of the road is standing behind him, and that far ones are put away where `keeps_all` is off |
| `tidesend.tscn -- --around=<district>` | out over that district's edge and in again all the way round, and the gap in the ground where they meet |
| `wilds.tscn -- --check=roads` or `=country` | every road both ways, or straight across the hills |
| `scratch/map3d/one_map.tscn -- --in=wild` under `xvfb-run` | the full map (`map.md`) of the whole of Tidesend, or `--in=divide` |
| `tidesend.tscn -- --shot=<dir>` under `xvfb-run` | nine pictures |

## Gotchas
- **`put_pip(at)` lands on the highest thing there** (2026-12-31): under a bridge that is the bridge. Give it a height as well.
- **He crosses more edges than you think** (2026-12-31): a road between two districts goes district, wild, district, so a probe that stops at the first crossing is in the wild.
- **Trees by the lookout hide the tower** from straight behind the bench, so `_tower_view` stands to one side. Look at the shot again if trees move.
- **Anything that holds the game up while a district is built** is timed piece by piece with `scratch/district_loading/build_cost.tscn`, and the walk in and the seconds after it
  with `walk.tscn` (1 Jan 2027: no frame over about 65 ms in the cloud while building, 35 on crossing in). `appear.tscn` says how long after a teleport each one stands (about 10 s for The Divide from
  the market road, 30 for all of them), and `look.tscn` takes pictures from the market road with the real thing and with the box.

- **Building costs a slow PC half its frames** (2 Jan 2027): the user's log in Cypress Banks had 29 fps for 45 s and 60 the moment the last district stood, with the graphics card idle half the time.
  Scripts took 7 to 35 ms a frame while building and 2.6 after. So first ask *whether* a thing must be built now, then how small its pieces are. `walk.tscn -- --pieces=1` lists the longest pieces.
- **Work out anything heavy with `_apart`**: meshes, MultiMeshes and whole nodes can be made on the other thread so long as they aren't in the scene yet (`_made_apart` in `looks_district.gd`).
  A function that awaits must be awaited by every override that calls `super`, or two pieces run at once and the building never ends.

## Gotchas from the New Year review
- A district built next door has its environment put by as it builds, so anything that dresses it (`Look3DAtmosphere`) reads the kept one, and dresses before he arrives. Left to `_untuck` it snapped in front of him.
- What grows between districts is `scripts/towns/wild_growth.gd`: looks only, nothing solid. `scratch/ny_review/wild.tscn` takes pictures of it.
- Quitting in the first second of building can abort headless Godot *after* everything has closed (seen on main too, 2 Jan 2027: `quit_mid.tscn -- 1`). It isn't a failed check.
