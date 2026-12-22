# Grass jam and view options

A raised, zero-detail green layer where the grass grows, so Pip's feet (at most his knees) go behind it. The user, 21 Dec 2026: "grass jam on toast". Code: `_add_grass_jam` in `scripts/district_3d.gd`.

- One flat-shaded mesh per 48 m terrain tile (about 3k triangles, one draw call), built a few pads a frame after the tile's plants (`_jam_stream`), drawn within `JAM_RANGE` (46 m), no shadows. Pads are hexagonal, 0.2 to 0.4 m tall (Pip is 1.2 m), placed where `_grass_density` is at least 0.3 and clear of paving and ponds. It never slows Pip (the older meadow lumps do).
- It reuses `meadow_blob.gdshader` (vertex-colour dark foot to mid green).

## View options (debug menu: "Picture and frame rate", "Pip and camera", "Characters")
Kept in `user://view.cfg` by `scripts/feel/view_prefs.gd` (`ViewPrefs`): camera distance (Close 12, Normal 17, Far 23, Very far 30 m), grass jam on or off, and the house and prop outline thickness and strength. The outline sliders drive `m3d_hull.gdshader` (`width_scale`, `strength`) on every twin tagged by `Quality.tag_ink`; NPC outlines stay on the NPC graphics page. Defaults (the user's own, THE-240): outline thickness 0.3, strength 0.85, camera Close, name labels off.

## Gotchas
- 2026-12-21: a software-rendered (llvmpipe) screenshot run of Wickwater takes 15 to 25 minutes before the grass tiles exist; give a probe `--at=x,z` so it doesn't scan, and don't start it twice. Check a probe's script parses first (`Terrain` is not a global class, use `Object` and `call`).
- 2026-12-22: **building the jam was the walking stutter** (THE-227), fixed the same day (THE-266): it is sliced now, gives the same mesh (`scratch/stutter/jam_same.tscn`), and isn't built while switched off. Before, `_add_grass_jam` built a whole 48 m tile in one frame, median 139 ms, worst 235 ms on the user's PC, even with the jam off. Running his route: about 30 freezes over 50 ms per 42 s with it, 3 to 7 without. The cover job's flag is already cleared when the frame ends, so the F7 log's `loading` column doesn't name it. Probes: `scratch/groundcover/`.
