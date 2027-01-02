# Recipe: the release switch and unlocking regions

For the Christmas build (DECISIONS, 2026-12-18): Christine's copy (now the Windows gift build, `updates.md`) holds only what is finished, and later regions are unlocked in it as they are. One file decides: `release.json` at the repo root.

While the game is being built, the gate is off and every region is set `true` (DECISIONS, 2026-12-19): builds and the editor alike open everything, and Start opens `intro`, then `start` (below), gate on or off. Turn the gate back on, with the regions that are finished, for a release.

- `christmas`: the same switch for the two Windows builds, which carry the export feature `christmas`. There the gate is always on and `christmas.regions` stands in for `regions`: the four Prologue screens and Wickwater open, the rest shut (THE-238). The editor and the web build ignore it. To let a later region into Christine's copy, open it here.
- `regions`: `true` (a whole region), a list of screen ids (part of one: the Prologue is four marsh screens), or `false` (shut). Regions and their screen prefixes: prologue `m1_`, wickwater `h1_`, tidesend `r12_` and `h2_`, tendwell `r23_` and `h3_`, lowmere `r34_` and `h4_` (`scripts/release.gd`, `REGION_OF`). Screens with no prefix (the slice's marsh, boardwalk, stream) are always open.
- `gate`: true turns the gate on in an exported build. The editor ignores it, so every screen can still be run and probed.
- `intro`: the scene the title's Start opens first (the fakeout, `scripts/fakeout/`); `start`: the first screen after it. Start also sets the story flag `prologue`, which plays the beats in `lines/prologue_map.txt`. The map's optional third column holds extras: `give:<item>`, `after:woken:<npc>` (hold the scene until that villager is awake) and `flight:<cutscene>` (play that cutscene after the lines, with a post-runner squirrel at `World/Squirrel`); `stand:` and `hint:` are explained at the top of the map. The scenes on painted screens are cutscenes: camera moves, walks and props sit between the lines in `lines/prologue.txt`. Minigame hosts keep off a screen until its scenes are over. The marsh order (THE-214, DECISIONS 2026-12-20): first land, first puddle, first tub, the fairy and the frog drummer (he guards the pool's exit until a fart wakes him), Firefly, spread the light, "Who's her?", the squirrel flight, then the overworld.
- When Pip steps into an exit that leads into a shut region or a screen not in its list, `ScreenChanger.go` sends him to `scenes/end_card.tscn` ("to be continued", then the credits). The last Prologue screen's top exit leads to the Prologue overworld (`scenes/prologue_overworld.tscn`, THE-172); its gate leads to Wickwater in 3D (`scenes/wickwater_3d.tscn`, region prefix `wickwater_`), which is the end card while `wickwater` is shut.
- `tools/build/set_regions.py` (run by `build.sh` and `build.bat`) rewrites every export preset's `exclude_filter` from the same file, so a shut region is also left out of the build. Commit the regenerated `export_presets.cfg`.

## Unlocking a region
1. Set it `true` under `christmas.regions` in `release.json` (or add screen ids to its list). The top-level `regions` are already all open and don't reach her copy.
2. Make sure the exit that leads into it is wired (the last screen of the region before it).
3. `tools/build/build.sh`, then send her the update (`updates.md`; only on the user's word). Saves are not touched: nothing about the switch is written to a save, and the screens that were in an older build are still in the new one.

## The first play of Tidesend (THE-487)
A build of its own for Christine's first look (the user, 2027-01-02), beside her Christmas game, which it doesn't touch: export preset "Windows First Play"
(feature `firstplay`), made by double-clicking `tools/build/first_play.bat` on the PC, so the private music is in. `Release.first_play()` is all of it:
Start opens The Divide; saves go to `user://saves_first_play/`; only The Divide and the Strand road can be walked to (`tidesend.gd`, `_shut`); the strip never
names another district; the morning after Day 1 ends on "to be continued" (`divide_quest.gd`, `_first_play_over`), and Continue goes on from there.
Debug and review tools are off, Extras is gone, and it never updates itself. In the editor: run with `-- --first-play`.
Check: `godot --headless --fixed-fps 60 --path . res://scratch/first_play/probe.tscn -- --first-play`, and `scratch/first_play/end.tscn -- --first-play --bot` for the
  ending: nothing may start between the last scene and "to be continued" (`still_for` holds the town), as the player presses Talk right through it.
- **Start a second player fresh** by deleting `saves_first_play` in `%APPDATA%/Godot/app_userdata/Pip FF7/`, if somebody has tried it on that PC first.

## Saves across builds
`tests/test_release.gd` saves on the last Prologue screen with Wickwater shut, opens it, and checks the save loads with its flags, items and woken villagers. On the web, saves live in the browser's storage for the page's origin (the host), so they survive a new build on the same address. A build must keep every screen an old save can sit on.

## Not decided
Option B from THE-166: a small config file next to the game on the host that the build reads at start, so an unlock needs no rebuild. Not built; `Release` reads the baked file only.
