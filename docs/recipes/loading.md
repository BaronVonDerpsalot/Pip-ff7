# Recipe: loading times and build size (THE-306)

## Time the waits
`godot --headless --max-fps 60 --path . res://tools/perf/load_bench.tscn` prints a `LOAD` line for the way into Wickwater, out to
two minigames and back. Run it twice: the first start on a machine also works the ground out. It times scripts, disk and texture
decoding, not the graphics card, so compare runs with each other, never with the user's PC. Close other Godot runs first.

## How Wickwater loads
- **Models** load on threads (`_preload_models`) and are then held for the whole run (`_held`), as are the ink-line twins of model
  meshes (`_model_twins`) and the grass kit (`_nature_meshes`). A return visit only builds the streets.
- **The ground** (`district_terrain.gd`, `tile_meshes`) is about 2 s of sums. It is kept in memory and in `user://ground_tiles.dat`.
  The key holds the layout and the script's own fingerprint, so a changed map or an update makes it afresh.
- **Under a cover** (`slice_ms` above `SLICE_MS`: FirstSight, the title) streets and grass get long slices a frame. FirstSight waits
  for the streets and for the grass within `GRASS_NEAR` metres.

## What the build weighs
The gift .exe went from 505 to 325 MB on 2026-12-23 (109 MB of it is the engine). A new model's or painting's texture imports as
**lossless** by default: 1.5 MB for a 1024 px picture that is 0.1 MB as lossy. Set `compress/mode=1` in its `.import`, with
`compress/lossy_quality` 0.8 for a model and 0.9 for a painting shown full screen. Never on data: masks, depth maps, palettes,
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
