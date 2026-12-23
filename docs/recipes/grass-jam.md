# 3D ground grass, camera distance and outlines

The "grass jam" layer is gone (THE-227, the user approved 22 Dec 2026: it caused the walking stutter). The ground grass is now two things, both in `scripts/district_3d.gd`:

- **Turf** in the ground shader (`m3d_toon.gdshader`, `turf_at`; set by `_turfed`): a parallax fake on flat ground, 12 layers (6 on Low). Cheap, about 0.5 ms on the user's PC.
- **Tufts** of nine swaying blades (`_clump_mesh`, `grass_clump.gdshader`), small flowers, clover, pebbles and mushrooms, `TUFT_PER_TILE` candidates a tile. The Low preset draws 45% of the tufts. This is the larger cost: about 2.5 to 4 ms at full.

The ground cover has its own node (`GroundCover`); switching it off leaves the terrain and turf.

## View options (debug menu: "Picture and frame rate", "Pip and camera", "Characters")
Kept in `user://view.cfg` by `scripts/feel/view_prefs.gd` (`ViewPrefs`): camera distance (Close 12, Normal 17, Far 23, Very far 30 m), and the house and prop outline thickness and strength. The outline sliders drive `m3d_hull.gdshader` (`width_scale`, `strength`) on every twin tagged by `Quality.tag_ink`; NPC outlines stay on the NPC graphics page. Defaults (the user's own, THE-240): outline thickness 0.3, strength 0.85, camera Close, name labels off.

## Gotchas
- 2026-12-21: a software-rendered (llvmpipe) screenshot run of Wickwater takes 15 to 25 minutes before the grass tiles exist; give a probe `--at=x,z` so it doesn't scan, and don't start it twice. Check a probe's script parses first (`Terrain` is not a global class, use `Object` and `call`).
- 2026-12-22: **building the jam was the walking stutter** (THE-227), fixed the same day (THE-266): it is sliced now, gives the same mesh (`scratch/stutter/jam_same.tscn`), and isn't built while switched off. Before, `_add_grass_jam` built a whole 48 m tile in one frame, median 139 ms, worst 235 ms on the user's PC, even with the jam off. Running his route: about 30 freezes over 50 ms per 42 s with it, 3 to 7 without. The cover job's flag is already cleared when the frame ends, so the F7 log's `loading` column doesn't name it. Probes: `scratch/groundcover/`. The jam has since been removed altogether.
