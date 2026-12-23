# Village water: ponds, rings and lamp glow (THE-320)

The ponds of Wickwater wear the lake's moving water. Pip leaves rings where he wades, in the ponds and at the lake's edge; a fart
within 6 m of water sends out one big ring; after dark the nearest street lamps and the moon shine on it.

- **Code:** `scripts/village_water.gd`, attached in `wickwater_3d.gd`. The look is `lake_water.gdshader` plus
  `village_water.gdshaderinc` (rings and shine), for ponds and lake alike. Sizes and strengths are the constants at the top.
- **Cost:** no lights and no draw calls. Every pond shares one material, so a ring or a lamp is told once.
- **On Low** the ponds go back to the old flat colour, and there are no rings or shine anywhere.
- **Stone skimming** has its own rings (`skips` in the same shader). Leave those alone.
- **The lamps' colour and strength are read from the lamps**, ten times a second, so the finale's dark and the green flames
  (`lamp_flare.gd`) show in the water by themselves.
- **A new pond:** call `VillageWater.dress(disc)` on its disc of water, with its radius if it has a kerb Pip can't cross.

## Check it
`tools/village_water_probe/probe.tscn` (how to run it is at the top of `probe.gd`): a meadow pond, the lake, the Organ's pond and a
little one in Reed Row, with rings, fart, lamps and Low. With `--out=<dir>`, pictures before and after and the draw calls.
