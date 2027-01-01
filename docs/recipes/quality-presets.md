# Quality presets and the spec sheet (THE-206)

Target: the main machine is a laptop with 16 GB RAM, about 1 to 2 GB of VRAM (shared, so really system RAM) and probably an integrated Radeon. The dev PC (GTX 1050, 4 GB) holds 60 fps at Max except with ambient occlusion on. Code: `scripts/feel/quality.gd` (class `Quality`). Measurements: `docs/probes/quality/`.

## Renderer
Forward+, with Compatibility as the fallback for weak cards: `renderer.md`. Ambient occlusion halved the frame rate on the PC, so only Max leaves it as the scene set it. Not yet measured on an integrated Radeon: if Low is still slow there, turn on Options > Simple graphics.

## The tiers
Max is the look the game was built with and changes nothing. Each tier below only turns things down from what the scene built. Two exceptions in Wickwater: Max uses a 2048 shadow map (`scripts/feel/quality.gd`), and shadow distance comes from the saved look (`scripts/feel/look_saved.gd`), so the tier's distance row has no effect there.

| Lever | Max | High | Medium | Low |
|---|---|---|---|---|
| Edge smoothing | FXAA | FXAA | FXAA | FXAA |
| 3D resolution (of window) | 100% | 100% | 80% | 67% |
| Sun shadow map | scene's 4096 | 4096 | 2048 | 1024 |
| Shadow distance (of scene's) | 100% | 85% | 60% | 50% |
| Glow | as scene | as scene | off | off |
| Ambient occlusion | as scene | off | off | off |
| Tilt-shift blur | on | on | on | **off** |
| Ink outlines (the second mesh) | on | on | on | **off** |
| Lit windows, lamp halos, stars and moon (`night-look.md`) | on | on | on | **off** |
| Tidesend's smallest stars, and its night sky in the water (`night-look.md`) | on | on | on, but no smallest stars in the water | **off** |
| Glow of the lake's lanterns, and the festival's own (`lake-lanterns.md`; Pip's stay) | on | on | on | **off** |
| Moving ponds, water rings, lamp shine on water (`village-water.md`) | on | on | on | **off** |
| What Tidesend's puddles reflect (`puddles.md`) | town and sky | town and sky | town and sky | sky only |
| How finely a slanted look into a footprint is followed (`tracks.md`; Low only shades it) | 16 | 12 | 8 | **0** |
| Street-lamp lights | all | within 42 m | within 28 m | within 18 m |
| Districts load out to (of 110 m) | 100% | 100% | 100% | 100% |
| Small props and villagers drawn out to | all | all | 60 m | 45 m |
| Ink outlines drawn out to (when on) | 45 m | 45 m | 45 m | none |
| Camera far plane | as scene | 100% | 75% | 55% |
| Mesh level of detail (switch-over) | 1 | 1.5 | 3 | 6 |
| Tidesend's fine models, ropes, washing and grass drawn out to (`Quality.reach`) | 2.4x | 1.7x | 1x | 1x |
| Tidesend's grass, tufts a square metre (`Quality.grass`) | 7 | 5 | 3 | 3 |
| Texture sharpness (mip bias) | 0 | 0 | +0.5 | +1 |

Texture sizes don't change with the tier: model pictures are packed for the card on every tier instead (`loading.md`, "Model pictures").

Edge smoothing is FXAA on every tier, set once at start (`ScreenChanger`), with MSAA off: 4x cost too much frame rate (31 Dec). MSAA is still on the debug menu's picture page, not saved. Compatibility (Simple graphics, web) has no FXAA, so it has no edge smoothing.

## Choosing and changing it
- First run: `Quality.auto_pick` reads the card's name. Integrated Radeon (`Radeon(TM) Graphics`, Vega, 780M) or Intel (UHD, Iris, HD) gives Low; small old discrete cards (MX, GT 7xx/10xx, GTX 950/750, RX 550/560) Medium; web and phone Medium; everything else, and an unreadable name, Max. The name check is unit-tested (`tests/test_quality.gd`); how the real laptop's driver reports its name is not known yet.
- Another computer: `quality.cfg` keeps the card's name beside the tier. When the saves folder moves to a computer with a different
  card, the tier is picked afresh there (`Quality.tier_for`). A file from before 2026-12-25 has no name: its tier stands unless this card would get a lower one.
- Players: Options > Picture > Picture quality, in every build. The gift build has no debug menu, so this is the only way there.
- Debug menu (F1, or L3 + R3 on the pad): "Quality" at the top of the "Picture and frame rate" page. Saved in `user://quality.cfg`.
- One run only: `-- --quality=low` (or medium, high, max) saves nothing.
- A scene joins by calling `Quality.register(viewport, env, sun, cam)` after building (a town of Tidesend calls `Quality.fit` instead: `tidesend-look.md`); street lamps call `Quality.tune_lamp`; ink twins `Quality.tag_ink`. New levers: add a key to every row of `Quality.TIERS` (Max is null) and apply it in `Quality.apply`.

## Measurements (19 Dec, Lantern Market, 1280x720, cloud, Mesa llvmpipe software GL)
Frame times here are a CPU rasteriser, so only the ratios mean anything; draw calls, triangles and memory are what the renderer reports. Full lines in `docs/probes/quality/measure-2026-12-19.txt`; run again with `lantern_market_3d.tscn -- --quality-probe [--shot=<dir>]`.

| Spot | Draw calls Max → Low | Triangles Max → Low | Frame time Max → Low |
|---|---|---|---|
| Market Square | 525 → 328 | 1.77 M → 0.66 M | 346 → 153 ms |
| Lantern Row | 137 → 122 | 0.47 M → 0.21 M | 231 → 84 ms |
| Dumpling Quarter | 397 → 205 | 1.54 M → 0.50 M | 410 → 127 ms |
| South gate | 292 → 153 | 1.23 M → 0.40 M | 360 → 117 ms |

Memory: renderer-reported textures 170 MB at Max, 130 MB at Low; video memory 231 → 199 MB (Square) and 237 → 180 MB (Lane); process memory about 105 MB before the districts' assets. By arithmetic, the frame's own buffers are the bigger saving: at 1080p, 4x MSAA colour+depth (Max until 31 Dec) is about 65 to 80 MB, and Low's 67% scale without MSAA about 7 to 10 MB; the 4096 sun shadow map is 32 MB (16-bit) against 2 MB at 1024.

## Spec sheet (estimates until it runs on the real laptop)
- **Minimum:** 64-bit Windows 10 or 11, OpenGL 3.3 capable graphics (integrated Radeon Vega 8 / Intel UHD 620 class), 8 GB RAM, 1 GB of video memory, a few GB free. Expect Low at 720p to 1080p, aiming for 30 fps first. Not measured on such a machine yet.
- **Recommended:** 16 GB RAM, a discrete card with 2 GB or more (GTX 1050 class) for High to Max at 60 fps. The dev PC does Max at 60 fps.
- The first real frame rates must come from `--fps` on the laptop (see the district recipe), at Low, then Medium. If Low is still under 30 fps there, the next levers are in this order: fewer villagers (each is a live 3D viewport updated every frame), then smaller districts.

## What changes the look (for the user's eye)
`docs/probes/quality/quality-tiers-sheet.jpg`: Max, Medium, Low side by side at three spots.
- Medium: nearly the same; edges slightly rougher, shadows a little softer, far buildings simpler.
- Low: no ink outlines (the biggest change: things look flatter and less drawn), softer picture from the 67% scale, far lamp pools missing, and houses switch to simpler meshes sooner (it can show as slightly blockier roofs far off). Colours match Max.
- Gotcha found: turning the sun's shadows fully off made the whole scene darker and more orange, not just shadow-free, so no tier does that; Low keeps a small, short shadow map.
- Gotcha: ambient occlusion does nothing in Compatibility (Simple graphics).
