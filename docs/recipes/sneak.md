# Recipe: the Cypress Banks sneak (two grey tests)

What it's for and what was agreed: `docs/plans/tidesend-districts.md`, "Cypress Banks: the sneak". The card is THE-405.
Open it from Review (item 272) or F1, Fights and minigames, "The Cypress Banks sneak, a grey test". The pause menu is the way out.

- `scenes/grey/cypress_sneak.tscn` is a `MinigameArena` running `scripts/minigames/sneak_test.gd` (a `StageGame3D`). It isn't a minigame
  spot and nothing in the story leads to it.
- `scripts/minigames/sneak_levels.gd` holds the three layouts as numbers: stairs, doorways, balconies, bell boards, lights, people, loot.
  Change a level there. The feel is in the `@export`s of `sneak_test.gd`: `light_seconds`, `gaze_seconds`, `calm_seconds`, `pace`,
  `look_seconds`, `pip_speed`.
- **One rule for every decoy:** `noise(at, reach)` sends every light and person within reach to look there. A fart and a bell board both
  call it. A new trap should too, so there is nothing more to learn.
- **A doorway hides him completely:** a door shuts on him and only his eyes show in the slot (`_doors`). An alcove that only half hides would
  need its own rule.
- **Close beside somebody he is noticed** whichever way they face: `BESIDE` metres, `BESIDE_RATE`. They turn towards him, so there is a moment to move.
- **Whoever caught him carries him** (`_catcher`, `_come_over`): the nearest person on his walk, in their own skin. If only a light had him
  and nobody was by, it is a frog from nowhere.
- **Caught, he is locked in the wash house** (`_lock_in`, `_step_cell`, `SneakLevels.CELL`). It uses the same rule as everything else: a noise in
  there brings whoever locked him in to the door, they open it and go to look, and the door is open till they are back out. If he is still in there
  they lock it again, so it can always be tried again. Out, he is one level down from where he was caught. The break-in doesn't do this yet (`_locks_up`).
- **`alert`** goes up by one each time he is caught (two at most) and makes everybody notice him 20% quicker each; getting up a level clears it.
  The tests do every level at two; `scratch/sneak/alert.tscn` shows where the autopilot gets caught.
- **The stairs are cover:** nobody sees across more than a metre of height, so he can wait on them and look before stepping up.

- **Three ways to make noise:** a fart (everybody near, and the lights), a whistle (`sneak_whistle`, the nearest person only) and a
  pebble (`sneak_pebble`: hold, aim, let go; heard where it lands, three to a place). The two actions are added in code.

## The second test: the break-in
`scenes/grey/cypress_break_in.tscn` (Review item 275, THE-407) runs `sneak_house.gd`, which extends `sneak_test.gd`. `sneak_rooms.gd` holds
its four places as numbers: the bank, the drain, the kitchen and the study, each with its own camera.
- A place is `floors`, `walls` (only seen), `things` (in the way, and nobody sees through them), `closets`, `hatches`, `doors` and maybe a
  `box`. Doors work by walking on them; the rest by Talk (`beside()` says what Talk would do).
- To make another kind of place, override `_build_place`, `_view`, `_unseen`, `_use`, `_put_down` and `_stops` of `SneakTest`.
- The house learns: `BOX_WISE` looks at the box and they lift it, `CLOSET_WISE` hidings and they open closets near a noise.

## Checking it
- `godot --headless --path . res://tests/run_tests.tscn -- only=sneak`: an autopilot does every level uncaught, using copies of the lights and
  people run ahead to see if a dash would work (`dash_works`). It fails when a change makes a level impossible, or when somebody who stands
  guard can be run past. A new level needs a `bot` line: its safe stops, in order.
- The break-in's ways through are two test files (`only=sneak_way_door`, `only=sneak_way_drain`) so they can run side by side with
  `only=sneak_house`; `only=sneak` runs the lot. Its autopilot lines are `bots` in `sneak_rooms.gd`, one for each way in.
- Pictures (either scene): `xvfb-run -a godot --path . --resolution 1280x720 --rendering-method gl_compatibility res://scenes/grey/cypress_sneak.tscn -- --shot=<dir>`

## Gotchas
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
