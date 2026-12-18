# Probe: Wickwater Market Square fully in 3D

Run `scenes/market_square_3d.tscn` (F6). Enter: 3D / painted / split. Tab: camera. Shift+Tab: light. PgDn: paint pass. Pip walks with the move actions.
Shots: `compare.jpg` (painted, 3D, 3D + paint pass, golden hour, close, low, orbit). Flags after `--`: `--shot=<dir>`, `--cam=`, `--light=`, `--paint`, `--fps`.

## Built from
Layout from a `tools/blockout/layout.js` spec (`data/probes/`), Kenney town kit, Meshy props and creatures already in the repo, live 3D Pip, world toon shader and ink-hull lines (`scripts/m3d_*.gdshader`), one sun with shadows, optional Kuwahara + grain paint pass.

## Findings
- Better in 3D: occlusion and walkability come from geometry, any camera angle works, time of day is one setting, Pip and creatures share the same lighting. 60 fps at 1920x1080 on the user's PC with about 950 draw calls (unbatched; MultiMesh would cut this).
- Worse in 3D: stone, foliage, sky and building detail are plainer than the painting. The paint pass softens it but does not close the gap.
- The painting's real camera is wider and flatter than the blockout's 38 degree one; the 3D camera was fitted by eye.

## Cost to do all of Wickwater (rough, unmeasured)
- 10 squares. Layout comes free from the board spec. About 0.5 to 1 day each for dressing once the shared kit exists.
- One-off kit: about 2 to 3 days for ground and cobble textures, a painted skybox, 6 to 10 reusable Meshy buildings (hip roofs, stalls, bridges) and foliage, plus about 3 days for a shared scene builder that reads specs (this probe's script is the start).
- Meshy credits: about 30 credits per textured building, so a few hundred in total. Needs the user's cost sign-off before spending.
- Total: roughly 2 to 3 weeks of Code time, against ongoing diffusion and occlusion work per painted screen.
- Not decided: this is a change of direction and needs the user's yes, a DECISIONS line and a board re-plan.
