# The rain shower

One shower a game in Wickwater, by day, in the chapter `wk_festival_prep`, once Pip has been free to wander for 75 seconds. Code: `scripts/rain_shower.gd`, `rain_shower.gdshader` (the drops) and `rain_splash.gdshader` (the rings on the ground), attached in `wickwater_3d.gd`.

- **Cost:** three draw calls while it falls and none otherwise: the drops, the rings and a tint over the picture. The shader moves the drops; script only re-places the rings. None on Low, half the drops on Medium.
- **When it stops early:** murk or night light, a scene, a place game or a race. It doesn't come back after that.
- **Flags:** `rain_shower` once it has come, `raining` while it falls (for `when:` in the line files), `rain_soon` makes it come in 8 seconds (review jumps).
- **Words:** `rain_starts` and `rain_stops` in `lines/road_chat.txt`, passers-by under "While it rains" in `lines/street_talk.txt`.
- **Check it:** `tools/rain_probe/probe.tscn`; with `--out=` it takes pictures, with draw calls with and without the rain.

## Gotchas
- 2026-12-24: `_ground_y` is the land, not the top of the paving. Anything flat on a road or a square needs `RoadGround.LIFT` added, or the stones bury it.
- 2026-12-24: the tint is a multiply over the picture, so the sun's shadows stay. Changing the light itself would fight the day clock.
