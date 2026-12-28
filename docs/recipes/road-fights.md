# Recipe: fights on a road (THE-276)

Foes Pip can see on the road between two districts, and a battle that opens on top of the town. The plan is `../plans/roads-with-battles.md` (how fights start, what is at
stake), the battle itself `battle-data.md`, the road's ground and districts `district-joins.md`.

| What | Where |
|---|---|
| Foes: dozing, wandering, chasing, the first strike, carried health, the gate save | `scripts/combat/road_foes.gd`, constants and `GROUPS` at the top |
| The battle over the town and back | `scripts/combat/road_fight.gd` |
| The three groups | `road_*` in `data/battle/encounters.json`, steps 1, 3 and 4 of the ladder (`battle-data.md`, "How hard a fight is") |

## Put foes on a road
In the road's district script, once it is built:
```
add_child(RoadFoes.new(self, [{"at": Vector2(x, y), "radius": 14.0}, ...]))
```
- One clearing a group, in the road's own metres, from the end Pip first comes by. Keep their floors open: foes walk straight and never leave their circle.
- Stepping onto the road fills Pip up, puts Firefly with him, brings beaten foes back and autosaves at the gate. Autosaves then wait until he is off it.
- `RoadFight.open(tree, group, first)` works from anywhere that has a town to stop: it pauses the tree and stops drawing 3D, then puts both back.

The Strand road has them (`strand_road.gd`, from its map's `clearings()`), except under `-- --check`. Review item 241 drops Pip just before the first.

## On the phone
A `--only` build of Tidesend (`delivery.md`) also needs `'data/battle/*' 'data/battle/foes/*' 'data/battle/groups/*' 'assets/creatures/murk_blob/*' 'assets/combat/backdrops/marsh/*'`. Not yet tried in a build.

## Probe
```
godot --headless --fixed-fps 60 --path . res://scratch/road_fights/check.tscn
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 res://scratch/road_fights/check.tscn -- --pics=/tmp/road
```
It runs on the grey stand-in district and ends with ten crossings of all three fights, health carried. On 2026-12-28 the autopilot won all thirty, with 33 to 64 of 72 health left.

## Gotchas
- (2026-12-28) A lambda keeps its own copy of a local: a node it makes has to go in a member variable, or it is null outside.
- (2026-12-28) A district scene run alone answers `--shot=` itself and quits. A probe that holds one needs a different argument.
- (2026-12-28) The on-screen stick presses the move actions without sending events, so menus that listen for events don't see it (`TurnFight._touch_stick`).
