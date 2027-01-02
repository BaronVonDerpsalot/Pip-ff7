# Recipe: the Jammed Gate quest and Get the Washing In

The Divide's main quest (THE-368), out of `docs/plans/divide-story.md`. Later Tidesend districts can copy its shape.

## What is where
- `scripts/towns/divide_quest.gd`: how far Pip has got, the levers, the handle in the mud, the wet footprints, the words under the
  minimap (`next_step`), every quest scene, and `check()`. It keeps itself in the player's save (`GameState.towns["divide"]`), with who has said
  what (`district-joins.md`, "Saving"). The quest log reads it from there: `divide_gate` in `lines/quests.txt`, so a step whose key changes here changes there too.
- `scripts/towns/washing_game.gd`: the minigame, played on the tenement itself. Decks and stairs come from the building's own `trail`.
- `scripts/towns/divide_folk.gd`: which talk comes next (`next_for`) and the choices on them (`_asks`). `LATER` lists talks only the quest plays.
- `scripts/towns/the_divide.gd`: the hooks: `_near`, `_ride`, `set_tide`, `_tide_level`, `murk_blows_off`, `light_up`, `_as_he_left_it`.

- `scripts/towns/tad_day.gd`: Tad's first day, threaded through the quest (THE-362): the flypast in `dv_arrive`, the landing once the handle is
  out of the mud, dusk once the gate is down, the cousins on the bridge, and Tad fetching Pip home. `evening()` holds the quest open until the bed.
- `scripts/towns/tad_bedtime.gd`: the night indoors, in the real `TadHome`. `scripts/towns/town_dusk.gd`: day, dusk and night over any grey town.

## The arrival, and what waits for it
`DivideFolk.watch` starts three scenes as Pip walks in: `first_sight`, `arrive` (the greeters, Tansley and Pobble), then `toll` at the counter; and `row` once, when he first comes near a cousin after that. `explained()` says whether Tolliver has told him; the
rod and `DivideQuest.owes` wait for it. See it as a player would: `scratch/tad_day/arrive.tscn -- --out=<dir> walkin`.

## Tad's talk comes with the story
- `TadDay.SMALL` and `ready_for`: each talk waits for its moment (the sea coming back, the murk, the bridge, the sign, the washing, a race), and he tells
  one new thing a visit. A visit ends once Pip has been 25 m away. With nothing new he says the last thing again. A new talk needs a line in both.
- He isn't at his boat, and its doors are shut, until he has landed, met Pip and flown home (`tad_home`). The race starter leaves the garage off his list until then.

## His quiet moments
The user, 2027-01-01: "I'd like the moments where tad cares for pip to be more poignant, more thoughtful, and perhaps slower burning. It's okay for
the camera to linger on tad as he thinks, and marvels at pip and firefly's endurance. It's good to see him catch a frog in his throat, or a sad sigh."
- Each is a beat with the window away, before the line it leads to (`DialogueBox.beats`): `_looks_at_them`, `_tad_sighs` and `_linger` in `tad_day.gd`,
  `_takes_a_moment`, `_looks_on` and `_linger` in `tad_bedtime.gd`. Talk moves on from one after `BEFORE_TALK` seconds.
- What he can do meanwhile is in `tad.gd`: `look_at_spot`, `sigh`, `gulp`, `blink`. His sigh is breath made in code, since his voice bank has none.
- When he looks down at Pip, put the camera under his face (`_on_tad`'s `low`), or his cap hides it.
- Days 2 to 7 in `lines/tad.txt` aren't staged yet. Stage their tender scenes this way too.

## Get the Washing In
The wind takes each floor's washing in turn, the top one first (`TAKEN_AT`), and Pip starts at the top. `gust(floor)` is how hard it blows there: it
bends the cloth, draws the streaks and leaves, and slows him when he runs into it. Pictures: `scratch/the434/probe.tscn`.

## A day ends at bed, not on a clock
- Dusk falls when the main quest is done and stays until Pip has a word with either cousin. Everything else still works in the evening.
- A save from before Tad, with the quest finished, goes back to the empty harbour with the handle still in the mud, so nobody misses him.

## Who sets the tide
- The levers and the race, nobody else. While the quest needs the water somewhere (`DivideQuest.tide()`), `set_tide` sends it there whatever
  a race's winner wanted; race day itself (`folk.away`) is let through.
- While the gate is jammed the middle tide sits at `STUCK`, so the west bank is mud and the east is wet.
- `_water_goes` starts from a level where there is something to see, so a race can't have done the lever's work already.

## Check it
`godot --headless --fixed-fps 60 --path . res://scenes/grey/the_divide.tscn -- --check=quest`: four orders with races in between, each scene once,
what the save remembers, the levers and mud within reach, and three players at the washing. Pictures of every line:
`scratch/divide_quest/scenes.tscn -- --out=<dir> washing|rod|toll|ferry|mudride|winch|flood|gate|sign|mimes|morning|game` (run the parts side by side, `--fixed-fps 60`).

**Day 2's end** (THE-456): what ends a later day is `lines/days.txt` (`tidesend-days.md`), `TadDay.supper_time()` is the door, and `tad_second_night.gd` is indoors and both
mornings. The `kneel` clip is somebody getting up, so Tad is stopped on its first frame, and `sigh()` folds him up while he is. Saves, light and the way
home over the whole of Tidesend: `scratch/tad_day/evening.tscn` (headless, a minute; `--pics=<dir>` for pictures).

Tad's scenes, the same way: `scratch/tad_day/scenes.tscn -- --out=<dir> flypast|runway|evening|bed|dusk|garage|hut|home2|morn1|morn2|night2`.

## Gotchas
- **A review jump into the story** (2026-12-28): `jump.towns.divide` with `jump.district`; `scratch/divide_walk/jumps.tscn` checks both items that use it.
- **A thing he stands behind needs its own wall** (2026-12-28): a way's rails and a raised gate leaf are only pictures. `PlankWays.rail_walls` and `TidesendTown._fence` make them solid to Pip alone. Check: `scratch/divide_walk/probe.tscn`.
- **A sitter's height is their soles'** (2026-12-28): `sit_talk` puts the seat about 0.35 m above the spot, so take that off the surface they sit on.
- **The arrival's shots go by line number** (2026-12-28): `first_sight`, `arrive` and `toll` pick their camera from `i`, so adding or cutting a line in a `dv_arrive…` talk or `dv_tolliver_gate` means moving the numbers too.
- **Show what they talk about** (2026-12-28): the arrival named the gate and the mud over a shot of Pip, and the user couldn't follow it. `_look_out` points the camera at a place.
- **A shot is staged on the start of its line** (2026-12-28): `tad_day.gd` compares `text.begins_with(...)`, so rewording a first few words loses the camera move, quietly.
- **Frame talkers 10% high** (2026-12-28): the dialogue box covers the bottom quarter, and hid Tad's beak. `_cut` does it for you.
- **Stars and the garage at dusk** (THE-376): the stars are `night-look.md`, "Tidesend's night". `KartTown` asks the town `is_evening()` and `TadHome.dusk()` lights the garage to match. Pictures: `scratch/tad_day/scenes.tscn -- --out=<dir> night|gardusk`.
- **Night is low light, not a dark sheet** (2026-12-28): multiplying the whole picture down turned Tad's lit window blue. `TownDusk` lowers the sun and the air instead.
- **The town's water has holes where there's land** (2026-12-27): raising `_water` over a building showed nothing.
- **Anything to find on a building's front goes outside the rail and unshaded** (2026-12-27): behind the rail, washing was lost among forty painted doors.
- **`Node3D` as the type of a helper that owns typed arrays** (2026-12-27): setting `folk.view = []` failed at run time until `folk` was a `DivideFolk`.
- **Don't re-bake `data/town_maps/divide.json`** (2026-12-27): it came from the user's drawing in the map page. New ways were baked from
  `tools/town_map/maps/divide_try.json` and only those entries copied in.
- **Anything the hint line asks must change nothing** (2026-12-28): `_near()` runs every frame, and it called `_first_step()`, which also turned Pip and the camera. After the first talk both were stuck. Check: `scratch/toll_stuck/probe.tscn`.
- **The gate takes two goes** (2026-12-28): a toot at a held gate only wobbles the murk (`quest.wobble`), Tolliver's `dv_tolliver_soup` teaches Stink cloud (`stinks`, and the `fart_stink` flag fights read), then a fart frees it. A review jump that wants "one fart from free" needs `"stinks": true`.
- **A fart for the gate is nobody else's** (2026-12-28): `folk.freeing` stops a cousin standing by from taking it as a talk of their own.
- **Handles go in one at a time** (2026-12-28): `put_drain/flood/hold`, `quest.unfitted()`. Drain still pulls with two in, or the third could never be uncovered.
- **Checks for round two** (2026-12-28): `scratch/divide_round2/` has the causeway walk (`probe`), the two banks (`murk`, one case a run), the isles reached on foot (`isles`) and pictures of the bench and boards (`bench`).
- **A talk with a camera angle per line** (2026-12-28): the bench's `BENCH_SHOTS` in `the_divide.gd`, set from `play`'s `on_line`, so adding a line means adding a shot. `folk.cinematic` hides the corner map and `folk.firefly_at` keeps her still. See every shot: `scratch/divide_round2/talk.tscn` (press with an `InputEventAction` for `talk`).

- **The talk camera steps round Pip** (2027-01-01): a close shot of Tad taken from where Pip was standing came out as the back of his head. Shoot from
  the other side.
- **A beat with the window away** (2026-12-31): `DialogueBox.beats[line number]` is an async Callable played before that line with the box hidden. Pip's asides to the player use it (`_to_us`, `_back_to_it` in `tad_day.gd`, face mood `aside`).
- **Somebody who has turned to look counts as in the way** (2026-12-31): `look_between` now steps round them. If a talk still has a back across it, the speaker stands on somebody else's stop: the Duchess's was the sign's.
- **Cloth that is pulled** (2026-12-31): `DustCloth` (`scripts/kart/dust_cloth.gd`): `hold()`, a `hand` to follow, `let_go()`. Tad's sheet uses it.
- **Changing one person's clip in a crowd** (2026-12-31): `Dictionary.merge` keeps the old value unless told `merge(x, true)`.
- **Stills of one stretch of a long Tad scene** (2026-12-31): `--every=<frames> --from=<frame>`.

## Where to go (TownGuide, THE-362)
`DivideQuest.targets()` says where each step of `next_step()` is, and `TownGuide` draws it: a gold mark, an arrow ahead of Pip, a trail on the
minimap and map, and the story's people by name on the map. **A new step needs its target**, in the same order of cases as its strip
words. `hunt: true` is for a thing to find: the mark stands a few metres off it and goes once he is near, and Firefly glows from blue
(cold) to red (hot). `side: true` is something he may do, never where the arrow points. Which quest is followed, the strip and the trail: `in-trouble.md`.
