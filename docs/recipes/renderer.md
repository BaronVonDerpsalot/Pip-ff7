# Renderer and the default look (THE-240)

Every copy runs **Forward+** (on Windows through Vulkan, since 24 Dec 2026) and starts with the look the user saved on his own PC on 21 Dec 2026. Phone and web builds can only run Compatibility.

## Where it is set
- Renderer: `project.godot`, `rendering/renderer/rendering_method` (default, so no line). Change it in the editor, not by hand.
- Default look: `DEFAULT` in `scripts/feel/look_saved.gd` (sky, water, haze, paper, light) and the `DEFAULT_…` values in `scripts/feel/view_prefs.gd` (camera, outline, names). A machine with its own `user://look3d.cfg` or `user://view.cfg` keeps those. To make a new saved look everyone's, copy its values into `DEFAULT`.
- **Weak graphics card:** one that can't start Forward+ falls back to Compatibility by itself (Godot's `rendering_device/fallback_to_opengl3`). One that starts it but runs badly: Options > Simple graphics, kept in `user://renderer.cfg` and applied by one restart at each start (`scripts/renderer_relaunch.gd`).

- **Driver on Windows:** Vulkan, Godot's own default for `rendering/rendering_device/driver.windows`, so `project.godot` has no line for it. If Vulkan can't start, Godot uses Direct3D 12 by itself.
- **Try either one:** double-click **Play on Vulkan** or **Play on Direct3D 12** in the Pip FF7 folder (they call `tools/play/play.bat`, which updates like Review does). For a packaged copy: `"Pip FF7.exe" --rendering-driver d3d12`.
- **A card that loses the picture:** an exported game asks the card for a few bytes every 4 seconds. If it is gone, the game remembers which driver lost it (`user://renderer.cfg`, `lost`) and starts again on the other one, then on Compatibility. Intel cards are never put on Direct3D 12 (`driver_for` in the same script).

## Compare the two
`tools/look_probe/probe.tscn` takes the same views in whichever renderer it is started with (flags in the script). In the cloud add `--no-msaa`.

## Gotchas
- **See-through things vanished behind the haze** (2026-12-21): the haze quad redraws the picture from the screen texture, which Godot copies before it draws anything transparent. Drawn last, it wiped out Lantern Lake, lamp halos, light pools and glows, in both renderers, with no error. It now draws first (`FOG_PRIORITY` -100). Any full-screen quad that reads the screen texture has this problem: put it first, and make big water opaque so it still gets hazed.
- **Mixing colours looks paler in Forward+** (2026-12-21): it works in linear light and Compatibility in display colours, so the same `mix()` differs. For a match, convert to sRGB, mix, convert back (`look3d_fog_gradient.gdshader`).
- **Sunlit things are brighter in Compatibility** (2026-12-21): it adds lights in display colours, so pale paving goes near white. Forward+ stays closer to the painted colour. Judge colour in Forward+ only.
- **Cloud only: the whole Forward+ picture is hazed over** (2026-12-21): lavapipe reads an empty depth texture when MSAA is on. Real cards read it right (checked on the user's PC with `tools/depth_msaa_check/`). Turn MSAA off for cloud pictures.
- **A flat water plane shows a low sun as one white flame** (2026-12-21): ripple its `NORMAL` so the reflection breaks into a path (`lake_water.gdshader`).
- **Two screen-reading 2D layers need a copy between them** (2026-12-22, THE-267): Godot copies the screen once, so a later overlay (the paper grain) repaints the picture from before the first effect. Put a `BackBufferCopy` after the first (`tilt_shift_3d.gd`).
- **Words are never blurred** (2026-12-29, THE-267): tilt-shift sits at layer -1, under every 2D thing, and its shader leaves a sharp rectangle round each visible `Label3D` (`TiltShift3D.keep_rects`, 32 at most, nearest first). Writing painted into a texture or built as a mesh isn't found: make it a `Label3D`. To check, set the shader's `max_blur` high in a probe (`scratch/review_29dec/blur.tscn`).
- **On Intel UHD 630, Direct3D 12 died while the title loaded, 5 starts out of 5** (2026-12-24): `0x887a0005` (device removed), then a crash or a frozen title with nothing in the log. Vulkan on the same chip works. To try the game on a PC's built-in graphics: `"Pip FF7.exe" --gpu-index 1 --rendering-driver vulkan`; Godot drops `--gpu-index` when the game restarts itself.
- **Vulkan was faster than Direct3D 12 on the user's PC** (2026-12-24, GTX 1050 Ti Max-Q, 2560x1440, Max, back to back): band fight 45 against 28 fps, Lantern Market 39 against 29, Stair Alley 35 against 29. The pictures matched. Not tried on AMD.
