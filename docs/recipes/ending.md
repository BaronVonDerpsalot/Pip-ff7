# Recipe: the ending (after Wickwater's finale)

`scenes/ending.tscn` (`scripts/ending.gd`, THE-254) is the Christmas game's proper ending. It plays at the end of the far road. About two and a half minutes if nobody presses anything.

## What plays
1. **evening**: the village at dusk, four lines, the crowd round the bandstand in live 3D (`scripts/ending_place.gd`), dancing, chatting and stamping by turns while it gets late. On the last line Pip walks in to the stool they saved, and they turn and wave.
2. **road**: Pip and Firefly at the top of the far road. The lamps are already lit (they caught in `road_lights`, back in the game), he sets off, "To be continued".
3. **credits**: `lines/credits.txt`, read when it runs, beside an album of what became of everybody. The roll and the album always end together, however long the credits get. Holding Talk speeds both up.
4. **dedication**: Pip walks back to say goodbye under "for Christine". It moves on with Talk, or by itself after about 18 seconds, to the devlog (`devlog-credits.md`) and then the title. If there is a QR code to hold up, that still waits for a press.

Fart works throughout. Talk moves on a line at a time.

## Change it
- **Words**: `lines/ending.txt`. The dedication is the scene's `dedication`.
- **Album**: one line a photo in `== album`: portraits | place | name | caption | check. A photo whose check fails is left out, so she only sees what she did. (Run by itself, before `wickwater_done` is set, it shows every photo.)
- **A new place behind a photo**: add it to `PHOTOS` in `tools/ending/make_art.py` and run that. The pictures are copies because the Windows build leaves most of `assets/screens/` out.
- **Who stands in the crowd**: `CROWD` and `BAND` in `ending_place.gd`, in metres (the stage is at z -6, the camera at z 11). What each does by turns: `MOODS`. Only use creatures the Windows build keeps (`export_presets.cfg`).

- **The two places**: `_village()` and `_road()` in `ending_place.gd`, small sets of the village's own houses, trees and paint. `EndingPlace.view(&"road")` gives one as a picture that fades like any other. The painted backgrounds in `assets/ending/` are only used by the album now.
- **No devlog after it**: empty the scene's `devlog`.

## Where it's hooked up
The far road's exit goes to the "to be continued" card (`tools/district3d/wickwater_hand.json`). `Release.or_ending` (used by `ScreenChanger.go` and by the 3D district's own way out) swaps that card for the ending once `wickwater_done` is set, so the player can finish side quests after the finale and leave when she likes. It ends on the title (through the devlog), and Continue puts her back on the road. To play it from anywhere: `ScreenChanger.go(Release.ENDING, &"")`, with `Ending.return_to` set first to come back somewhere other than the title.

## Check it
- `godot --headless --path . res://tests/run_tests.tscn -- only=ending`: plays it through on keyboard, on pad and untouched. About 40 seconds.
- Pictures: the command at the top of `tools/ending/capture.gd`, about 10 seconds a part. It draws only the frames it saves.

## Gotchas
- (2026-12-22) A glowing `KitCreature` (Mistle, `glow` above 0) draws a black box in a see-through viewport, because the glow is additive. Leave glow at 0 there.
- (2026-12-22) With `RenderingServer.render_loop_enabled` off, a SubViewport's picture arrives a frame late: call `force_draw()` more than once before saving.
- (2026-12-23) The Windows build leaves out some models the village doesn't use (`assets/creatures/props/reed_clump.glb` was one): check a new one against `exclude_filter` in `export_presets.cfg`, or make it with `KitForms`.
- (2026-12-24) The sets bring the tilt-shift blur with them (`Quality.register` hangs it on the scene's root), and it softens everything drawn under
  its layer. Anything to be read goes in `_words`, over it. The roll stays under it on purpose: it sharpens as it rises through the middle.
