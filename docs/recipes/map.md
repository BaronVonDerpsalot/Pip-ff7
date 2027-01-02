# The map, the minimap and the gate signs (THE-233)

What the player gets in the 3D districts (Wickwater and any region built by `district_3d.gd`):
- **Minimap**, a scrap of torn paper top right (`minimap_paper.gdshader`: one ragged outline for the sheet, the ink and the
  wear; inked trees, lakes, a compass) nailed to a barrel lid: follows Pip, north up (Options, "Turning minimap", turns the map so Pip always points up), with the district's name on a board hung under it. `,` (comma) cycles near, far, off.
- **Full map**: the pause menu's Map row, `O`, or Select (View) on the pad (2027-01-02; Start opens the pause menu straight away). Pauses the game; Select closes it, Start goes on to the pause menu. Up and down pick a district, left and right zoom between the Zoom steps (2026-12-24): region, district, x1.9, x3.4 of the district (`WorldMapPanel.ZOOMS`), by left and right, LB and RB or the wheel; the right stick or a drag looks about.
  Back closes. Each district is an arm on a signpost. The page under it gives each district's blurb, where its gates lead,
  the quests pointing into it, and its doors and games.
- **Fog**: a district draws in colour and shows its name once Pip has stood in it; the rest is faint ink. Saved in the
  run's flags as `map_seen_<short>` (`GameState.flags`). A banner says "Map: <district>" when one opens.
- **Signposts**: every street that crosses into another district has a board at each end naming the district ahead,
  readable from both sides (`_gate_sign` in `district_3d.gd`), except within 14 m of a gate. The three Lantern Market gates
  and the two ways out of the region are arches (`_gate`) whose board names the place ahead, and the place behind on its
  back. Both are one mesh made in `scripts/district_gate.gd` (THE-285), so a new shape changes every one.

## Tidesend's towns
The Divide and the Strand road are drawn on the map tool, not built from squares, so they have their own data, drawing and
HUD: `scripts/towns/town_map_data.gd`, `town_map_view.gd` and `town_map_hud.gd`, made by `_build_map` in `tidesend_town.gd`.
The paper, keys, full map and pause-menu row are the same. The **full map is 3D** (THE-440, `town_map_3d.gd`): a second camera renders the district once, only when the map moves or zooms, and `TownMapView.to_screen` puts names, pins, Pip and the trail where that camera sees them; the game behind shows as a still and isn't drawn. The town camera's haze sheet is moved to a render layer the map camera leaves out, and at night the sun and ambient are set to day for that one picture. Zoomed right out it takes in 250 m round the district (`ROUND`), with the names of the districts next door. The corner map stays flat. The ground is painted from `TownGround`, so a change on the map
tool shows without further work. No fog. Quest marks only where the town has a `TownGuide` (The Divide). The HUD stands down while a game or film has the screen.
Check: `tools/map_probe/probe.tscn` (`-- --maps=<dir>` for pictures; `--shot` is The Divide's own flag).

## The purple "?": not been there yet
Everything worth a visit that Pip hasn't been to (`scripts/map_finds.gd`), on both maps, and beside the name in a town's list of
places. The user's ask: Christine should be able to hunt down every bit of content.
- **Tidesend** (`TownMapData._finds`): every district's named places and stalls (`TownWaypoint.places`), things to wear and the chest on
  the Strand road, the giant and the Swamp Wood (until he has the jar lamp), and everybody in trouble in a district that has
  been built, until helped.
- **Wickwater** (`WorldMapData._finds`): doors and games, side quests not taken up, villagers still asleep.
- A place goes when Pip walks within reach (`GameState.flags`, `found_<key>`); a person or quest goes when dealt with. A mark for a
  quest on the same spot hides the "?".
- **Nothing to add** for a new named pin, quest or `InTrouble` person. Content that is none of those (a wonder in the wild, say)
  needs an entry in `_finds`.
- In a first-play build only the open districts are marked.
- Check: `scratch/map_finds/check.tscn` (Tidesend, and the pad's Select and Start) and `wickwater.tscn`.

## Where things come from
- `scripts/world_map_data.gd` reads the same `data/districts/<region>.json` the builder walks, so districts, squares,
  streets, doors, signs, minigame hosts and gates can't drift from the world. Cross-district streets are found from the
  street's id (`Organ Courtyard:f1~Reed Row:c#0`) or its `gate_name`.
- Words: `lines/map.txt` (one blurb per district short name, plus `@unknown`).
- Quest markers: `data/districts/<region>_map.json`, per quest and step id, a list of targets. A target is a story npc id
  placed in the layout, or a square id. `hunt:<id>` is a hidden thing (only its square is marked), `item:<id>` is a thing to find (sparkle; gone once `<id>_found` is set or the
  villager woken). A quest with no entry points at its giver. A not-yet-started quest shows a gold "!" at its giver once the
  story allows it (`StorySpine.allows`) and the quest has a `starts:` check.
- The dotted trail to the quest to do now: `WorldMapData.route()` over the streets, drawn by the view, fed by `QuestGuide`
  (`quests.md`, "Making a quest easy to spot"), which also puts the same signs in the world.
- Drawing: `scripts/world_map_view.gd`. HUD and keys: `scripts/world_map_hud.gd` (added by `_build_hud`; `--nomap` turns it
  off for a run). Full map: `scripts/world_map_panel.gd`.

- The wood, rope, nails and torn sheets: `scripts/ui/rustic.gd` and `rustic.gdshader` (LPR-20), all drawn in code. Use `Rustic.surface(...)` for
  another rustic panel.

## Adding to it
- New region: it needs `districts[].short` in its layout JSON, a blurb per short name in `lines/map.txt`, and a tint per
  short name in `WorldMapView.TINTS`.
- New quest: add its steps to `<region>_map.json`. `tests/test_world_map.gd` fails if a target isn't placed in the layout.
- Keys are keyboard-only debug actions registered at run time (`LookTrial.add_key`), like J for the quest log; the pad has Select.
  Move them into the project's Input Map in the editor if the user wants them rebindable.

## Gotchas
- The pause menu (`GameMenu`) opens in the 3D districts too since THE-239 (Tab, Esc, Start). Select (View) is the map's
  (`WorldMapHud.is_select`); where there is no map it opens Options or, unlocked, the debug menu. With a map up the debug
  menu is on L3 + R3 or F1.
- The light toggle is Ctrl+Tab. It was Shift+Tab, and Shift is run, so opening the menu on the run changed the hour.

## Waypoints and the way there (THE-434)
- The big map of a Tidesend town lists places (`TownWaypoint.places`: each district's `building` and `place` pins, plus The Divide's stalls, garage, cart and
  ferry) in `TownMapPanel`. The one picked is kept in the save and leads through `joins.json` when it is in another district.
- `TownTrail` (made by `TownMapHud`, one a district) draws the trail and arrow, to the waypoint or else to what `TownGuide` wants.
- **With nothing under way, the trail goes on to the next district** (`TownTrail._bound`, `TidesendDays.next_id`, 2027-01-02): in every district and on the
  roads between. `TownGuide` sets `idle`. Until then the strip named a place and nothing led to it. Christine's first-play build is left out.
- **A road under water is said, not walked round in silence** (`WildRoads.shorter_when_dry`): from The Divide to the Sluice Works is 300 m at low tide and 1.6 km otherwise.
- **Gotcha** (2027-01-02): `TownPaths._shut` looks along his middle as well as his two sides. A fence askew to the grid passed between the sides, and The Divide's first trail went through the causeway's railing.
- **A mark on something up on a deck** wants its `at` where he can get on (`StrandQuest.targets`, Mr Larkin), or the trail ends at the hull.
- A pin's name in `tools/town_map/maps/` is read by the player on the big map: no notes to ourselves in it ("with foes").
- **Grass costs barely more than street** (`TownPaths.GRASS`, 2026-12-31): at twice the cost the trail sent him back to go round by the road.
- **A town's ferry is a straight jump in the ways** (2026-12-31): it is drawn as waves and named on the strip, or it reads as "walk over the lake".
