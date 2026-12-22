# Recipe: the fluid sim (smoky, swirly dye)

2026-12-16, first build, tried only in the cloud (software OpenGL, about 4 fps) and not yet on the user's PC. Needs: nothing outside the repo.

`scripts/fluid/fluid_sim.gd` (`FluidSim`) is a GPU stable-fluids sim made of SubViewports, one per stage: copy previous velocity, pressure and dye; curl; advect velocity with vorticity and splats; divergence; 12 Jacobi pressure passes; gradient subtract; advect dye. It uses no compute shaders, so it runs in the game's Compatibility renderer (HDR 2D float viewports worked there). Stages update in tree order and read the previous frame's finished fields, so there is one frame of lag.

Run `scenes/fluid_test.tscn`: bursts fire by themselves, drag with the mouse to stir, Space bursts, Tab hides the panel. The panel is the short list of settings worth tweaking: presets (Pip fart, Lowmere smoke, Bath steam), dissipation, viscosity, puff size, speed, colour rate, neon edge, bloom and its threshold, palette, sim resolution (64, 128, 256).

In code: `sim.splat(pos_uv, force, colour)` or `sim.burst(pos_uv, direction, strength, puffs)`; show `sim.get_dye_texture()` with `scripts/fluid/fl_display.gdshader` (neon edge and bloom). Not yet wired to Pip's fart, a debug-menu panel or a baked sheet.

## Pool test: the sim as water surface (2026-12-16)
`scenes/fluid_pool_test.tscn` (script `scripts/fluid/fluid_pool_test.gd`, shader `fl_pool_display.gdshader`) puts the sim under the Pond Square fountain pool: the sim runs on the ground plane (squashed by 0.74 to the painting's angle), the pool is found from the painting's blue pixels (the same mask keeps the island and bridge out of the flow), foam is spawned where the jets land, a wader circles the pool and dragging the mouse leaves a wake, and Current X/Y sliders push the water (a river current, or a sluice gate's flow). The Blender jet plays over it (`assets/screens/pond_test/`, a 48-frame sheet at 24 fps, test content). Run it and judge the foam. In the cloud it ran at about 4 fps, so only the look of the foam could be judged, not the motion.
- `FluidSim` gained `current`, an optional `water_mask` (flow and dye are zeroed outside it) and a per-splat radius.
- Foam is chunky and milky at high Landing foam; 0.22 with Dissipation 1.5 is the default after two rounds of tuning (0.15 was too sparse, 0.3 too milky).
- **Slow by default** (user: "way too fast, even at 0.2"): foam push and wader forces cut to a quarter, vorticity 12, Speed defaults to 0.2 with a slider down to 0.02, foam spawns in proportion to the speed, and the dye fades in real time (`dt_decay`) so a slow sim doesn't go milky.
- **Radiating arcs** (user request, corrected after a sketch: the strokes run *round* the centre, not at it): short curved arcs like pieces of ripple rings, in nested groups of up to four that travel outward. Done in `fl_pool_display.gdshader` in ground-plane polar coordinates, not in the sim: the circle is cut into slots, each slot has one group (an arc filling a share of the slot, tapered at its ends, with its own random position, speed and offset), and a group's arcs sit at fixed spacing behind a front that moves outward and wraps. Opacity falls with distance and the leading arc is brightest. Only drawn on the pool. Toggle S; sliders for groups, arcs per group, spacing, length, speed, width, fade, sideways drift and opacity; a colour picker.

- **Pool detail size and water opacity** (user: "feels like we're looking at something huge", and "in a real fountain you'd see the bottom"): `detail` (default 0.6, slider 0.3 to 1.5) scales the foam puffs, the wader's and the mouse's wake, and in the shader the arcs' width, spacing and repeat distance (`feat_scale`). The jets and landing ring do not scale; they sit where the Blender jet lands. `water_opacity` (default 0.75) lets the painted pool bottom through the blue base only; foam, arcs and ink lines stay solid.

## Fart cloud in the 3D districts (2026-12-22, kept: "It's definitely to be kept")
`scripts/fart/fluid_fart_cloud.gd` shows Pip's fart as a small sim (96, 8 pressure passes) on a camera-facing quad that stays where it was let go. It is the normal fart in every 3D district; the debug menu's "Fluid fart cloud" switches back to the green ball. `district_3d.gd` makes one as it loads, draws it unseen for 8 frames so its shaders are ready, and calls `let_go` for each fart. Asleep in between, it costs nothing. It steps 30 times a second at any frame rate (`FluidSim.step_rate`), the pace it was judged at. Pictures and timing: `scratch/stutter/fart_look.tscn`.

## Gotchas
- **Building a sim is a hitch; reuse one** (2026-12-22, THE-266): a new sim for each fart cost 43 to 90 ms on the user's PC. Make it while the scene loads, then `clear()`, `set_asleep(false)` to use it and `set_asleep(true)` after.
- **NaN on the first frames blanks the sim under Forward+** (2026-12-22): a viewport not yet drawn can hold garbage, and the velocity loop keeps it for ever, so all dye vanishes after a few frames. `fl_copy.gdshader` now zeroes anything that isn't a sane number.
- **Too much force also wipes the dye**: forces add up every frame, and a very fast field pulls "empty" in from far away.
- **Screenshots from a slow renderer need frames, not seconds** (2026-12-16): the sim steps once per frame, so 3 s at 4 fps is 12 steps and shows nothing. Count 120 frames between shots.
- **Fresh puffs are overbright** (2026-12-16): new dye lands as bright white blobs before it spreads. Lower the puff amount or raise the bloom threshold.
- **Set the display shader's `texel` after a resolution change**, or the neon edge samples the wrong distance.
- **Splats are capped at 8 per frame.**
