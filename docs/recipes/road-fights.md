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

## The fight in 3D
`BattleStage` (`scripts/combat/battle_stage.gd`) stands the fight on the clearing itself, seen by a low battle camera (THE-151, `../plans/fights-in-3d.md`).
- `TurnFight` still moves flat sprites round a 1920 by 1080 screen. On a stage their pictures are taken away, and each frame every model is stood on the bit of ground seen at its sprite's feet. So all moves, numbers and puffs land right without the rules knowing. A new move is written as before.
- `RoadFight.open(..., place)` asks for it: `ground` (height at a spot), `at` (the middle; `BattleStage.middle_for` keeps it 8 m inside the clearing) and `hide` (the town's own Pip and foes). With no `place` the fight is over a painting, as in the lab.
- Flashes go through the toon paint's `ambient_tint`. That paint can't be see-through, so a foe that fades out shrinks away instead.
- Everybody is their size on the road (`RoadFoes.PIP_TALL`), so the data's `scale` only counts over a painting.
- Two cameras: `eye` never moves and every place is worked out from it, `cam` is the one seen through. `lean`, `punch` and `lean_back` go straight for a spot on the screen, which stays put, and `lens()` gives the flat layer the same zoom, so puffs and numbers stay on the fighters. Screen shake off turns it off. `swing_round` is the win: `cam` leaves for the front of Pip, the flat layer fades, and the windows move to the bottom half.
- Pip's `reel`, `duck`, `butt` and `braced` are `PipFightPose`, bent on top of his clip like `PipTalkPose`; his dance is the gait `dance`. Whether a blow lands is rolled before it starts, so whoever is missed can get out of the way.
- A foe that lunges leaps all the way to Pip here (`_leap_at`, height by `BattleStage.lift`); over a painting it still lunges its `reach`. Blobs (foes with no kit model) burst when beaten.
- `RoadFight.here(scene)` gives a `place` where Pip stands, if the ground is flat for five metres round; the debug menu's fight uses it.
- Pictures and checks of one clearing: `scratch/road_fights/in3d.tscn -- --only=1 --pics=/tmp/in3d`; `--end=ran` or `--end=lost` leaves it that way. The debug menu's fight: `scratch/road_fights/debug_here.tscn`.

## On the phone
A `--only` build of Tidesend (`delivery.md`) also needs `'data/battle/*' 'data/battle/foes/*' 'data/battle/groups/*' 'assets/creatures/murk_blob/*' 'assets/combat/backdrops/marsh/*'`. Not yet tried in a build.

## Probe
```
godot --headless --fixed-fps 60 --path . res://scratch/road_fights/check.tscn
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 res://scratch/road_fights/check.tscn -- --pics=/tmp/road
```
It runs on the grey stand-in district and ends with ten crossings of all three fights, health carried. On 2026-12-28 the autopilot won all thirty, with 33 to 64 of 72 health left.

## Gotchas
- (2026-12-28) In a cloud session `git status` can hide a new file for good: the sandbox adds files it sees untracked to its own ignore list. `data/battle/statuses.json` was left out of a merge that way. Before merging, check new files with `git ls-files <file>`, or run the tests in a clean `git worktree` of what was pushed.
- (2026-12-28) A lambda keeps its own copy of a local: a node it makes has to go in a member variable, or it is null outside.
- (2026-12-28) A district scene run alone answers `--shot=` itself and quits. A probe that holds one needs a different argument.
- (2026-12-28) The on-screen stick presses the move actions without sending events, so menus that listen for events don't see it (`TurnFight._touch_stick`).
