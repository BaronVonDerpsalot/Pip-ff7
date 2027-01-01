# What a fart does to the light and the grass

In Tidesend a fart bends the light (hot air wavers over the cloud, and a round wave rolls out; a big one sends a shockwave whose colours split)
and lays the grass flat in a ring all round Pip. The grass gets up in its own time: half way, a think, the rest, and a shake.

- **Light:** `scripts/fart/fart_ripple.gd` and its shader. `FluidFartCloud` makes one and sets it off, in the towns, the Swamp Wood and fights, so a
  new place with that cloud has it already. It works on the finished 3D picture, from a canvas layer at -2: the sea and the haze are see-through,
  and a shader on a surface in the 3D scene can't see those. So it has no depth: what stands in front of the cloud bends too, except Pip.
- **Grass:** `TownGrass.fart_felt`, and the ring in `grass_stir.gdshaderinc` (a blast with no direction). The cloud tells everyone in the group
  `FluidFartCloud.FELT`, which is how another thing can take part: join the group and have `fart_felt(at, size)`.
- **Sizes:** the shockwave starts at `FartRipple.SHOCK_FROM` (1.4 times the everyday fart). In The Divide and on the Strand a fart is always the
  everyday one. Only the Swamp Wood has the button held for bigger ones, and fights have their own sizes.
- **The old game has neither:** `district_3d.gd` sets `bends_light` to false, and Wickwater's grass keeps its fan (`grass-stir.md`).
- **On Low** there is neither. The debug menu's Camera page has a switch for the light.

## Check it
`tools/fart_effects_probe/probe.tscn`: checks with no window, pictures with `--out=<dir>` (`--size=2.2` for the biggest).
The cloud only works itself out while it is drawn, so the probe turns the 3D drawing off between pictures (`disable_3d`) and not the whole loop.
