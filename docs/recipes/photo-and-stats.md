# Photo mode, Pip's album and the stats page (THE-270)

In the pause menu: **Camera**, **Album**, **Stats**. Left out of the Christmas builds unless `release.json` has
`"christmas": {"extras": true, ...}` (`Release.extras()`).

| What | Where |
|---|---|
| Photo mode (camera, hiding words and buttons) | `scripts/photo/photo_mode.gd` |
| The album's files (`user://photos/`, shared by every save) and caption picking | `scripts/photo/photo_album.gd` |
| Album viewer | `scripts/photo/album_panel.gd` |
| Pip's captions, by place and by what he just did | `lines/photo_captions.cfg` |
| The counts (`stat_*` flags, so they are in each save) | `scripts/stats/play_stats.gd` |

Check it: `godot --headless --path . res://tests/run_tests.tscn -- only=extras`, and for pictures of the real
Wickwater, `tools/photo_probe/probe.gd` (the command is in its header).

- **The camera in 3D** has two modes, swapped with `what_now` (Y): circling Pip, and free roam (LPR-37), held within `ROAM` metres
  of him. Both keep `FLOOR` above `_ground_y`; free roam also keeps out of the district's house blockers.
- **Add a stat:** a `const` in `PlayStats`, something that calls `add()` or a watcher for it, a row in
  `GameMenu._build_stats`. The watcher reads the scene from outside (`farts_let`, `_terrain`, `_pip`, `_score`,
  `_fart_t`), so renaming one of those silently stops a count; the test and probe catch it.
- **Add a caption tag:** a section in `photo_captions.cfg` and a line in `PhotoMode._tags`.
