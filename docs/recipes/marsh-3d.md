# Recipe: the Prologue's marsh screens in 3D

The four painted marsh screens (arrival, sign, lily pad pool, light in mist) can be shown as 3D places in the overworld's
look. The paintings are the default until the user says yes to the 3D ones.

## The switch
- Debug menu, "Marsh in 3D": this machine only, kept for next time, and it changes over at once on a marsh screen.
- The in-game review list (V or R3), "The marsh in 3D": shows it for that item only.
- `marsh_3d` in `release.json`: the default for everybody, builds included. Set it `true` to ship the 3D marsh.

## How it works
- The painted `Screen` stays underneath and runs everything: walk area, story scenes, villagers, minigame hosts, exits,
  saves. Nothing in `lines/`, a save or the route knows about the switch.
- `scripts/marsh_view_3d.gd` hides the painting and mirrors it: each frame Pip, the villagers and the props stand where
  their painting pixels say. The live models are lifted out of their viewports, so they animate themselves. A
  cutscene's camera steps steer the 3D camera.
- `scripts/marsh_land_3d.gd` builds the place, on top of `PrologueOverworld` (ground, grass, trees, water, light). Each
  place is one row in `PLACES`: length, haze, ponds (painting pixels and a radius in metres), reeds, dry banks.
- Off the painted path Pip may walk `grow` metres further each side, less the water. A 3D save made there puts him back
  on the path when it's opened on the painting.

## Checking a change
- `run_tests.tscn -- only=marsh_view_3d`: the painted marsh's own story tests again in 3D, plus ways through, wading, steps, saves.
- The bot, both ways: `bot.tscn -- --bot --from=marsh --marsh3d`, and `--stress --marsh3d` for the rough player.
- Pictures: `tools/prologue_probe/scratch/shot.sh <name> <scene> marsh3d full at=2`, with `R=forward_plus` for the PC's
  renderer. Compatibility comes out much brighter, so judge light and mist in Forward+.

## Gotchas
- 2026-12-22: anything a villager stands on needs a row in `banks`, or the pool swallows it.
- 2026-12-22: a scene may start wherever Pip happens to stand, so every walkable spot must be dry. The wading test guards it.
- 2026-12-22: `Geometry2D.offset_polygon` treats a clockwise outline as a hole and returns nothing useful. Reverse it first.
- 2026-12-22: the wide shot of the sign needs its own camera mark (`looks`), because the painted sign and the 3D one don't line up.
