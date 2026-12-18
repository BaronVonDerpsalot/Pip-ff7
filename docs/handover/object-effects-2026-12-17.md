# Handover: per-object motion effects (2026-12-17)

## Merged to main
- PR 204: `scripts/object_fx.gdshader` (effects 0 water, 1 foliage, 2 lantern, 3 cloth, 4 grass), test scene `scenes/object_fx_test.tscn` on the Pond Square painting, stand-in masks in `assets/tests/object_fx/`, `tools/object_fx/make_masks.py`, plan and survey `docs/plans/object-effects.md`.
- PR 205: effect 5, canopy wind ripples through the inner leaves (the user loved it). `T` in the test scene swaps trees between 1 and 5.
- PR 206: `scripts/object_fx_layer.gd` (`ObjectFxLayer`, one node per kind, copies the painting from `Background`) and recipe `docs/recipes/object-effects.md`.
Pictures and clips: project files `object-fx/` (`object_fx_demo.mp4`, `tree_ripple_zoom.mp4`, `stand_in_masks.jpg`).

## To judge in Godot (the user, on the PC)
Run `godot --path . res://scenes/object_fx_test.tscn`; keys 1 to 5 toggle layers, 0 all, T trees, Space pause, `[` `]` speed. Cloud checks only showed: no errors, zero amplitude reproduces the painting exactly, nothing changes outside masks. Amplitudes, speeds, glint and gust size are first guesses; nobody has judged how it feels except the tree ripples (liked from the clip). The open decision card on which effects to keep was answered "Look on the PC first".

## Next
1. The user's verdict on feel, then tune `ObjectFxLayer` presets (`PRESETS` in `object_fx_layer.gd`).
2. Real masks: SAM 3 per-object masks packed as R mask, G 0 at the top to 1 at the bottom of each object, B random per object. The test masks are colour rules. SAM filter: PR 200, `tools/segment/bench/filter_masks.py`. Needs a RunPod pod (about $0.10 to 0.30, watchdog rules in `recipes/runpod-killswitch.md`).
3. Wire into a real screen: there is no playable Pond Square screen yet, only the test painting; follow `docs/recipes/object-effects.md`.
4. Not built: steam (11 scenes), lantern pulse tied to the Organ's snore clock (`pulse` input exists).
5. No Linear issue was filed for this work; file one if it should be tracked.

## Gotchas
- A fresh repo copy needs `--import` before running, or autoload scripts fail to parse and the scene is blank.
- The test scene disables content scaling, otherwise the 1344x768 painting shrinks.
- Cloud Godot: GitHub 4.7.2 zip, `apt install xvfb libgl1-mesa-dri`, `--rendering-driver opengl3`, `--write-movie` for a clip.
- Effects can't move a silhouette past its own mask edge; big swings need a repainted background. Hide-Pip shapes draw the painting, not these layers.
