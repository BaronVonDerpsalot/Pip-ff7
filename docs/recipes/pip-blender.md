# Recipe: Pip from Blender

Pip is never generated. Every frame comes from his rig. The one exception: Flow, or ComfyUI with a Pip LoRA, may make Pip in a cinematic too complex to stage in-engine (DECISIONS, 2026-11-21 and 2026-11-24); anything the engine can do with his rig sprites still uses them. Rig details (bones, axes, weights): `pip-rig.md`.

## Files (kept out of git)
On Mike's PC in `Pip FF7/kept-assets/blender/`:
- `pip3d_named.blend`: the master model. Weights cleaned up, bones renamed. Use this one.
- `pip_sketchtest.blend`: the look setup (Line Art pencil strokes, watercolour fill, camera).
- `pip_sketchtest_sprites.blend`: the same setup with the keyed loops that made the current sprite set.
- `pip3d_bone_map.json`: old bone names to new. `pip_poses_named.json`: the pose spec in the new names.
- The untouched original is in Mike's Eagle library. Always work on a copy.

## Where the sprites live
- **The game's sheets are in the repo**, in `assets/pip/`: one `pip_<kind>_<direction>_sheet.png` per loop, 320px frames side by side. This is the copy that counts.
- `Pip FF7/kept-assets/sprites/` (outside git) keeps the extras: GIFs, single frames, and loops the game doesn't use yet (bored).
- Five directions are rendered (down, down-right, right, up-right, up); the game mirrors them for the other three.

## Steps
1. Pose and key the loop on the rig. Render-only proportion tweaks (head ×1.16, slightly chubbier body) live on the pose, never on the model.
2. Fill: toon shading (one sun light, three hard tone bands, flat eyes, a lighter belly oval) with a soft watercolour blotch multiplied over it.
3. Lines: Line Art traces the model as pencil strokes, which are subdivided, doubled and given a wobble that re-randomises every 2 frames.
4. Camera: orthographic, 22 degrees of elevation, the same for every direction. Rotate the character, not the camera.
5. Render 320px transparent frames with the feet at a fixed anchor (160, 276). Mirror for the left-facing directions.
6. Multiply a paper grain over the frames, then pack them into sheets. The grain is one fixed 320px texture used on every frame of every sheet, at strength 0.15 (light), normalised so his overall brightness doesn't shift: `kept-assets/sprites/_grain/grain.py` (`make_grain()`, `apply()`), with the texture saved as `pip_paper_grain_320.png` beside it. Grain the clean sheets kept in `kept-assets/sprites/`, never sheets that are already grained. Name each `pip_<kind>_<direction>_sheet.png` and put it in the repo's `assets/pip/` (GIFs and single frames go to `kept-assets/sprites/`).
7. Let the editor import the sheets, then rebuild Pip's animations with `BuildPipFrames.build()` (`tools/build_pip_frames.gd`, e.g. from Ziva's `execute_script`). Every sheet becomes an animation named `<kind>_<direction>`. Run the marsh scene and check he walks.

## Run and creep
The game handles running (L3 or Shift) and creeping (a gentle push, or holding C), with its own loop for each in all five directions. To re-render them:
1. Key a run loop and a creep loop on the rig. A run leans forward with longer strides and both feet briefly off the ground. A creep is low, slow and careful, with the knees bent.
2. Render and pack them exactly like the walk (steps 2–6 above): the same five directions, 320px frames, feet at (160, 276), the same camera, lines and paper grain.
3. Name them `pip_run_<direction>_sheet.png` and `pip_creep_<direction>_sheet.png`, with `<direction>` one of `down`, `downright`, `right`, `upright`, `up`. That's ten sheets in all, in the repo's `assets/pip/`.
4. Rebuild with `BuildPipFrames.build()`. It makes `run_<direction>` and `creep_<direction>`, at 12 and 7 frames a second (`FPS` in `tools/build_pip_frames.gd`). The game switches to them on its own, and the stand-in and flash stop for any direction that has a real sheet.
5. Run the marsh and check each gait in a few directions. If a loop's stride doesn't match how fast Pip slides, adjust `run_speed`/`creep_speed` on Pip (`scripts/pip.gd`) or the loop's frame rate.

## Live 3D Pip
In the game Pip is a live 3D model drawn with the outline (DECISIONS 2026-11-30), not the sprite sheets. `scripts/pip_live3d.gd` renders `assets/pip/live3d/pip_live.glb` in its own 320px viewport, framed like the sprite renders (orthographic 6.4, 22 degrees, feet at frame pixel (160, 276)), and hands it to Pip's sprite as every animation's frame, so his light tint, occlusion, shadow and reflection work unchanged. F3 (pad Back) cycles the outline, edge lines, both, and the old sprites.
- Fill: `pip_toon.gdshader` (three hard bands). Outline: `pip_hull.gdshader` (inverted hull, thickness wobbling and re-seeded every 2 animation frames). Watercolour blotch, paper grain and the edge lines: `pip_ink.gdshader`.
- To change his model or loops, export again from the rig: open a copy of `pip_sketchtest_sprites.blend` (the keyed loops live there, not in `pip3d_named.blend`), and bake the body material's base colour plus belly oval to an image (Cycles, Emit, with `Mix.001` wired into the emission; the oval is procedural, so glTF can't carry it). Swap the materials for flat Principled ones using that image, remove the CelOutline Solidify, and export Armature, body, brows and eyes as `.glb` (Actions mode, sampled every frame). Copy it over `assets/pip/live3d/pip_live.glb`. The work copy from 30 Nov is `preprocessing/pip_live3d/pip_live3d_work.blend` (the copy from before the fart was added sits beside it as `pip_live3d_work.backup-2026-12-08.blend`).
- To export again from the work copy without disturbing the other loops, select Armature, Cube.003, Cube.001, Cube.002, Sphere and Sphere.001 and run `bpy.ops.export_scene.gltf(filepath=..., export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=1)`, every other option at its default. On 8 Dec (Blender 5.2) that reproduced `pip_idle` and `pip_walk` channel for channel.
- The head ×1.16 and chubbier body are bone scale keys inside each action, so they export as animation. With no loop playing he has the plain proportions.
- New loops only need to be actions in the `.glb`: `step()` in `pip_live3d.gd` picks the clip by gait (today idle, and walk for everything else). Each 8-frame loop is sampled at 24 fps in the file and stepped at the sprites' rates (`FPS`). One-off actions are the exception: `pip_fart` plays once from its start, and its length is how long Pip stands still for the fart (`fart_time` stands in while the `.glb` has no such action).
- The fart (`pip_fart`, 1 s: a fast drop into a squat with his arms tucked in, half a second of grimacing and pushing with one eye squeezed shut and the other popping wide, a fast return) comes from `tools/pip_fart_gen.py`. In the work copy, run it from Blender's Python console (`exec(open(r"<repo>/tools/pip_fart_gen.py").read())`): it rebuilds only that action, from poses laid over the idle's frame 1, so it keeps his proportion keys and plants his feet. The game shows it on twos, stepping at 12 fps (`FART_FPS`) as the loops step at theirs. The fart comes out at frame 8, and the cloud, sound and villagers' cue wait for it: if you move `RELEASE` in the script, change `fart_release_at` on Pip (`scripts/pip.gd`) to match.

## Other characters (villagers)
Villagers are Meshy rigged models (DECISIONS 2026-11-20), drawn live in the game as 3D with Pip's look, like him (DECISIONS 2026-12-08). The first is the mole tinker. His Meshy download (Mixamo rig with Walking, Running and four gestures) is `kept-assets/blender/Meshy_AI_Gogglemole_the_Tinker_20261120_animated_mixamo_All_animation.glb`, and the game's copy is `assets/mole/live3d/mole_live.glb`.
1. Slim the Meshy `.glb` for the repo: `python3 -I tools/slim_meshy_glb.py <meshy.glb> assets/<name>/live3d/<name>_live.glb 1024`. It keeps the mesh, rig and clips, drops the normal and metal maps (the toon fill ignores them), and shrinks the base colour from 8K to 1024. The mole went from 89 MB to 5.4 MB.
2. Set `live_model` on the villager's scene (see `scenes/mole.tscn`), and `live_model_scale` to get his height compared with Pip's right. The mole is 3.37, the same as his Blender renders, for about 1.25x Pip. `VillagerLive3D` sizes the frame from the villager's `height_factor` (320px times it: 400px for the mole) and moves Pip's camera back by the same factor, so the feet land where the sheets put them and the sprite's offset stays the same.
3. Meshy packs have no idle, so the idle holds the first frame of `idle_clip` (the mole: `Agree_Gesture`) and breathes on the spine. The walk loops `walk_clip`, stepped 8 frames to a loop like the sheets.
4. The lines are Pip's hull at `line_thickness` in the model's own units (Pip's 0.022 divided by the model's scale). The grain is Pip's 320px texture, tiled to keep its size in a bigger frame.
5. Check by rendering: in the cloud, `xvfb-run` with `--rendering-method gl_compatibility --rendering-driver opengl3` renders the game for real, so a probe script can save the screen and each viewport to PNG (2026-12-08). Judge the colours on Mike's PC, because the cloud uses the compatibility renderer.
6. Hypnotised swirls: set `live_eyes` (the eye centres in the .glb's bind pose), `live_eyes_facing` and `live_eye_size` on the villager (see `scenes/mole.tscn`). `villager_swirl.gdshader` draws the swirls on the head bone, and they shrink away when he wakes.

The mole's sprite sheets (`assets/mole/`) stay in the repo as the fallback: clear `live_model` and he's back on them. To render sheets for a villager the old way: import the Meshy `.glb` into a copy of `pip_sketchtest.blend`, give it the toon material and link it into `PipLA`, scale the armature, anchor on the rig's origin, sample the walk at 8 times, render five directions by turning the armature, and grain with `grain.py` at `make_grain(size=400)`. The mole's work file is `kept-assets/blender/villager_mole_trial.blend`.

## Gotchas
- Through the Blender MCP, changes made by script don't mark the file as unsaved. Save explicitly.
- Rendered frames come back as base64 up to about 2 MB per call, so render one direction per call.
- Blender 5.2's Line Art modifier type is `LINEART`; it has `radius` and no `thickness`.
- To raise an arm, rotate `upper_arm.*`, never `shoulder.*` (its head is on the body centreline, so the arm swings through the torso). Pose limbs first and any body twist last.
- Use a pose file that matches the `.blend`: `pip_poses_named.json` goes with `pip3d_named.blend`.
- Arms are thin and have no hands: use arm poses for silhouette, not hand detail.
- Don't colour-grade Pip to match a screen. He stays full colour.
- Every sheet needs the same grain at the same strength, or his texture changes when he switches gait.
- Run and creep are keyed by `kept-assets/blender/pip_runcreep_gen.py` (also a text block in `pip_runcreep_work.blend`). It poses legs by phase, then plants each stance foot by adjusting hip height and leg extension.
- **Rebuilding Pip's frames from a script drops their uids** (2026-11-13, M4): `BuildPipFrames.build()` run from `execute_script` saved `pip_frames.tres` without its own uid (`uid://dt72edp4e1f1l`) or the sheets' uids. It was committed and pushed like that. When you rebuild from a script, compare the file's header with the last commit before committing, and put the uids back from each sheet's `.import` file if they've gone. Nothing broke this time, because `pip.tscn` loads the file by path.
- **glTF can't keep "inherit scale: none"** (2026-11-30, M5): head, shoulders and hips use it, so the body's squash leaks into them a little in the export. Re-imported into Blender, his outline was within about 1% of his height. When re-exporting, compare a posed frame before and after.
- **`flat` is a reserved word in Godot shaders** (2026-11-30, M5): `uniform bool flat` failed to compile, and Pip drew as a black silhouette. When a shader-drawn part goes black, check `get_godot_errors` for a compile error.
- **A paused probe doesn't update Pip's shadow and reflection** (2026-11-30, M5): they sync his frames in their own `_process`, so in a paused probe they kept drawing the old sprite frames. When probing with the tree paused, call their `_process(0.0)` by hand after posing him.
- **Win: measure the feet, not the whole frame** (2026-11-13, M4): in the side and diagonal views, the run and creep leans move the body's bounding box 25–30px ahead of centre, though the feet stay centred. When checking that the feet sit on the contact shadow, try `get_used_rect` on just the bottom 25 rows of each frame.
- **Godot renames Mixamo bones** (2026-12-08): `mixamorig:Spine1` in the `.glb` is `mixamorig_Spine1` on the imported Skeleton3D, so `find_bone` with the colon returns -1. Use the underscore.
- **The mole's eyes are the dots below his goggles** (2026-12-08, M6): the first swirls went in his goggle lenses, which sit up on his forehead, and Mike pointed out that his eyes are the two black dots below them. When placing anything on a villager's face, try a close render of the face first, and ask if it's unclear which part is the eye.
- **Win: find a spot on a Meshy model from its texture** (2026-12-08, M6): reading `mole_live.glb` with pygltflib, sampling the base colour through each triangle's UVs and keeping the darkest texels on the front of the head found his eye dots (about ±0.135, 1.445, 0.433 in bind pose). The face normals there gave the way each eye looks. When something has to sit on a feature of a Meshy model (eyes, a badge, a prop), try that instead of guessing coordinates.
- **A new pose every two frames reads as jerky** (2026-12-08, M6): pip_fart's first take changed pose every two frames, and Mike found it fast and jerky. When keying a one-off action, try fast moves into and out of a held pose (the fart drops in 4 frames, holds the squat for half a second and is back in 8).
- **The Blender MCP connects a moment after Blender opens** (2026-12-09, M7): a call made as Blender was starting failed with "Cannot connect to Blender at localhost:9876", and a retry shortly after worked, because the MCP add-on starts its server by itself (`use_autostart` in its preferences). When the Blender tools can't connect, check Blender is running (`Get-Process blender`) and try again before asking Mike to start the server.
- **Win: open the file in the Blender Mike already has open** (2026-12-09, M7): asked to open the fart for review, loading the work copy into his empty Blender through the MCP (`bpy.ops.wm.open_mainfile` from a `bpy.app.timers` timer, then playback started with `context.temp_override` on the 3D view) put it in front of him without a second window. When Mike asks to see something in Blender, try that.
- **Win: compare a new export with the repo copy** (2026-12-08, M6): every take of pip_fart was exported to a scratch file and compared with the repo's `pip_live.glb` (nodes, meshes, skins and each action's channels), and `pip_idle` and `pip_walk` came out identical. When adding an action, try `python -I tools/glb_compare.py <repo .glb> <new .glb>` before copying the new one in.
