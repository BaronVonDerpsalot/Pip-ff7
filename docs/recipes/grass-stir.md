# The grass moves for Pip (THE-323)

The grass parts round Pip, closes about a second after he has gone, and a fart lays it flat in a fan behind him before it
springs up again. In Wickwater that is the tufts, flowers and clover, and the turf under them goes darker where it is pressed:
without that you could hardly see the grass move from the game's camera. In the Prologue's 3D marsh it is the reeds and tufts.

- **Code:** `scripts/grass_stir.gd`, attached in `wickwater_3d.gd` and `marsh_view_3d.gd`. The leaning is
  `grass_stir.gdshaderinc`, used by `grass_clump`, `ground_cover`,
  `prologue_card` and, for the turf, `ground_common`. Sizes and times are the constants at the top.
- **Cost:** no meshes and no draw calls. A plant outside the ring round Pip costs one comparison.
- **On Low** nothing moves for him.
- **A new plant that should bend:** include the file in its shader, add `stir_move(stir_lean(root), rise)` to the vertex in world
  metres, set `bends` to 1 on its material, and hand the material to `GrassStir` (its `_find`).
- **Not done:** the short grass right beside the Prologue's paths uses the kit's plain material, so it stays put, as do the
  meadow lumps.

- **Tidesend's** grass (`TownGrass`) does its own telling, and a fart there lays down a ring, not a fan: `fart-effects.md`.

## Check it
- `tools/grass_probe/bench.tscn`: the grass alone (`--reeds` for the reeds), twelve pictures on one sheet in seconds. For tuning.
- `tools/grass_probe/marsh.tscn`: the marsh's reeds before, during and after a fart.
- `tools/grass_probe/probe.tscn`: Wickwater's meadow, with Low and, with `--out=<dir>`, pictures and draw calls.
