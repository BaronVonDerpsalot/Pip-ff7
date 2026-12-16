# Recipe: the fluid sim (smoky, swirly dye)

2026-12-16, first build, tried only in the cloud (software OpenGL, about 4 fps) and not yet on the user's PC. Needs: nothing outside the repo.

`scripts/fluid/fluid_sim.gd` (`FluidSim`) is a GPU stable-fluids sim made of SubViewports, one per stage: copy previous velocity, pressure and dye; curl; advect velocity with vorticity and splats; divergence; 12 Jacobi pressure passes; gradient subtract; advect dye. It uses no compute shaders, so it runs in the game's Compatibility renderer (HDR 2D float viewports worked there). Stages update in tree order and read the previous frame's finished fields, so there is one frame of lag.

Run `scenes/fluid_test.tscn`: bursts fire by themselves, drag with the mouse to stir, Space bursts, Tab hides the panel. The panel is the short list of settings worth tweaking: presets (Pip fart, Lowmere smoke, Bath steam), dissipation, viscosity, puff size, speed, colour rate, neon edge, bloom and its threshold, palette, sim resolution (64, 128, 256).

In code: `sim.splat(pos_uv, force, colour)` or `sim.burst(pos_uv, direction, strength, puffs)`; show `sim.get_dye_texture()` with `scripts/fluid/fl_display.gdshader` (neon edge and bloom). Not yet wired to Pip's fart, a debug-menu panel or a baked sheet.

## Pool test: the sim as water surface (2026-12-16)
`scenes/fluid_pool_test.tscn` (script `scripts/fluid/fluid_pool_test.gd`, shader `fl_pool_display.gdshader`) puts the sim under the Pond Square fountain pool: the sim runs on the ground plane (squashed by 0.74 to the painting's angle), the pool is found from the painting's blue pixels (the same mask keeps the island and bridge out of the flow), foam is spawned where the jets land, a wader circles the pool and dragging the mouse leaves a wake, and Current X/Y sliders push the water (a river current, or a sluice gate's flow). The Blender jet plays over it (`assets/screens/pond_test/`, a 48-frame sheet at 24 fps, test content). Run it and judge the foam. In the cloud it ran at about 4 fps, so only the look of the foam could be judged, not the motion.
- `FluidSim` gained `current`, an optional `water_mask` (flow and dye are zeroed outside it) and a per-splat radius.
- Foam is chunky and milky at the defaults; Landing foam and Dissipation tame it.

## Gotchas
- **Screenshots from a slow renderer need frames, not seconds** (2026-12-16): the sim steps once per frame, so 3 s at 4 fps is 12 steps and shows nothing. Count 120 frames between shots.
- **Fresh puffs are overbright** (2026-12-16): new dye lands as bright white blobs before it spreads. Lower the puff amount or raise the bloom threshold.
- **Set the display shader's `texel` after a resolution change**, or the neon edge samples the wrong distance.
- **Splats are capped at 8 per frame.**
