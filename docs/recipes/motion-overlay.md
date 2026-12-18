# Recipe: a moving overlay on a still screen (Flow clip, or no Flow)

For the part of a painting that should move while everything else stays at the ComfyUI painting's own sharpness: a fountain's water, a flag. Prototype, 2026-12-16, tested on a made-up clip (no real Flow clip has gone through it yet). Not a recipe for whole-screen motion: that is `screens-shader-motion.md` (shaders) or `screens-flow.md` (a masked Flow loop).

Two routes put water on the Pond Square fountain. Pictures: project files `motion-overlay/compare.png`.

## Route A: the Flow clip, cut down to what moves
Flow redraws the whole picture, which softens it. So the game never shows the clip itself: `tools/flow/motion_overlay.py` finds the pixels that really move, makes everything else transparent, and `scripts/motion_overlay.gd` plays what is left over the sharp painting.

### What the user exports from Flow
1. **Still:** the exact painting the game uses, at 16:9 (1920x1080). A still that isn't 16:9 gets cropped or padded by Flow, and the script can only fix about 1 to 2% of framing error, not a crop.
2. **Flow, Video, "Frames" mode** as in `screens-flow.md` ("An animated screen"): that still as Start and End frame, 16:9, 720p, 8 s if the model allows (3 to 4 s is the minimum worth having), **one clip** (x1 is enough). The prompt should name only the part that moves:
   > Locked-off, perfectly still shot of this painting. Only the fountain moves: water jets up out of the stone well's mouth, arcs and falls back in, and gentle rings spread over the pond round its base. Everything else stays exactly where it is: no camera movement, no zoom, no moving trees, grass, clouds or people. Seamless loop.
3. **Download:** MP4 at 720p (original size), no audio. Also say which clip is the pick. A fixed camera is what matters most; Flow ignores "locked-off" sometimes, so look at the clip for drift before downloading more.
4. Put the MP4 and the still in `preprocessing/<screen>/` (outside git), tell Code.

### Making the overlay
```
python3 tools/flow/motion_overlay.py --still <still> --clip <clip.mp4> \
  --out-dir assets/screens/<screen>/overlay --name fountain --box x0,y0,x1,y1 --debug-dir ../kept-assets/motion-overlay/<screen>
```
`pip install numpy pillow opencv-python-headless` (PyAV if there is no ffmpeg). Look at `<name>_strip.png` and `<name>_preview.webp` in the debug dir first; `<name>_motion.png` is the motion heat map. The script prints what it found.
- **Box.** If Flow also moved something else (leaves, a cloud), draw a `--box` round the fountain, or give a white-on-black `--region-mask`. `--keep N` keeps only the N biggest moving blobs.
- **Threshold.** `--threshold auto` (noise floor plus 8 MADs, at least 1.5 grey levels of fine detail). Lower it if water is missing, raise it if the mask spreads.
- **Soft edge and size.** `--feather 5`, `--grow 5` (px). `--fps 12` (8 is fine for slow water), `--scale 0.6` shrinks the sheet; the sheet has to stay under 8192 px each way (the script says so).
- **Loop.** The last `--loop-fade` seconds (1.0) are cross-faded into the start. `--pingpong` plays forward then back instead (twice the frames).
- **Static stone inside the mask.** `--fade-static 20`: inside the mask, a pixel that differs from the still by under 20 grey levels goes transparent in that frame, so the well stays the painting's own sharp stone and only the water, drops and rings show. Lower it if water edges get cut; raise it if the stone looks hazy.
- The overlay's alpha is per frame, so the sheet is RGBA with a different alpha in each cell.

### In the game
Add a `Sprite2D` named `Fountain` (script `motion_overlay.gd`) right after `Background`, before `World`, and set `meta_path` to the json. It sizes itself from `Background`. Tuning on the node: `speed`, `strength`, `phase`, `blend_between_frames`. `scenes/motion_overlay_test.tscn` is the working example (Space toggles it, P the procedural water, B frame blending): `godot --path . res://scenes/motion_overlay_test.tscn`.
Hide-Pip shapes (`Occ_`) draw the painting, not the overlay, so water behind a shape that is hiding Pip shows only where no shape covers him. Fine for a fountain in the middle of a pond.

### How it was tested
`tools/flow/synth_water_clip.py` makes a fake Flow clip from the Pond Square still: jets, splash and rings, then Flow's habits: whole-picture softening, colour drift, 1% zoom and a few pixels of shift in a 1280x720 frame, a clip that doesn't loop. The overlay's mask caught 99% of the water pixels (IoU 0.80, the rest is the grown and feathered edge); alignment recovered the shift and zoom; comparing each frame with the still, the obvious method, would have flagged 85% of the picture as moving because of the softening, which is why the mask comes from how pixels change over time and the still is only used to make unchanged pixels clear. Godot played it in place with the painting sharp when it was off.

## Route B: no Flow (procedural water)
`scripts/fountain_water.gd` (`FountainWater`): drops thrown out of the well's mouth with gravity (CPUParticles2D, streak texture, a faint mist) and rings spreading over the pond round its base (`fountain_ripples.gdshader`, which only draws where the painting is blue, so the stone ring, the awning and the lily pads are left alone). Positions are in the painting's pixels: `mouth`, `ripple_center`, `ripple_size`, `ripple_inner`; for another fountain, set those four. Needs no clip, no credits, nothing in the build but the scripts.
Against the painting it stays crisp and fits the ink-and-flat-colour look better than the made-up clip did, but the jets read as light confetti rather than a poured column and the rings are subtle. A hand-drawn or CC0 splash sprite sheet could replace the particles (not tried: the cloud can't reach kenney.nl).

## Gotchas
- **A helper function can't see `TEXTURE`** (2026-12-16): in a canvas_item shader pass the sampler in (`cell(TEXTURE, UV, i)`), or it fails with "Unknown identifier".
- **A `source_color` uniform wants a Color** (2026-12-16): passing a `Vector3` left the rings invisible; pass the `Color`.
- **The overlay's json wasn't exported** (2026-12-16, fixed 2026-12-17): `export_presets.cfg` only included `assets/voice/*.json`, so a built game couldn't read `fountain.json`. Both presets' `include_filter` now also has `assets/screens/*/overlay/*.json`. Checked with `--export-pack` on both presets: a dummy `probe.json` in a throwaway screen's `overlay/` folder was inside each pck. The test scene's json (not under a screen's `overlay/`) is still left out of a build.
- **A first import of a repo copy takes about 2 minutes** (2026-12-16): run it in the background, it isn't hung.
