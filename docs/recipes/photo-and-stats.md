# Photo mode, Pip's album and the stats page (THE-270)

In the pause menu: **Camera**, **Album**, **Stats**. In the Christmas builds too since 24 Dec
(`release.json`, `"christmas": {"extras": true, ...}`, read by `Release.extras()`).

| What | Where |
|---|---|
| Photo mode (camera, hiding words and buttons) | `scripts/photo/photo_mode.gd` |
| Pip turning to the camera and his poses | `scripts/photo/photo_pose.gd` |
| The album's files (`user://photos/`, small copies in `thumbs/`, shared by every save) and caption picking | `scripts/photo/photo_album.gd` |
| Album viewer: pages of 12 small prints, one big, throw away | `scripts/photo/album_panel.gd` |
| Pip's captions, by place and by what he just did | `lines/photo_captions.cfg` |
| The counts (`stat_*` flags, so they are in each save) | `scripts/stats/play_stats.gd` |

Check it: `godot --headless --path . res://tests/run_tests.tscn -- only=extras`, and for pictures of the real
Wickwater, `tools/photo_probe/probe.gd` (the command is in its header).

- **The camera in 3D** has two modes, swapped with `what_now` (Y): circling Pip, and free roam (LPR-37), held within `ROAM` metres
  of him. Both keep `FLOOR` above `_ground_y`; free roam also keeps out of the district's house blockers.
- **Add a pose:** a row in `PhotoPose.POSES` (bones, a `PipFace` mood) and a `[pose.<name>]` section of captions. He faces
  the camera wherever it goes; "as he was" is the last stop on the way round, and leaving always puts him back.
- **Where Pip is:** `PhotoMode._find_pip`. The 3D marsh's scene is still the painted screen, so its Pip and land come from
  `MarshView3D`. On a screen that is only a painting the camera pans and he doesn't pose.
- **Add a stat:** a `const` in `PlayStats`, something that calls `add()` or a watcher for it, a row in
  `GameMenu._build_stats`. The watcher reads the scene from outside (`farts_let`, `_terrain`, `_pip`, `_score`,
  `_fart_t`), so renaming one of those silently stops a count; the test and probe catch it.
- **Add a caption tag:** a section in `photo_captions.cfg` and a line in `PhotoMode._tags`.
  A new district needs `[district.<short>]`; the test says so.
- 2026-12-23: a node frozen by the pause keeps its last screen effect, so the tilt-shift's sharp band stayed where Pip had
  been. Photo mode moves it itself (`TiltShift3D.focus_on`).
