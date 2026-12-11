# Recipe: a tracked cinematic (Pip in a Flow camera move)

The FF7 trick: a pre-rendered camera move with the real Pip standing in it. Flow makes the move, Blender works out where Flow's camera went, and Pip (from his rig, `pip-blender.md`) is rendered through that camera. Rare, for showstopper shots; most cinematics just blend into the live screen and let Pip walk in. Filed in Later (DECISIONS, 2026-11-29); proven once on a test square, not yet used in the game.

## 1. Make the move in Flow, backwards
The move has to land exactly on the gameplay still, so start from it and reverse.
- Image-to-video with the **gameplay still as the first frame** and no last frame. Prompt the move away from it, e.g. "Single continuous drone shot. The camera slowly rises and pulls back from eye level beside the fountain, climbing above the rooftops while tilting down, until it looks almost straight down on the square." End a little short of straight down.
- Don't ask for first and last frame from two separate stills: unless the two are the same place in every detail, Flow crossfades or cuts.
- Anything that moves in the shot plays backwards once reversed (fountains, clouds, a walking Pip). Keep Pip still if he's baked in, and blend the last half-second into the live screen, where the real animation takes over.
- Reverse for viewing with `ffmpeg -i clip.mp4 -vf reverse -an out.mp4`. Track the un-reversed clip; the camera reverses with it.

## 2. Solve the camera
`tools/cinematic_track/solve_plate.py`, run inside Blender a stage at a time (set its SETTINGS first, and open a Clip Editor and a 3D Viewport):
1. `stage_track()` tracks features from the gameplay frame, solves, deletes the worst tracks and re-solves. Look for **under 1 px error** with every frame solved. The test square gave 0.63 px over 188 frames.
2. `stage_scene()` fits the ground to the tracks low in the gameplay frame, sets the scale from the camera's height there (1.5 m for an eye-level shot), keys `TrackCam`, and adds a 1 m floor grid, Pip on his spot and, if `POLE_PIXEL` is set, a red pole on a landmark.
3. `stage_render()` renders grid, pole and Pip over transparency; lay them over the plate with ffmpeg.

## 3. Check it with the pole, not by eye
The red pole stands on a landmark (the fountain's centre). Play the overlay reversed: the pole must stay planted and upright on the landmark, and the grid must stick to the paving. If it does, the solve is good, whatever else looks odd. To check where Pip is in a frame, project his position through the camera (`world_to_camera_view`) rather than looking for him; he's often outside the frame for the high part of a descent, which is right.

## 4. Only if the solve fails
- **Polychase** (free Blender extension, installed on this PC): pins a proxy mesh to the footage and tracks the camera from it. You place pins at the gameplay frame on ground-level spots visible in both frames, jump to the far end and drag them onto the same spots. Needs the proxy mesh drawn as wireframe and an active object selected. With only a flat floor it drifts badly on top-down views, so give it walls too.
- **Other tools:** KeenTools GeoTracker (paid, the polished version of Polychase), SynthEyes (standalone matchmover), fSpy (camera from one still's vanishing lines, also handy for a screen's walkmesh).
- **Or don't track at all:** lift the still into a 3D world (Marble, HY-World) and fly a camera you set, or generate the video on ComfyUI with a depth-controlled model from a camera move made in Blender. Untried.

## Files (kept out of git)
Work in `../preprocessing/_inbox/<shot>/`: the Flow clip, the `.blend`, renders and check videos. Keep the chosen clip and `.blend` in `../kept-assets/cinematics/` once a shot is used.

## Gotchas
- **Too many tracks froze Blender** (2026-11-29, M5): re-detecting at six frames gave 1,100+ tracks, and five solves in a row with focal refinement never finished; Blender had to be killed, losing an unsaved scene. When re-tracking, keep to a couple of hundred good tracks, solve once per call, and save the `.blend` after every stage.
- **A figure in the plate passed for Pip** (2026-11-29, M5): a tiny figure Flow drew near the buildings was taken for Pip on the wrong side of the fountain, which sent an hour into fixing a solve that was right. When judging where Pip is, project his position through the camera, and check whether the thing sits in the same place in every render whatever the camera (then it's in the plate).
- **Pins that fight usually mean bad pins** (2026-11-29, M5): two rounds of Polychase pins on an aerial frame disagreed by 13 m and knocked the pole flat, while the automatic solve held it upright throughout. When pins pull each other off on a shot that already solves cleanly, trust the solve.
- **Polychase's operators run in the background** (2026-11-29, M5): `analyze_video`, `track_sequence` and `refine_sequence` return `RUNNING_MODAL` at once and work on a timer. When driving them from the Blender MCP, poll `bl_ext.blender_org.polychase.properties._transient_state` (`is_preprocessing`, `is_tracking`, `is_refining`). Pin mode only exits on a UI event, so ask the user to press Esc in the viewport.
- **A blocking Blender call times the MCP out, then queues** (2026-11-29, M5): a long solve made every later `execute_blender_code` time out at 140 s while Blender stayed busy. When a call times out, wait and send one check, not several.
- **Blender's extensions site is blocked from the sandboxes** (2026-11-29, M5): downloads from extensions.blender.org failed from both the cloud shell and the PC's shell. Installing from inside Blender worked: `bpy.ops.extensions.repo_sync_all()`, then `bpy.ops.extensions.package_install(repo_index=0, pkg_id="polychase")`.
