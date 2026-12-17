# Motion tests: fountain, steam, smoke (2026-12-16)

Throwaway tests from the motion survey (`motion-survey.md`), all made in the cloud with no paid service. Pictures and clips: project files `motion-tests/` (`motion_tests_sheet.jpg`, `fountain_test.mp4`, `steam_test.mp4`, `smoke_noise_test.mp4`). Scripts: `tools/motion_tests/`. None is in the game yet and none has been judged by the user.

## Fountain: Blender jet, rendered as a loop (worked)
- `pip install bpy` (PyPI wheel, Blender 5.3 as a module) runs in the cloud with no Blender install and no GPU. `fountain_jet_bpy.py` builds the water as tubes (a central column plus 14 falling arcs, travelling lumps and drops), a Cycles CPU Toon BSDF with Freestyle outline, transparent film. 16 poses in about 18 s. Poses are held ("on 3s" at 8 fps) and loop by construction.
- `fountain_composite.py` places it over the Pond Square painting at the well's mouth (1 world unit = 73 px across, 57 px up at render scale; used at 0.55).
- Looks like a fountain on the painting and sits right. Weaknesses: arcs land on the stone ring not the pond, no splash or rings at the foot yet (reuse `fountain_ripples.gdshader`), paler and thinner than the painting's saturated style.
- Gotcha: Cycles has no Shader-to-RGB, so the toon look is the Toon BSDF plus a faint emission, not an EEVEE ramp. Freestyle prints "strokes set empty" on empty views; harmless.

### Fountain v2 (same day)
`fountain_jet_bpy.py` now jitters each held pose (arc speed, angle and column lean re-rolled per pose), adds white wisps that travel down each arc and up the column, and lets the arcs fall to pool level (the pool is lower than the well's mouth). `fountain_pool_layer.py` builds an animated pool that covers the painted one: a mask from the painting's blue pixels (so the island and bridge stay the painting's), flat teal with banked edges, rotating swirl bands, rings out from and in towards the landing circle, churning foam and sparkles; 16 frames that loop. Clip `fountain_v2.mp4`, sheet `fountain_v2_sheet.jpg`. Rings read a little like a target; wisps are bulbous. Not in Godot yet.

### Fountain v3: 24 fps
The user found 8 fps with held, randomly re-rolled poses too stop-motion. `fountain_jet_bpy.py` now renders 48 poses for a 2 s loop at 24 fps (about 1 minute on CPU), and the jitter is a smooth periodic wobble (sines with whole cycles per loop) instead of random per pose. The pool layer also loops at 48 frames: its foam and sparkles are driven by sines, because rolling the noise by a fraction of the image leaves a jump at the loop point. Clip `fountain_v3_24fps.mp4`. The user: this is "the direction we're going", to be tightened later.

## Steam: scrolling noise, banded (worked)
`steam_noise.py`: three noise layers rolled by whole pixels (so it loops), domain-warped sideways, widening plume, semi-banded alpha, pale tint. Reads as soft rising steam over the painting's roofs. Gotcha: `np.roll` with a positive shift on axis 0 moves things down; the first clip rose backwards (the user noticed), so the shift is negative. No addon needed.

## Lowmere smoke: noise versus fluid sim
- `smoke_noise_vs_fluid.py` compares the same purple on a plain dark backdrop (no Lowmere painting exists).
- Warped scrolling noise: wispy, curling, looks good already.
- `fluid_sim_numpy.py` (a quick Stable Fluids sim with vorticity, 256x256): after two settings it gave blobs, then grainy turbulence. Not better than the noise. A tuned sim at higher resolution, ideally on the GPU in Godot, was not tried.
- Verdict: use the noise smoke for Lowmere. Keep a fluid sim for short bursts (Pip's fart), where no loop is needed.
