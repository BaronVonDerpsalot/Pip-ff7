# Recipe: fights on a road (THE-276)

Foes Pip can see on the road between two districts, and a battle that opens on top of the town. The plan is `../plans/roads-with-battles.md` (how fights start, what is at
stake), the battle itself `battle-data.md`, the road's ground and districts `district-joins.md`.

| What | Where |
|---|---|
| Foes: dozing, wandering, chasing, the first strike, carried health, the gate save | `scripts/combat/road_foes.gd`, constants and `GROUPS` at the top |
| The battle over the town and back | `scripts/combat/road_fight.gd` |
| The four groups | `road_*` in `data/battle/encounters.json`: a lone blob to say hello, then threes (steps 1, 3 and 4 of the ladder), and `road_hollow`, about 7, which is off the road (`battle-data.md`, "How hard a fight is") |

## Put foes on a road
In the road's district script, once it is built:
```
add_child(RoadFoes.new(self, [{"at": Vector2(x, y), "radius": 14.0}, ...]))
```
- One clearing a group, in the road's own metres, from the end Pip first comes by. Keep their floors open: foes walk straight and never leave their circle.
- A clearing with a `"bed"` keeps its foe asleep there and not in the middle, and it goes back to it after a chase. The Strand road's brute sleeps against the crate in the hollow, which stays shut while he does (`strand_road.gd`, `guarded`). Beaten or led away, he isn't on it.
- A foe can be a plain model or a kit creature (`look` in its file). A kit one lies down to doze and walks on its own clips. The first in a group stands in the middle, so put the biggest first.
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
- Every fart is a show here, a joke with a camera: `FartShows` (`scripts/combat/fart_shows.gd`), one function a fart, picked in `play()`; a fart without one gets Toot's. Trouser thunder (`limit`) and feeding Firefly (`feed`) are there too. A show runs: black bars and no windows, the build-up, the hold with the ring (`_tap`), the fart (`_let_go`), then `reaction` on whoever got it. The grade sets the damage, how long a bubble or a nap lasts (`Combat.GRADE_DAMAGE`), the cloud's size, colours and sound, and a little Limit. "Timing a fart" in Options widens the ring or does without.
- The whole show plays the first time a fart is used in a fight, the short one (about 2 seconds and the combo, `_short` and its table `SHORT`) every time after that: he is there already, in the pose it is all about. `seen` remembers, and lasts as long as the fight. The ring, damage and statuses are the same in both. Trouser thunder and feeding Firefly have only the one.
- Before its ring closes every fart has a combo (`combo` in `data/battle/farts.json`: `left right up down talk fart cancel`, the timed press last), from Toot's two presses to Compost cloud's ten. `FartRing` shows the row, takes the presses (`feed`) against a clock, and only then closes. A wrong press costs time and the perfect; running out is a miss. A stick counts once for each way it is pushed, so a circle can be rolled. The menu shows the combo of the fart the cursor is on (`TurnFight._show_combo`). On a pad lettered the Nintendo way the last two of Compost's swap, so they still read B, A.
- Compost cloud is whole every time, because it is never the same scene twice running: `CompostShows` (`scripts/combat/compost_shows.gd`) deals five in turn from a shuffled `bag` that lasts between fights. A new one is a function and a name in `ALL`; its props are made in `make` and warmed with the stage.
- To review shows as a player meets them, give the review item the farts' flags (`fart_stink` and so on; without them Pip knows only Toot, whose whole show is under 3 seconds) and `battle_free_farts` (they cost nothing, Pip stays well, the foes last six times as long). `reel.tscn` plays that fight with real presses.
- The hold is a speed ramp: `_tap` slows the world to a fifth while the ring closes (`_hold_breath`: the camera goes on closing in at its own pace, he gathers himself, the music sinks), and the press lets it go faster than life for a quarter of a second (`_breathe_out`; not for a miss). `HOLD` and `BLOW` at the top set how much. The ring runs on real time, so it is no harder to hit. The Hit-stop setting off leaves the speed alone.
- Pip's shapes in a show are `PipFightPose.hold` (`read`, `handstand`, `tiptoe` and so on), with the small moves as numbers beside it.
- Any show plays whole, for free, from the fight notes: Y, then "Farts, to look at" at the bottom.
- Shots: `BattleStage.shot(from, look, fov, seconds)` cuts (0 seconds) or glides, `home()` goes back. Say where with `by(feet, facing, ahead, out, up)`, in metres from whoever it is about, never in screen spots. `film` is how far the bars are in; Firefly is out of the picture while it's up unless the show is `hers`. Screen shake off keeps the camera home for all of it.
- The cloud is the town's own `FluidFartCloud`, let go with `let_fly` (its own way, colours and size). `BattleStage` makes one while the murk still covers the screen, because building one is a hitch.
- Nothing may be drawn for the first time in the middle of a fight, or the phone stops for it: `BattleStage.warm()` shows slop, bursts, the bubble, the book and all eight directions while the murk covers the screen, and `RoadFight` waits for `TurnFight.fit_to_see`. A new prop or material goes in `warm()`. The next district isn't built during a fight (`GreyTown._breath` waits on `Combat.on_top`) and isn't drawn in one more than 45 m from the join (`tidesend.gd`, `UNSEEN`).
- `BattleFoe.sick` is the share of a foe's health that farts have taken. `_look_sick` turns it greener, wobblier and gaggier from that, and a foe that bursts bursts as green and as big as it was sick. From `CHUNDERS_AT` on, every fart that lands also brings its lunch up (`_chunder`, `BattleStage.chunder`), and so does dying, because one Toot finishes a blobling outright. The gauges stand still for it.
- `RoadFight.here(scene)` gives a `place` where Pip stands, if the ground is flat for five metres round; the debug menu's fight uses it.
- Pictures and checks of one clearing: `scratch/road_fights/in3d.tscn -- --only=1 --pics=/tmp/in3d`; `--end=ran` or `--end=lost` leaves it that way. The debug menu's fight: `scratch/road_fights/debug_here.tscn`. Toot, timed and checked: `scratch/road_fights/toot.tscn -- --only=1 --tap=perfect --pics=/tmp/toot` (or `good`, `miss`, `off`). Every show and shot, checked or in pictures: `shows.tscn` (its header has the names; `--short=1` for the short ones). What holds a fight up, frame by frame: `hitch.tscn`, with the shader cache off as its header says; run it alone.

## What they say
Words: `lines/fights.txt`, by cue; code: `FightTalk` (`scripts/combat/fight_talk.gd`). To add a line, add it under its cue: `Who: words`, and ` | Firefly: answer` for a reply. `Who` is Pip, Firefly, Blob, Blobling, Brute, Swirly (a freed one under a spell) or Foe (any kind).
- A fart has `== toot` (Pip, before the ring), `== hit toot` (whoever got it), `== after toot`. Compost cloud's are by scene (`compost ballet`). The rest (`start`, `ow`, `sick`, `burst`, `waiting`...) are in the file. A new fart or scene needs all three, or `test_fight_talk` fails.
- 66 letters at most, and it must be readable while something else is going on. Which jokes pass: `writing-taste.md` (blobs yelp and gag, they don't make remarks), `.claude/skills/market-insults/SKILL.md` and `docs/plans/voice-sheet.md`.
- Nothing waits for the talk, and the ring hushes it. A fart's words go ahead of anybody else's; the rest leave 3.5 seconds between them. Nobody repeats a line until all of that cue's have been said.
- In code: `_talk.say([cue, the next best], the foe it is about, how often, true for a fart's)`. The arrays are typed, so build the cue first: `[a] if x else [b]` is untyped and fails when it runs, not when it loads.
- Look: `scratch/road_fights/talk.tscn` prints every line as it goes up and pictures each with `--shots=<folder>`.

## On the phone
A `--only` build of Tidesend (`delivery.md`) also needs `'data/battle/*' 'data/battle/foes/*' 'data/battle/groups/*' 'assets/creatures/murk_blob/*' 'assets/combat/backdrops/marsh/*' 'assets/houses/road/*'`. Not yet tried in a build.

## Probe
The side path, from the shut crate to the opened one: `scratch/road_fights/hollow.tscn`. How each group stands on the road, in pictures: `foes_look.tscn`.
```
godot --headless --fixed-fps 60 --path . res://scratch/road_fights/check.tscn
xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility --audio-driver Dummy --fixed-fps 30 res://scratch/road_fights/check.tscn -- --pics=/tmp/road
```
It runs in the grey Strand and ends with ten crossings of all three fights, health carried. On 2026-12-28 the autopilot won all thirty, with 33 to 64 of 72 health left.

## Gotchas
- **The game is paused in a fight, so a light or glow the place moves by itself stays hanging over it** (2027-01-01): Firefly's lamp in the Swamp Wood washed the whole fight gold. Add such a node to the fight's `hide` list.
- (2026-12-30) Renaming a group in `encounters.json` leaves its old file in `data/battle/groups/`; the builder only tidies foes. Delete it, or `test_battle` fails.
- (2026-12-30) Moving Pip in a probe counts as running, and wakes whatever dozes nearby. Set `road._was = Vector3.INF` after `put_pip`.
- (2026-12-30) The user played the shows and never saw a long one: his menu had only Toot, and the rest were tucked away in the notes. A review item has to put the thing in the ordinary way of play, not behind a button.
- (2026-12-29) Real time inside slow motion is `Feel.real(delta)`, never `delta / Engine.time_scale`: a hit in the middle of a frame changes the scale under a delta that was measured with the old one, and a stop then ends at once. Tweens have `set_ignore_time_scale()`, timers a fourth argument.
- (2026-12-29) The short freezes in a fight (614 ms on the phone) were things drawn for the first time: in Compatibility a shader is built when it is first seen. With the cache off the worst frame after the murk went from 1,151 ms to 341, against 143 for a middling one. The last of them (6 s here) was the next district, which finished building mid-fight and was then looked at in a close-up. Look for what wasn't there when the fight opened.
- (2026-12-29) After running from a fight the foes come after Pip again, so a probe that waits about gets a second fight. `in3d.gd`'s `stop()` holds them, and lets the next district finish before quitting, which is what most of the crashes on the way out were. `--end=lost` still crashes after its result.
- (2026-12-29) Fart clouds are big: in a shot from the front the camera is inside one. Give `_let_go` a `nearer` below 0 there, so it is drawn behind him.
- (2026-12-28) A probe that quits in the middle of a road fight aborts on the way out ("corrupted size vs. prev_size"). It did so before the farts too, and never when the fight is finished first. One that stays more than about 20 s on the road can print its result and then hang as it exits, fart or no fart: run it under `timeout` and go by what it printed.
- (2026-12-28) A `FluidFartCloud` that warmed up with drawing switched off shows a grey square the first time. The cloud needs its first eight frames drawn.
- (2026-12-28) In a cloud session `git status` can hide a new file for good: the sandbox adds files it sees untracked to its own ignore list. `data/battle/statuses.json` was left out of a merge that way. Before merging, check new files with `git ls-files <file>`, or run the tests in a clean `git worktree` of what was pushed.
- (2026-12-28) A lambda keeps its own copy of a local: a node it makes has to go in a member variable, or it is null outside.
- (2026-12-28) A district scene run alone answers `--shot=` itself and quits. A probe that holds one needs a different argument.
- (2026-12-28) The on-screen stick presses the move actions without sending events, so menus that listen for events don't see it (`TurnFight._touch_stick`).
