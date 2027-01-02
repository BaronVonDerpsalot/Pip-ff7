# Recipe: making a Meshy NPC look less CGI next to Pip (stage 1, 2026-12-15)

Test only; nothing in the game uses it yet. It renders and quits only when launched with `out=<dir>`; without that it just loads, so `tests/test_scenes.gd` can open it. `scenes/npc_look_test.tscn` renders foreman, Fitchwell and Pip on the market painting once per look variant and saves a contact sheet. Run under `xvfb-run` with `--rendering-method gl_compatibility --resolution 640x400 scenes/npc_look_test.tscn -- out=<dir> only="0 15 16" [close]` (variant numbers are in `_define()`; `close` frames foreman and Pip only). The NPCs already go through Pip's toon fill and hull lines in the game (`KitCreature`); the switches are in `scripts/npc_look.gdshader`.

## Texture pass (free, runs on the cloud CPU, no pod)
1. `godot -s tools/npc_look/uvmask.gd -- res://assets/creatures/<n>/<n>_live.glb <mask.png>` writes the exact UV island mask.
2. `tools/npc_look/upscale.py <base.png> <out_prefix> <mask.png>` bleeds island colours into the unused space, then upscales 4x with Real-ESRGAN x4plus (spandrel, CPU torch from the PyTorch CPU index, weights from the Real-ESRGAN GitHub release). 1024 px takes about 3.5 minutes on 4 cores.
3. `tools/npc_look/kuwahara_tex.py <esrgan4k.png> x <out_prefix> 4` applies a radius-4 Kuwahara plus a light sharpen and writes 2048 px.

## Clothes made by script (2026-12-27, no credits)
**For a whole outfit use the clothes kit (`clothes-kit.md`).** What is here makes one flat-coloured piece at a time: a hat, a neckerchief.
`KitOutfit.wear(body, "captain")` in `scripts/kit_outfit.gd` dresses any two-legged kit creature in the game itself: a coat lifted off its own
skin (`_shell`), a cape or coat tails that follow the body (`_wrap`), hats and collars turned like a pot and fixed to one bone (`_rigid`).
A new outfit is one function there and its name in `wear`. Hats sit just over the eyes (`_over_eyes`), or the face goes. No purple: that's the murk's.
See them all: `scratch/divide_folk/lineup.tscn`.

## Gotchas
- **Don't key the island mask from brightness** (2026-12-15): Fitchwell's real fur and vest are near black. Use the mesh's UV mask.
- **A bleed of nearest island colour** into unused space leaves streaks there; harmless, they are padding only.
- **Cloud screenshots**: set `get_window().content_scale_mode = DISABLED` or the project's 1920x1080 stretch shrinks everything in a small window.
- **`torchvision` must be installed** (CPU index) for spandrel to import, or it fails with `torchvision::nms does not exist`.

## Live levers in the game: Debug > Characters (2026-12-15)
Open the debug menu (F1, or Options > Debug), then "Characters". `scripts/debug/npc_gfx.gd` sets the levers on every NPC's toon and hull materials at once (villagers, `KitCreature`, the market crowd), once a second so NPCs on a new screen get them too. Pip's own materials are skipped. Levers: outline thickness and wobble, toon ramp edges, softness and tone, normal flattening, rim, light tint, painting light and ground bounce (market crowd only), texture softness, levels and saturation, final grade, and the crowd's screen finish (painterly, sun rim, grain). "Models" swaps general, Fitchwell and squirrel between the original and cel versions (cel outline starts at 0.3). "Reset" puts everything back; "Copy values" prints, copies and saves `user://npc_gfx.txt`, with a `*` on levers you moved. The extra levers live in `pip_toon.gdshader`, all off by default. There is no specular lever: the toon fill is unshaded, so there is none to turn down.
