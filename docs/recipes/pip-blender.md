# Recipe: Pip from Blender

Pip is never generated. Every frame comes from his rig. The one exception: Flow, or ComfyUI with a Pip LoRA, may make Pip in a cinematic too complex to stage in-engine (DECISIONS, 2026-11-21 and 2026-11-24); anything the engine can do with his rig sprites still uses them. Rig details (bones, axes, weights): `pip-rig.md`.

## Files (kept out of git)
On the user's PC in `Pip FF7/kept-assets/blender/`:
- `pip3d_named.blend`: the master model. Weights cleaned up, bones renamed. Use this one.
- `pip_sketchtest.blend`: the look setup (Line Art pencil strokes, watercolour fill, camera).
- `pip_sketchtest_sprites.blend`: the same setup with the keyed loops that made the current sprite set.
- `pip3d_bone_map.json`: old bone names to new. `pip_poses_named.json`: the pose spec in the new names.
- The untouched original is in the user's Eagle library. Always work on a copy.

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
`pip_run` and `pip_creep` are actions in the live-3D work copy since 2026-12-11, appended unchanged from `kept-assets/blender/pip_runcreep_work.blend` (the loops signed off on 13 Nov) and exported into `pip_live.glb`. To re-key them, run `pip_runcreep_gen.py` in that file, then append the two actions into the work copy again and export. The steps below are the old sprite route.

The game handles running (L3 or Shift) and creeping (a gentle push, or holding C), with its own loop for each in all five directions. To re-render them:
1. Key a run loop and a creep loop on the rig. A run leans forward with longer strides and both feet briefly off the ground. A creep is low, slow and careful, with the knees bent.
2. Render and pack them exactly like the walk (steps 2–6 above): the same five directions, 320px frames, feet at (160, 276), the same camera, lines and paper grain.
3. Name them `pip_run_<direction>_sheet.png` and `pip_creep_<direction>_sheet.png`, with `<direction>` one of `down`, `downright`, `right`, `upright`, `up`. That's ten sheets in all, in the repo's `assets/pip/`.
4. Rebuild with `BuildPipFrames.build()`. It makes `run_<direction>` and `creep_<direction>`, at 12 and 7 frames a second (`FPS` in `tools/build_pip_frames.gd`). The game switches to them on its own, and the stand-in and flash stop for any direction that has a real sheet.
5. Run the marsh and check each gait in a few directions. If a loop's stride doesn't match how fast Pip slides, adjust `run_speed`/`creep_speed` on Pip (`scripts/pip.gd`) or the loop's frame rate.

## Live 3D Pip
In the game Pip is a live 3D model drawn with the outline (DECISIONS 2026-11-30), not the sprite sheets. `scripts/pip_live3d.gd` renders `assets/pip/live3d/pip_live.glb` in its own 320px viewport, framed like the sprite renders (orthographic 6.4, 22 degrees, feet at frame pixel (160, 276); a screen can set another elevation with its `camera_elevation`, which live villagers on it share), and hands it to Pip's sprite as every animation's frame, so his light tint, occlusion, shadow and reflection work unchanged. F3 (pad Back) cycles the outline, edge lines, both, and the old sprites.
- Fill: `pip_toon.gdshader` (three hard bands). Outline: `pip_hull.gdshader` (inverted hull, thickness wobbling and re-seeded every 2 animation frames). Watercolour blotch, paper grain and the edge lines: `pip_ink.gdshader`.
- To change his model or loops, export again from the rig: open a copy of `pip_sketchtest_sprites.blend` (the keyed loops live there, not in `pip3d_named.blend`), and bake the body material's base colour plus belly oval to an image (Cycles, Emit, with `Mix.001` wired into the emission; the oval is procedural, so glTF can't carry it). Swap the materials for flat Principled ones using that image, remove the CelOutline Solidify, and export Armature, body, brows and eyes as `.glb` (Actions mode, sampled every frame). Copy it over `assets/pip/live3d/pip_live.glb`. The work copy from 30 Nov is `preprocessing/pip_live3d/pip_live3d_work.blend` (the copy from before the fart was added sits beside it as `pip_live3d_work.backup-2026-12-08.blend`).
- To export again from the work copy without disturbing the other loops, select Armature, Cube.003, Cube.001, Cube.002, Sphere and Sphere.001 and run `bpy.ops.export_scene.gltf(filepath=..., export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True, export_frame_step=1)`, every other option at its default. On 8 Dec (Blender 5.2) that reproduced `pip_idle` and `pip_walk` channel for channel.
- The head ×1.16 and chubbier body are bone scale keys inside each action, so they export as animation. With no loop playing he has the plain proportions.
- Since 2026-12-23 (THE-297) the game makes his idle, walk, run and creep itself, over the ones in the `.glb`: `pip-loops.md`. All of them put his left foot down on frame 0. The `.glb`'s own loops still give his proportions, and `pip_fart` is still played from it.
- New loops only need to be actions in the `.glb`: `step()` in `pip_live3d.gd` picks the clip by gait (`GAIT_CLIPS`: `pip_idle`, `pip_walk`, `pip_run`, `pip_creep`; a gait whose action is missing plays the walk). Each moving loop's left-foot landing frame is in `FOOTFALLS`, so the juicy squash and footfall dust (`PipJuice`) land with his feet: set it for any new moving loop. Each 8-frame loop is sampled at 24 fps in the file and stepped at the sprites' rates (`FPS`). One-off actions are the exception: `pip_fart` plays once from its start, and its length is how long Pip stands still for the fart (`fart_time` stands in while the `.glb` has no such action).
- The fart (`pip_fart`, 1 s: a fast drop into a squat with his arms tucked in, half a second of grimacing and pushing with one eye squeezed shut and the other popping wide, a fast return) comes from `tools/pip_fart_gen.py`. In the work copy, run it from Blender's Python console (`exec(open(r"<repo>/tools/pip_fart_gen.py").read())`): it rebuilds only that action, from poses laid over the idle's frame 1, so it keeps his proportion keys and plants his feet. The game shows it on twos, stepping at 12 fps (`FART_FPS`) as the loops step at theirs. The fart comes out at frame 8, and the cloud, sound and villagers' cue wait for it: if you move `RELEASE` in the script, change `fart_release_at` on Pip (`scripts/pip.gd`) to match.

## Pip holding or pushing something (2026-12-21, THE-204)
Worked example: the wheelbarrow in the festival barrow race. Nothing here needs the PC, the master rig or credits.
1. **Bake**: `tools/pip_barrow_gen.py` reads `pip_live.glb` with the `bpy` module (`uv venv --python python3.13`, then `pip install bpy`), stands on his own idle, walk and run loops, adds a lean, a longer stride and arm IK to the prop's handles, and writes a clips-only `.glb` (`pip_barrow_clips.glb`, 180 KB). `pip_live.glb` is never touched. Give it a folder to get check renders. It prints the hand gap and the speed at which a planted foot stays still.
2. **Hold**: `scripts/pip_barrow.gd` adds those clips to his AnimationPlayer as a library, keeps the prop as a child of his model where the clips put his hands, and sets the clip's pace from his real speed. The prop turns about the grips to follow a slope, so his hands stay on.
3. **Switch on**: `push: barrow` on a `== race` block in `lines/story_3d.txt`. For another prop, copy the two scripts and change the size, grip and axle numbers in both.
4. **Check**: `-- --story` on `scenes/wickwater_3d.tscn` checks that he gets the barrow and gives it back.

Gotchas:
- **A bought walk clip can be far too slow for the game** (2026-12-21): Meshy's "Push and Walk Forward" (3 credits) is a slow wall shove, about 0.13 m/s at Pip's size, while the race runs at 3.5 to 6.9 m/s. Before buying a moving clip, compare its stride with the game's speed. His own loops plus a lean and IK looked better and cost nothing.
- **A retarget that copies only rotations loses Pip's proportions** (2026-12-21): his big head and chubby body are scale keys in each clip, so a new clip without them shows a thin, small-headed Pip. Start from one of his own loops.
- **His feet still slip a little at a full run** (2026-12-21): his legs are about 0.24 m long, so no foot speed matches 6.9 m/s. The walk matches; the run is capped at 2.6 times its own pace, because faster only blurs.

## Cinematic stills (2026-12-10)
Painted stills with Pip in them, for the Story Room's cinematics (Pip is allowed there, DECISIONS 2026-11-21 and 2026-11-24). He's never generated freehand: his look comes from a render of the game model, so no Pip LoRA is needed. Runs from a cloud thread with the RunPod pod (`comfyui.md`, "Driving RunPod from the cloud").
1. Blender as a Python module: `python3 -m venv /tmp/bvenv && /tmp/bvenv/bin/pip install bpy` (PyPI; blender.org is blocked). Don't name a script after a stdlib module (an `inspect.py` crashed Blender's import).
2. Stage the shot in `tools/stills/shots/<id>.json` and render with `/tmp/bvenv/bin/python -I tools/stills/render_pip.py tools/stills/shots/<id>.json tools/stills/shots/<id>`. It poses `pip_live.glb` (read-only), adds rough props (knapsack on a stick, sword, wheelbarrow) and kit creatures from `assets/creatures/` (the Organ, the General, the firefly...), and renders colour, depth and a props mask. Render folders stay out of git.
3. Paint with `python3 -I tools/stills/stills.py <pod url> tools/stills/shots/shots.json <outdir>`. Pass A paints the scene from `prompt_a`, with Pip left out of the depth guide. Then Pip's render is pasted in (`place`: centre x, feet y, height as fractions of the frame, or `"full"` when the render is already framed at 1920x1088). Pass B repaints the whole frame at 0.4, and pass C repaints only the props and creatures at `props_denoise`. Finals are `<id>_c.png`, or `_b40` when there are no props. Each shot takes 3 to 6 minutes. Stills go to project files (`pip-stills/`), not git.
Bone directions (bone-local degrees): `head` x minus looks up; `upper_arm.R` z -100 with `upper_arm.L` z +100 puts both arms up; `upper_arm.R` [0, 40, -60] with `forearm.R` [0, 0, -90] holds a stick on his shoulder; `spine` x plus leans him forward; `jaw` x plus opens his mouth.
Gotchas:
- **Pip in the pass-A depth guide gets painted as someone else** (2026-12-10): with his silhouette in the depth map, FLUX painted a girl in a red dress where he would stand. Paint the scene without him, then paste him in.
- **Above 0.4 he drifts** (2026-12-10): at 0.55 his ears and face started to change. At 0.4 he gets the painted look (whiskers, eye shine, soft shading) and keeps his shape, but grey prop blocks stay grey. That's why props get their own masked repaint (0.6 to 0.8).
- **Paint the big creatures from their kit model** (2026-12-10): the Organ from words alone came out as a hairy haystack. Rendered from `bog_organ_swirl` and repainted at 0.55, it matched the model.
- **Kit creatures lose their look in the props pass** (2026-12-10): at 0.55 the General became a cute mushroom child and the firefly a white moth, while at 0.4 (pass B) they kept their faces. Use the props pass for rough Blender props only, and take `_b40` as the final for creature shots. A glowing firefly paints as a white blob, so keep her glow low.
- **Back views read as a peach blob** (2026-12-10): from directly behind, nothing says "Pip". Turn the camera until his profile, an eye and an ear show (azimuth about 105 to 125).
- **Pip's head stretches when it pitches back past about 20 degrees** (2026-12-10): `head` x -30 or more turns the skull into an egg and stretches the neck, in the Blender render itself, before FLUX touches it (so the stills' deformed heads were the rig, not drift). Spread a look-up over the body instead: `spine` -8, `chest` -10, `head` -12 reads as the same look-up with a round head. Test a new pose on a plain render first.
- **Hard edges in the depth guide show up in the painting** (2026-12-10): a filled ellipse standing in for the Organ was painted as a visible circle. Blur any hand-made depth shapes.

## Other characters (villagers)
Moved to `creature-kit.md`, with the creature kit, villager colourways and their gotchas.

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
- **Rebuilding Pip's frames from a script used to drop their uids** (2026-11-13, M4; fixed 2026-12-09): `BuildPipFrames.build()` run outside the editor saved `pip_frames.tres` without its own uid (`uid://dt72edp4e1f1l`) or the sheets' uids. It now reads the old uid and sets it back with `ResourceSaver.set_uid`, and copies each sheet's uid from its `.import`; a headless `-s` rebuild of Pip's and the mole's frames came out byte-identical. Still glance at the file's header in `git diff` before committing a rebuild.
- **glTF can't keep "inherit scale: none"** (2026-11-30, M5): head, shoulders and hips use it, so the body's squash leaks into them a little in the export. Re-imported into Blender, his outline was within about 1% of his height. When re-exporting, compare a posed frame before and after.
- **`flat` is a reserved word in Godot shaders** (2026-11-30, M5): `uniform bool flat` failed to compile, and Pip drew as a black silhouette. When a shader-drawn part goes black, check `get_godot_errors` for a compile error.
- **A paused probe doesn't update Pip's shadow and reflection** (2026-11-30, M5): they sync his frames in their own `_process`, so in a paused probe they kept drawing the old sprite frames. When probing with the tree paused, call their `_process(0.0)` by hand after posing him.
- **Win: measure the feet, not the whole frame** (2026-11-13, M4): in the side and diagonal views, the run and creep leans move the body's bounding box 25–30px ahead of centre, though the feet stay centred. When checking that the feet sit on the contact shadow, try `get_used_rect` on just the bottom 25 rows of each frame.
- **A new pose every two frames reads as jerky** (2026-12-08, M6): pip_fart's first take changed pose every two frames, and the user found it fast and jerky. When keying a one-off action, try fast moves into and out of a held pose (the fart drops in 4 frames, holds the squat for half a second and is back in 8).
- **The Blender MCP connects a moment after Blender opens** (2026-12-09, M7): a call made as Blender was starting failed with "Cannot connect to Blender at localhost:9876", and a retry shortly after worked, because the MCP add-on starts its server by itself (`use_autostart` in its preferences). When the Blender tools can't connect, check Blender is running (`Get-Process blender`) and try again before asking the user to start the server.
- **Win: open the file in the Blender the user already has open** (2026-12-09, M7): asked to open the fart for review, loading the work copy into his empty Blender through the MCP (`bpy.ops.wm.open_mainfile` from a `bpy.app.timers` timer, then playback started with `context.temp_override` on the 3D view) put it in front of him without a second window. When the user asks to see something in Blender, try that.
- **Win: compare a new export with the repo copy** (2026-12-08, M6): every take of pip_fart was exported to a scratch file and compared with the repo's `pip_live.glb` (nodes, meshes, skins and each action's channels), and `pip_idle` and `pip_walk` came out identical. When adding an action, try `python -I tools/glb_compare.py <repo .glb> <new .glb>` before copying the new one in.
