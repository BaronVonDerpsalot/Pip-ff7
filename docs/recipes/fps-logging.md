# Recipe: FPS logging (catching stutters)

A once-a-second fps counter misses stutters: one 80 ms frame vanishes inside a "60 fps" average. The FPS logger
records **every frame's time**, so hitches show up with when and where they happened. Code:
`scripts/debug/fps_logger.gd` (`FpsLogger`). Summary: `tools/perf/fps_summary.py`. MVP of THE-fps-log.

## Recording (the user)
1. Play. Press **F7** (or F1 > **Record FPS log**) to start. A red `● REC fps log` line shows bottom left.
2. Play the stretch that stutters. Press **F7** again to stop.
3. The file's path shows on screen for 12 s and is **copied to the clipboard**. Files: `user://perf/fps_<time>.csv`
   (on Windows `%APPDATA%\Godot\app_userdata\Pip FF7\perf\`) and a copy in `Documents\PipPerf\`.

## Handing it over
- Easiest: drag the CSV into the chat (it is a few MB for half an hour of play).
- Or commit it to the `perf-logs` branch (never main): `git checkout -b perf-logs` (or `git checkout perf-logs`),
  `git add Documents/PipPerf/<file>` copied into `perf-logs/`, commit, `git push origin perf-logs`.
  Logs are small text; one file per session, named by its start time.
- Say what you were doing ("walking from the meadow to Market Square") as the files carry no notes.

## What is in the CSV
`kind` is **F** (every ordinary frame: time, frame ms, process ms, physics ms, draw calls, primitives, objects),
**S** (every 0.5 s: also fps, video memory, scene, Pip's x/z, camera, ground-cover tiles built/pending, what is
loading) or **H** (a hitch, a frame over 33.4 ms, or 1.35 times a capped frame's length: the S detail on that frame). `loading` can say `cover_build`
(ground cover being built), `chunk_<id>_building|queued`, `scene_change`, `scene_new`. Rows are held in memory and
appended every 4 s, so the file is not touched per frame; the logger's cost is a few string formats per frame.

## Reading it (Claude or the user)
`python tools/perf/fps_summary.py <file.csv>` prints average fps, frame-time percentiles, the **1% and 0.1% lows**,
hitches per minute, what was loading during hitches, the worst spots (scene plus 20 m grid square), the slowest
stretches and a plain-language verdict.

## Gotchas
- 2026-12-22: **at a 30 fps cap every frame is about 33.3 ms**, so logs made before this date call half of all frames hitches (641 in 46 s, of which 11 were real). The first line now gives the cap, and `fps_summary.py` allows for it.
- 2026-12-22: `Documents` on the user's PC is under OneDrive: ask for `OneDrive\Documents\PipPerf`.
- 2026-12-22: `scratch/stutter/walk_cost.tscn` runs Pip across Wickwater headless and lists every frame whose scripts ran long: script stalls show in the cloud, though frame rate doesn't.
- Headless Godot gives zero draw calls and no GPU name, so the probe only proves the file format
  (`godot --headless --path . res://scratch/fps/fps_log_probe.tscn`); real numbers need the user's PC.
- `-s` SceneTree scripts compile before autoloads exist and fail on `ScreenChanger`; run probes as a scene.
- The key action is added at run time (`LookTrial.add_key`), not in `project.godot`.
- `loading` reflects the state at the end of the hitching frame, so it names what was in progress, not proof of cause.
- 2026-12-22 (THE-266): **headless can rank script costs and count what is drawn, not frame rate.** `scratch/perf/counts.tscn` counts Wickwater's meshes and distinct materials; Forward+ only merges draw calls for the same mesh *and* material, so a `ShaderMaterial.new()` per mesh costs a draw call each. Houses, props, outlines and the box and post meshes share theirs since THE-314 (`_dress_mat`, `_hull_mats`, `_box_meshes` in `market_square_3d.gd`), so **never change a dressed prop's material or a box's mesh in place: duplicate it first**, or every prop like it changes.
- 2026-12-23 (THE-314): **the cloud can count real draw calls.** `scratch/perf/draws.tscn` under `xvfb-run` in Forward+ prints calls and triangles per square and saves pictures for a before and after. Two squares at 480x270 take 8 minutes, so give one square a run. `split.tscn` (with `split.py on`, then `off`) and `who_costs.tscn` rank the scripts; `walk_steps.sh` lists slow build steps on a walk.
- 2026-12-23 (THE-314): a headless run sleeps each frame out to 6.9 ms, so frame time hides savings: read the main thread's own CPU time (`/proc/self/task/<pid>/schedstat`), averaged over hundreds of frames.
- 2026-12-23 (THE-314): anything drawn with `_draw` that follows Pip redraws in full every frame. Draw it once with room to spare and slide it, as the minimap's ink does (`world_map_view.gd`, `_draw_ink`).
- 2026-12-23 (THE-314): a time budget only holds if the smallest piece of work fits inside it. The ground cover's 1.5 ms ran to 9 because one plant's whole tile was one piece.
- 2026-12-23 (THE-314): the walk test's count of long frames swings with the machine's load, so run before and after side by side, three times each (`walk_steps.sh` from two copies of the repo). `git checkout` on a stale `.ogg.import` breaks that sound until the next `--import`: restore those files last.
- 2026-12-23 (THE-314): three more probes in `scratch/perf`: `additions.tscn` (what each node's `_process` costs on a walk, `--light=night`), `tour.tscn` (every square built once, slow steps printed, 40 s) and `fill.tscn` (what see-through things cost to draw). Run `fill.tscn` with nothing else going: a test beside it moved the readings by 10%.
- 2026-12-23 (THE-314): with the render loop off, waits for the graphics card pile up and read as seconds. They show who waits, not for how long.
- 2026-12-23 (THE-314): "is there room here?" asked every blocker in the chunk. `BlockerGrid` asks only those near, and gave the same answer 23,888 times out of 23,888 (`free_cost.tscn`). A blocker that moves needs `"mover": true`; one that moves without it is noticed a little later.
