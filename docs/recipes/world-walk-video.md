# Recipe: Pip walks through changing worlds (AI video behind the real Pip)

A stand-alone video, not part of the game: one walk towards the camera, sixteen styled worlds, every cut on a footstep.
Made 2026-12-23; the user on the second cut: "fucking superb". Scripts: `tools/world_walk/` (a record of what ran; the
game doesn't load them). Pods: `comfyui.md`, and `runpod-killswitch.md` first.

**The rule that made it work: the AI paints the world, never the Pip you see.** In the first cut the model redrew him in each
style, and he "crossed into uncanny valley too often". The second lays the game's own Pip over the redrawn one. The walk and
outline are the same, so the AI's shadows and reflections still fit him.

## The steps
Work in a scratch folder outside the repo, with the scripts copied there (they read and write `pod_id`, `jobs.json`, `clips/`).
1. **Guide video.** `walk.tscn -- out=DIR n=33 layout=open pass=depth` renders the walk as depth: 16 fps, 8 frames a step. Make it
   an mp4 named `walk_open_depth.mp4`. The same with `pass=colour` gives `walk_first.png` (first frame).
2. **Pod.** `pod.py` starts it (RTX PRO 4500), `put.py` adds a small node that fetches Wan 2.2 Fun VACE 14B onto the pod's own
   disk, so the volume stays as it was. Upload the guide and first frame to ComfyUI's input.
3. **One still a world.** `stills.py SEED NAME...` has FLUX Kontext put him in each world (`K` in `worlds.py`). About 25 s each.
   `up.sh NAME...` sends the picks back up.
4. **One clip a world.** `gen.py sopen SEED NAME...`: the depth video steers, the still is the *reference image*, 4 steps with the
   lightx2v LoRAs. 33 frames at 1024x576, about 45 s each. `fetch.py SECONDS` collects.
5. **Smooth.** `smooth.py` doubles the frame rate to 32 with RIFE on the pod (`rifeput.py` uploads the model). Stop the pod.
   Save each pick as `clips/<name>_final.mp4`.
6. **The real Pip on top**, no graphics card needed. `walk32.tscn` renders him on nothing, 32 frames: `pass=colour` to `pip32/`,
   the same with `light=right` to `pip32r/`, `pass=normal` to `norm32/`. Then `WALK_DIR=. python3 real.py` cleans the redrawn edge,
   lights him to suit each world (table `L`) and adds a contact shadow. `real.py sheet` makes a contact sheet first.
7. **Cut.** `python3 cut_real.py OUT.mp4`: a step is 16 frames, so 120 beats a minute, and it makes its own plain beat.

Run the two scenes with `xvfb-run -a godot --path . --rendering-driver opengl3 --rendering-method gl_compatibility
res://tools/world_walk/walk.tscn -- ...`. Cost: $0.53 for all sixteen, retries included.

## Gotchas
- **Use the open guide**: ground and a few low stones. Walls or trunks in the depth came out as fake roofs and bare poles.
- **A plain render of Pip as the reference** made every world the same cartoon. Give it that world's own still.
- **The still as the first frame** doesn't work: Kontext shifts him a little, and the background freezes.
- Someone else walking needs a depth video from their own walk clip. Not tried.
