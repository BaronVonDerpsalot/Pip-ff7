# Recipe: Pip goes zorbing (THE-288)

A Minigame3D in the arena (`minigames-3d.md`). The host is the badger on Pipe Hill (`data/minigames/spots.json`).

| To change | Edit |
|---|---|
| the hill: bends, steepness, width, hay bales, streams, sheep, mushrooms, beans, checkpoints | the tables at the top of `scripts/minigames/zorb_course.gd` |
| the feel: top speed (`drag`), steering, how hard bends throw him | the exports and constants in `scripts/minigames/zorbing.gd`; easy mode is in `MinigameAssist.EASY` |
| how it looks | `zorb_set.gd` (scenery), `zorb_ball.gdshader` (the frosted ball). The things on the hill are Meshy models (`assets/new_models/zorb_*.glb`), each with a switch in Debug menu > New models and its old plain shape behind it |
| Pip's pose | `zorb_pip.gd` (bones pointed in code; the rig and its clips are untouched) |
| the jacket and shades (worn all the way through) | `zorb_outfit.gd` and the two `zorb_*` shaders beside it |

- The ball is moved by hand in (s metres down the hill, u metres across), not by the physics engine.
- Check it: `only=zorbing` in the tests. Bot times: `godot --headless --path . res://scratch/zorb/shot.tscn -- /tmp/zorb --bot`. Pictures: the same scene without `--headless` and `--bot`, under `xvfb-run` with `--rendering-method gl_compatibility`.

## Gotchas
- **Clothes without touching the rig** (2026-12-22): the jacket is a second skinned mesh cut from Pip's own triangles by skin weight and pushed out along the normals, sharing his `Skin`. It follows any pose. Cut hems in the shader (his rest position is in UV2), or they come out jagged.
- A minigame added to `spots.json` also changes the host count that `wickwater_3d.gd`'s `--probe` expects.
- (2026-12-23) Mushrooms fling the ball a long way: keep rails beside any that stand near a bend or the finish, or a good run ends in a fall. The bot prints where it fell.
- **Concepts without a pod** (2026-12-24): `tools/new_models/zorb_concepts.py` draws flat SVG pictures (ink line, two tones, white) and Meshy `meshy-t2.5` + `meshy-n1` copies them almost exactly, 15 credits a model. Good for simple props; turn them to PNG with Playwright.
