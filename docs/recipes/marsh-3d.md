# Recipe: the Prologue's marsh screens in 3D

The four painted marsh screens (arrival, sign, lily pad pool, light in mist) can be shown as 3D places in the overworld's
look, and they are by default (the user's yes, DECISIONS 2026-12-22). The paintings are still there behind the switch.

## The switch
- Debug menu, "Marsh in 3D": this machine only, kept for next time, and it changes over at once on a marsh screen.
- The in-game review list (V or R3), "The marsh in 3D": shows it for that item only.
- `marsh_3d` in `release.json`: the default for everybody, builds included. `true` since 2026-12-22; `false` brings the paintings back.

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

- Firefly here and on the overworld is `Firefly3D` (`scripts/firefly_3d.gd`): the orange beetle in scenes and
  in talks she has a line in, a bright light otherwise (`on_stage`, `form`). Wickwater's is `FireflyCompanion`. The
  painted screens keep the drawn `FireflyFollower`, which still decides where she flies.
- The dustbin at the pool's dead end is `MarshBin` (`scripts/marsh_bin.gd`), placed by `bin` in `PLACES`; 3D only.
- The mud bubble at the edge of the pool is `MarshBubble` (`scripts/pokes/marsh_bubble.gd`), placed by `bubble` there; 3D only.
- Pip's own footprints and splashes are `MarshSteps` (`scripts/marsh_steps.gd`), here and on the walk to Wickwater. Two draws in
  all, none on Low. Pictures: `tools/marsh_steps_probe`.
- Steps made for these scenes (`lines/cutscenes.txt`, top): `wipe`, `prop <name> pocket <who>`, `prop <name> held <who>`
  and `view ahead` (the camera cuts to in front of Pip, looking back at whoever is after him).
- `prop X held Who` when X isn't in the scene yet pops it out of the holder, growing; `pocket` shrinks it away.
- Mistle's and Firefly's wings are cut from their models at run time and drawn as a blur (`BuzzWings`), so no model file changes.
- The walk to Wickwater ends at dusk (`PrologueDusk`): light, lanterns and a lower camera, from the second line of
  `pr_overworld`. At the gate `pr_nightfall` plays and `FirstSight` says "The next morning" over the town's name.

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
- 2026-12-22: `Feel`'s shake used to write the camera's zoom outright, so any shake during a close-up snapped the view wide. It now adds to what is there. Anything else that nudges a camera must do the same.
- 2026-12-22: the toon fill has its own sun (`light_dir`), set for a camera in the south. Look from the north and everybody is in shade unless it's turned round (`MarshView3D._light_side`).
- 2026-12-22: Compatibility renders of these scenes reach about 15 game seconds a minute in the cloud. Skip ahead with `flags=beat:...` and `pip=x,y` rather than waiting for a scene to come round.
- 2026-12-22: Godot renames a second node with the same name, so tell props apart by their texture, never by node name: footprints 2 onwards had been standing up as cards.
- 2026-12-22: a scene that waits on something Pip does (`after:woken:`) must hold him from that moment. Left free, he walked back to the sign and met Firefly before she was introduced.
