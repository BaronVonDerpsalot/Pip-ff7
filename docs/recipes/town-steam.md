# Town steam and chimney smoke (THE-317)

Steam at the Steam Baths, Steamy Canal and Steam Path, and thin smoke from six chimneys in ten elsewhere. Code: `scripts/town_steam.gd` and `town_steam.gdshader`, attached in `wickwater_3d.gd` (not behind the title).

- **Cost:** one MultiMesh, so one draw call wherever you stand. The shader moves the puffs; script only adds to the list when a piece of town loads or goes, a house or two a frame (`BUDGET_MS`), and at once behind a cover. What it can cost is fill: big see-through quads near the camera, so each fades out as the camera nears. None on Low, half the puffs on Medium, works in Simple graphics.
- **Tune it:** the `KINDS` table (puffs, life, rise, drift, sizes, strength, near and far limits). `tools/steam_probe/bench.tscn` shows one of each in five seconds; `tools/steam_probe/probe.tscn` checks the town and, with `--out=`, takes each view off and on with its draw calls.
- **A new house model with a chimney:** add its top to `CHIMNEYS`, as shares of the model's width. Kit houses report their own (`KitHouse.chimney_top`).

## Gotchas
- 2026-12-23: the camera looks 18 degrees down, so from across town the top of the picture is only a few metres above the ground. A tall column over the bathhouse was out of the frame; a low bank over the whole district shows.
- 2026-12-23: plain white, unshaded, comes out grey under the town's tone curve. The steam is over 1 by day.
- 2026-12-23: a first Forward+ run in a new `XDG_DATA_HOME` spends minutes compiling shaders on the cloud's software renderer. Keep the folder between runs.
