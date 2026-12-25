# Recipe: loading times and build size (THE-306)

## Time the waits
`godot --headless --max-fps 60 --path . res://tools/perf/load_bench.tscn` prints a `LOAD` line for the way into Wickwater, out to
two minigames and back. Run it twice: the first start on a machine also works the ground out. It times scripts, disk and texture
decoding, not the graphics card, so compare runs with each other, never with the user's PC. Close other Godot runs first.

## How Wickwater loads
- **Models** load on threads (`_preload_models`) and are then held for the whole run (`_held`), as are the ink-line twins of model
  meshes (`_model_twins`), the grass kit (`_nature_meshes`) and the grass nearest where Pip last stood (`_tuft_kept`, 16 tiles). A
  return visit only builds the streets. Models already held take no turn in `_feed_preload`.
- **The ground** (`district_terrain.gd`, `tile_meshes`) is about 2 s of sums. It is kept in memory and in `user://ground_tiles.dat`.
  The key holds the layout and the script's own fingerprint, so a changed map or an update makes it afresh.
- **Under a cover** (`slice_ms` above `SLICE_MS`: FirstSight, the title) streets and grass get long slices a frame. FirstSight waits
  for the streets and for the grass within `GRASS_NEAR` metres.

## Model pictures: packed for the graphics card
A picture that wraps a 3D model is imported as **Basis Universal** (`compress/mode=4`, UASTC level 0, no RDO), with mipmaps.
`python3 tools/art/model_textures.py` sets it on every one that isn't; run it after adding a model, then `--import`. `--check` only lists.
Lossless and lossy pictures are both unpacked to 5.3 MB per 1024 px in video memory; this kind stays at 1.3 MB. In Wickwater that
is about 225 MB of textures, from about 500 (2026-12-25, `scratch/perf/tex_mem.tscn`), which matters most on a laptop whose graphics
chip shares the main memory. The price is disk: the gift pack went from 311 to 425 MB.

| Ten 1024 px model pictures, each | Load | Disk | Video memory | Likeness (PSNR) |
|---|---|---|---|---|
| Lossless | 51 ms | 1.2 MB | 4.0 MB | same |
| Lossy 0.8 | 31 ms | 0.15 MB | 4.0 MB | 38 to 42 |
| VRAM compressed, BC1 | 1 ms | 0.7 MB | 0.7 MB | 32 to 37, dots show close up |
| VRAM compressed, high quality (BC7) | 2 ms | 1.3 MB | 1.3 MB | 42 to 50, but 1.6 s and more each to import |
| **Basis UASTC** | 26 ms | 1.0 MB | 1.3 MB | 40 to 49 |
| Basis UASTC, RDO 2 | 27 ms | 0.7 MB | 1.3 MB | 37 to 44 |

(Sizes in the table leave out mipmaps.) If the build must shrink, `rdo_quality_loss=2` brings the pack to 362 MB, for a much
longer import on every fresh checkout. The 224 pictures take about a minute to import as they are.

## What the build weighs
The gift .exe went from 505 to 325 MB on 2026-12-23 (109 MB of it is the engine). A new model's or painting's texture imports as
**lossless** by default: 1.5 MB for a 1024 px picture that is 0.1 MB as lossy. For a painting shown full screen set `compress/mode=1`
in its `.import`, with `compress/lossy_quality` 0.9; for a model, see above. Never on data: masks, depth maps, palettes,
`frog_areas.png`, the world map's `height` and `biome`. What no scene opens is named in the DROP lists of `tools/build/set_regions.py`;
`check_build.py --list` says if one is needed after all.

## Gotchas
- **A folder no path names may still be used** (2026-12-23): the platformer's backdrops name houses as `"garden_village/inn"`, so a
  search for `assets/houses/garden_village` finds nothing. The build check's run of mushroom stacking caught it, and `--list` now does.
- **A frame a model is a wait** (2026-12-23): warming 130 models with an `await process_frame` each cost over 2 s at 60 fps however
  fast the PC. Await only when the slice is spent.
- **`surface_get_arrays` fetches the mesh back from the graphics card and stalls it** (2026-12-23): counting triangles did it 480
  times at every arrival. Use `surface_get_array_index_len`. `get_mesh_arrays()` on a box, ball or cylinder is the same call
  underneath (`primitive_meshes.cpp`), so it is no way round it. Headless hides the cost.
- **Every shape of a new size costs one of those, for its ink line** (2026-12-23, THE-314): 435 meadow rocks each had a radius of
  their own. Keep to a few sizes and keep the mesh (`_rock`, `_box`, `_cyl`); a plain box's twin is made from its size alone.
- **A model shown only in one place still needs loading behind the cover** (2026-12-23, THE-314): add it to `_preload_models`,
  or its first showing is a hitch. `scratch/perf/tour.tscn` visits every square and prints the slow steps.
- **`Shader.new()` in a function that runs per creature compiles a shader per creature** (2026-12-23): the shade under villagers did.
  Keep one material in a static var.
- **Threads didn't help the ground** (2026-12-23): a `WorkerThreadPool` group over the tiles took as long as one thread, since they
  all read the same dictionaries. Keeping the result did.
- **A speed worked out from the first position is nonsense** (2026-12-25): the grass took Pip's speed from the middle of the map on its
  first look, so it grew tiles 70 m away before the ones the cover waits for. Start such a value at `Vector2.INF` and reset it on a jump.
- **The shader baker works but isn't used** (2026-12-25): `shader_baker/enabled=true` on a Windows preset bakes 612 shaders in under a
  minute and adds 8 MB. It can't run `--headless` (under `xvfb-run` it can). First starts with and without it took the same time
  within noise on a cloud machine with no graphics card, and it only ever helps a first start. Worth one try on a real
  laptop if its first start is slow; it doesn't cure stutter while playing.
- **Simpler ink outlines at a distance saved about 3%** (2026-12-25): giving each ink twin its model's LODs drew 784 thousand
  triangles at the market on Medium, from 808, and none fewer on Max. Left out. Fewer triangles in the house models is the real lever.
