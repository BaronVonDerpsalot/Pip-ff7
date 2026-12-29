# Recipe: the Cypress Banks sneak (a grey test)

What it's for and what was agreed: `docs/plans/tidesend-districts.md`, "Cypress Banks: the sneak". The card is THE-405.
Open it from Review (item 272) or F1, Fights and minigames, "The Cypress Banks sneak, a grey test". The pause menu is the way out.

- `scenes/grey/cypress_sneak.tscn` is a `MinigameArena` running `scripts/minigames/sneak_test.gd` (a `StageGame3D`). It isn't a minigame
  spot and nothing in the story leads to it.
- `scripts/minigames/sneak_levels.gd` holds the three layouts as numbers: stairs, doorways, balconies, bell boards, lights, people, loot.
  Change a level there. The feel is in the `@export`s of `sneak_test.gd`: `light_seconds`, `gaze_seconds`, `calm_seconds`, `pace`,
  `look_seconds`, `pip_speed`.
- **One rule for every decoy:** `noise(at, reach)` sends every light and person within reach to look there. A fart and a bell board both
  call it. A new trap should too, so there is nothing more to learn.
- **The stairs are cover:** nobody sees across more than a metre of height, so he can wait on them and look before stepping up.

## Checking it
- `godot --headless --path . res://tests/run_tests.tscn -- only=sneak`: an autopilot does every level uncaught, using copies of the lights and
  people run ahead to see if a dash would work (`dash_works`). It fails when a change makes a level impossible, or when somebody who stands
  guard can be run past. A new level needs a `bot` line: its safe stops, in order.
- Pictures: `xvfb-run -a godot --path . --resolution 1280x720 --rendering-method gl_compatibility res://scenes/grey/cypress_sneak.tscn -- --shot=<dir>`

## Gotchas
- **The top of a stair must not be in somebody's sight all the time** (2026-12-29): a person whose beat ended 2.5 m from the stairs caught
  him the moment he arrived. Keep a beat's end about 4 m off.
- **A guard with a narrow gaze can be run past along the edge of the walk** (2026-12-29): one who stands still sees 0.9 rad either side.
- **A real spotlight lies about where the light is** (2026-12-29): without shadows it falls through the walk and lights the one below, where
  he is safe. The pool and its beam are drawn meshes, exactly the size of the rule.
