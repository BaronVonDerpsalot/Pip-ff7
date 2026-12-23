# Recipe: lanterns on Lantern Lake (THE-319)

Pip sets a paper lantern on the water at Lantern Launch (Talk, on the bank south of the skimming jetty). It drifts out to a place of
its own and stays there for the rest of the save. From the festival chapter until `wk_road` opens the village's are out too, the last
of them still setting off when he first comes.

- Code: `scripts/lake/lake_lanterns.gd` (`LakeLanterns`), one line in `wickwater_3d.gd`; two shaders beside it, with the bobbing they
  share in `lake_lantern.gdshaderinc`. Numbers are the constants at the top. Words: `lines/lake_lanterns.txt`.
- Saved: one flag, `lake_lanterns`, how many he has launched. Where each lies comes from a fixed seed, so changing the seed, `MOST`,
  `APART` or the picking moves the lanterns in everyone's saves.
- `MOST` (40) is all the paper there is. After that Talk says so.
- Resting places keep off the line the skimmed stones take and away from any minigame staged by the lake (`clear_of_games`, which
  reads `data/minigames/spots.json`, so a game moved there is kept clear by itself).
- Cost: two draw calls however many there are, none away from the lake, no lights and no shadows. Each lantern is 1,240 triangles, so
  at most about 97,000 on festival night. Low keeps his own lanterns and drops the glow and the village's.
- His are gold, the village's run from cream to rose (`paper` in the include).

## Checking a change
`tools/lake_lantern_probe/probe.tscn` (how to run it is at the top of `probe.gd`): launch, drift, save and load, festival, Low and
cost, with `--out=<dir>` for pictures. `stage.tscn` beside it shows the shaders in Forward+ on a bare lake in seconds.

## Gotchas
- 2026-12-23: a camera-facing glow over water is cut off in a straight line where the card dips under it. Fade the card's foot out.
- 2026-12-23: Compatibility counts a MultiMesh's triangles once, not once an instance, so its triangle numbers hide the real cost.
