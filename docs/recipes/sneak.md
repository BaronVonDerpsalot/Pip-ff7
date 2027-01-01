# Recipe: the Cypress Banks sneak (three grey tests)

What it's for and what was agreed: `docs/plans/tidesend-districts.md`, "Cypress Banks: the sneak". The card is THE-405.
Open it from Review (item 272) or F1, Minigames and fights, "The Cypress Banks sneak, a grey test". The pause menu is the way out.

- `scenes/grey/cypress_sneak.tscn` is a `MinigameArena` running `scripts/minigames/sneak_test.gd` (a `StageGame3D`). It isn't a minigame
  spot and nothing in the story leads to it.
- `scripts/minigames/sneak_levels.gd` holds the three layouts as numbers: stairs, doorways, balconies, bell boards, lights, people, loot.
  Change a level there. The feel is in the `@export`s of `sneak_test.gd`: `light_seconds`, `gaze_near`, `gaze_far`, `calm_seconds`, `pace`,
  `look_seconds`, `pip_speed`.
- **One rule for every decoy:** `noise(at, reach)` sends every person within reach to look there. A new trap should call it too, so there is
  nothing more to learn. The lights only follow the bells: "farts shouldn't alert the spotlights, only the guards" (the user, 2027-01-01).
- **Nobody can be run past.** The far edge of a gaze catches him in `gaze_far` seconds, less than it takes to cross, running is heard `STEPS`
  metres off whichever way they face, and the ring holds for `HOLDS` seconds before it empties. Creeping (`creep`, or the stick half way) is silent.
- **Half seen** (`GLIMPSE` of the ring), somebody says so and comes to look where he was, with their eyes open (`_notice`, `what` is
  "glimpse"). Nose down over any other noise they see nothing (`_blind`). A room done with nobody half seeing him gets a word (`_praise`).
- **A doorway hides him completely:** a door shuts on him and only his eyes show in the slot (`_doors`). An alcove that only half hides would
  need its own rule.
- **Close beside somebody he is noticed** whichever way they face: `BESIDE` metres when he creeps, `STEPS` when he runs.
- **Whoever caught him carries him** (`_catcher`, `_come_over`): the nearest person on his walk, in their own skin. If only a light had him
  and nobody was by, it is a frog from nowhere.
- **Caught, he is locked in the wash house** (`_lock_in`, `_step_cell`, `SneakLevels.CELL`). It uses the same rule as everything else: a noise in
  there brings whoever locked him in to the door, they open it and go to look, and the door is open till they are back out. If he is still in there
  they lock it again, so it can always be tried again. Out, he is at the start of the level he was caught on. Being caught never makes it harder;
  from the third time (`EASY_AFTER`) nobody bothers to lock the door.
- **Straight to one bit:** the flag `cypress_begin` (`BEGIN`) set to "room:2", "cell:2" (just caught there) or, in the heist, "dance". Review
  items set it in `jump.flags`.
- **The music** is `sneak_music.gd` driving `assets/music/spy/`: it tightens as the ring fills or somebody is after him, and is muffled while he
  hides. The tune is our own, from `tools/music/spy_tune.py`.
- **The stairs are cover:** nobody sees across more than a metre of height, so he can wait on them and look before stepping up.

- **Three ways to make noise:** a fart (everybody near), a whistle (`sneak_whistle`, the nearest person only) and a
  pebble (`sneak_pebble`: hold, aim, let go; heard where it lands, three to a place). The two actions are added in code.

## The second test: the break-in
`scenes/grey/cypress_break_in.tscn` (Review item 275, THE-407) runs `sneak_house.gd`, which extends `sneak_test.gd`. `sneak_rooms.gd` holds
its four places as numbers: the bank, the drain, the kitchen and the study, each with its own camera.
- A place is `floors`, `walls` (only seen), `things` (in the way, and nobody sees through them), `closets`, `hatches`, `doors` and maybe a
  `box`. Doors work by walking on them; the rest by Talk (`beside()` says what Talk would do).
- To make another kind of place, override `_build_place`, `_view`, `_unseen`, `_use`, `_cell_spec` and `_stops` of `SneakTest`.
- The house learns: `BOX_WISE` looks at the box and they lift it, `CLOSET_WISE` hidings and they open closets near a noise.
- Caught, he is in the coal cellar (`SneakRooms.CELL`): the wash house's door, and a grating he can only lift while whoever is outside is
  busy (`_lift_grate`). Pebbles go through the bars.

## The third test: the heist
`scenes/grey/cypress_heist.tscn` (Review item 288, THE-415) runs `sneak_heist.gd`, which extends `sneak_house.gd`: laundry, kitchen, long
gallery, study. `sneak_heist_rooms.gd` holds them as numbers and says what each key means. What comes after it: `../plans/cypress-heist.md`.
- **Every new trick answers one of three questions**, so put a new one in the matching function: who can see him (`_fooled`, in a cap or
  with the tray), who goes to a noise (`noise`: the butler's `wise`, the nervous one's scream), who follows him (`_tick_newt`, smells in `crumbs`).
- A person is made special by `who` in the numbers: `butler`, `nervous`, `master`. Keep the butler on a beat, never standing guard: once
  he's wise to everything, waiting for him to walk past is all that's left.
- A room wider than the screen has `follow` in its `view`: how far the camera goes along with Pip. Rooms go up to 24 m either side (`_region`).
- A fart down a pipe to another room is kept in `_piped`; whoever would have heard it is stood round the pipe when he gets there.
- **The dance** is `sneak_waltz.gd`: one press a bar, on ONE. White arrow his step, gold arrows Pip's, one white bar to two gold, all of it on
  the floor round their feet with a ring that closes on the beat, so there is one place to look. `LESSON` comes first, waits for him and hurts
  nobody. Its furniture is `FURNITURE` in the rooms' file, so the walk and the dance agree. It keeps time with what is heard (`_catch_up`).

## Checking it
- `only=heist` does the third test's rules and an autopilot from the laundry to the letters, going through the doors as a player does.
- `godot --headless --path . res://tests/run_tests.tscn -- only=sneak`: an autopilot does every level uncaught, using copies of the lights and
  people run ahead to see if a dash would work (`dash_works`). It fails when a change makes a level impossible, and `only=sneak_runner`
  when somebody can get through by just running (`SneakRunner`; `scratch/sneak/runner.tscn` prints every room). A new level needs a `bot` line: its safe stops, in order.
- The break-in's ways through are two test files (`only=sneak_way_door`, `only=sneak_way_drain`) so they can run side by side with
  `only=sneak_house`; `only=sneak` runs the lot. Its autopilot lines are `bots` in `sneak_rooms.gd`, one for each way in.
- One room, one way, with a line every half second: `scratch/sneak/way.tscn` (its header says how). For tuning a room the autopilot can't do.
- Pictures (any of the three): `xvfb-run -a godot --path . --resolution 1280x720 --rendering-method gl_compatibility res://scenes/grey/cypress_sneak.tscn -- --shot=<dir>`

## Gotchas
- **"Uncaught" isn't "can't be cheesed"** (2027-01-01): the autopilot proved every room possible while the user ran past the edge of every cone.
  Test the lazy way through as well as the good one.
- **A test that steps the game by hand doesn't move tweens** (2027-01-01): a thrown pebble never lands. `--fixed-fps 30` headless runs the real
  loop as fast as it can, tweens and all.
- **Run `only=left_scenes` too** (2026-12-31): it reads every script for loops that wait without checking `is_inside_tree()`, the picture
  helpers included, and turned main red after the heist's own tests had passed.
- **Opening each room by hand hides a bad door** (2026-12-31): a landing 0.6 m from the way back sent him straight out again, and the
  autopilot missed it while its test opened every room itself. Let the test walk through.
- **What the rules do to people must be in `dash_works` too** (2026-12-31): somebody turning to him as he brushed past wasn't, so the autopilot
  ran into a gaze it hadn't foreseen. They also turned at once, which nobody could react to; now it takes about half a second.
- **The top of a stair must not be in somebody's sight all the time** (2026-12-29): a person whose beat ended 2.5 m from the stairs caught
  him the moment he arrived. Keep a beat's end about 4 m off.
- **A guard with a narrow gaze can be run past along the edge of the walk** (2026-12-29): one who stands still sees 0.9 rad either side.
- **A real spotlight lies about where the light is** (2026-12-29): without shadows it falls through the walk and lights the one below, where
  he is safe. The pool and its beam are drawn meshes, exactly the size of the rule.
- **A person who guards one spot sees 6 m and 0.9 rad, further than it looks** (2026-12-29): a closet or safe stop has to be outside that,
  or there is never a moment to step out. The autopilot waiting for ever at a closet means this.
- **Somebody near a lid hears it and is on him as he climbs out** (2026-12-29): start their beat on the far side of the room.
