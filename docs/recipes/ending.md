# Recipe: the ending (after Wickwater's finale)

`scenes/ending.tscn` (`scripts/ending.gd`, THE-254) is the Christmas game's proper ending. It plays at the end of the far road. About two and a half minutes if nobody presses anything.

## What plays
1. **evening**: the village at dusk, four lines, the crowd round the bandstand in live 3D (`scripts/ending_crowd.gd`). On the last line Pip walks in to the stool they saved, and they turn and wave.
2. **road**: Pip and Firefly at the top of the far road. The lamps catch one after another, he sets off, "To be continued".
3. **credits**: `lines/credits.txt`, read when it runs, beside an album of what became of everybody. The roll and the album always end together, however long the credits get. Holding Talk speeds both up.
4. **dedication**: Pip walks back to say goodbye under "for Christine". It waits for Talk, then goes to the title.

Fart works throughout. Talk moves on a line at a time.

## Change it
- **Words**: `lines/ending.txt`. The dedication is the scene's `dedication`.
- **Album**: one line a photo in `== album`: portraits | place | name | caption | check. A photo whose check fails is left out, so she only sees what she did. (Run by itself, before `wickwater_done` is set, it shows every photo.)
- **A new place behind a photo**: add it to `PHOTOS` in `tools/ending/make_art.py` and run that. The pictures are copies because the Windows build leaves most of `assets/screens/` out.
- **Who stands in the crowd**: `CAST` in `ending_crowd.gd`, by where their feet are on the painting. Only use creatures the Windows build keeps (`export_presets.cfg`).

## Where it's hooked up
The far road's exit goes to the "to be continued" card (`tools/district3d/wickwater_hand.json`). `Release.or_ending` (used by `ScreenChanger.go` and by the 3D district's own way out) swaps that card for the ending once `wickwater_done` is set, so the player can finish side quests after the finale and leave when she likes. It ends on the title, and Continue puts her back on the road. To play it from anywhere: `ScreenChanger.go(Release.ENDING, &"")`, with `Ending.return_to` set first to come back somewhere other than the title.

## Check it
- `godot --headless --path . res://tests/run_tests.tscn -- only=ending`: plays it through on keyboard, on pad and untouched. About 40 seconds.
- Pictures: the command at the top of `tools/ending/capture.gd`, about 10 seconds a part. It draws only the frames it saves.

## Gotchas
- (2026-12-22) A glowing `KitCreature` (Mistle, `glow` above 0) draws a black box in a see-through viewport, because the glow is additive. Leave glow at 0 there.
- (2026-12-22) With `RenderingServer.render_loop_enabled` off, a SubViewport's picture arrives a frame late: call `force_draw()` more than once before saving.
