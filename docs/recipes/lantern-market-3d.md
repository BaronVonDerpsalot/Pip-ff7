# Lantern Market 3D district (THE-196)

How the district test is built and run. Result figures are on the Linear issue, not here.

## Run it
- Scene `scenes/lantern_market_3d.tscn`, script `scripts/lantern_market_3d.gd` (extends the Market Square probe script, so it reuses its toon shader, ink lines and helpers).
- Flags after `--`: `--probe` (headless walk with pass/fail), `--build-only` (builds every chunk, prints slow steps), `--fps` (flythrough on the PC, prints average, 1% low, hitches), `--shot=<dir>` (needs a display), `--start=x,z`, `--light=day|golden|dusk`, `--run`.
- Controls: move actions, right stick for the camera (`camera_left/right/up/down`; Q/E and keypad 4/6 turn, keypad 8/2 tilt), run_toggle, Shift+Tab for light.

## Layout and sizes
- Squares A to E and eight streets are constants at the top of the script (metres, x east, z south). Gates: south (Organ Courtyard), north (Committee Hall), east (Bandstand Green).
- Speed is the game's 1.5 Pip-heights a second times Pip's 1.15 m in this scene, 1.73 m/s walking (3.45 running). The probe scene's own 2.9 m/s is a shortcut: don't size from it.

## Gotchas
- Market Square's real dressed area is about 30 to 48 m, though its walk limit is a 34 m radius: measure the placed boxes, not the clamp.
- The ink-line twin of each mesh is built on first use and costs 25 to 100 ms. Pre-dress every model once at boot (the warm-up in `_build_next`) so no seam pays for it.
- A headless autopilot needs to steer round villagers and may start inside one: `_free` lets a body move out of a blocker it is already in.
- Chunks are built in 3.5 ms slices, but one step (a house or a creature) can run 25 ms even warmed.
- Probe, headless: about 15 minutes of wall time for all three routes. Use `--build-only` for a quick check.
- Chunk children are collected by child-count before and after each step, because the base helpers all `add_child` onto the root.
- Three or four single steps (the first stalls with a frog) take about 25 ms in the headless container whatever is warmed, and idle they take 1 ms. Cause not found. Judge hitches from `--fps` on the PC.
- The Meshy houses are 30 to 60 thousand triangles each, and each has an ink-line twin, so a square's ring of houses is the likely cost on a GPU: check draw calls and triangles in the PC run first.
