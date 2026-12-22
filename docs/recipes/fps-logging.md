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
- 2026-12-22 (THE-266): **headless can rank script costs and count what is drawn, not frame rate.** `scratch/perf/counts.tscn` counts Wickwater's meshes and distinct materials; Forward+ only merges draw calls for the same mesh *and* material, so a `ShaderMaterial.new()` per mesh costs a draw call each. `scratch/perf/share-materials.patch` fixes that for houses, props and outlines (not yet applied: `market_square_3d.gd` was held).
