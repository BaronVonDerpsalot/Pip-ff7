# Recipe: repainting a Meshy NPC's texture with FLUX (2026-12-14)

Gives a 3D creature the painted Ghibli look by painting it from several sides and baking the paintings back onto its own texture. Mesh, rig and UVs are untouched: only the base colour PNG changes, so the result drops into any scene as a skin. First done for Fitchwell, the general and the foreman; see `scenes/npc_repaint_test.tscn` (debug menu, Scenes).

## Steps (tools in `tools/npc_repaint/`)
1. **Render the sides.** `godot --path <tiny empty project> --rendering-method gl_compatibility -s render_views.gd -- <model.glb> <dir>` (under `xvfb-run`). Default views: yaw 0/60/120/180/240/300 at 12° pitch plus the front from 60° above. Per view it writes a lit colour render, an exact depth guide, and a texel map (which UV each pixel shows, and how squarely it faces the camera). Runs in a cloud thread in seconds; no import of the game needed.
2. **Guides.** `guides.py <dir>` stretches depth to the model's range and makes edges from colour plus depth.
3. **Paint** on the RunPod pod (`comfyui.md`): `paint_views.py <pod_url> <npc> <dir> <out>`. FLUX dev + Ghibli Art + Union Pro 2.0 depth and edges at the user's per-character strength (0.5, or 0.8 for the foreman), end 0.8, 1024². The front is painted first; the other sides get its look through FLUX Redux at 0.6 so the colours agree. Role caption per character as in `painting-from-blockout.md`. 21 paintings took about 17 minutes on an RTX PRO 4500 (about $0.25).
4. **Bake.** `bake.py <dir> <out> <original_base.png> <repaint.png>` puts each painted pixel on its texel, weighted by facing to the 4th power, skipping a few pixels inside the outline; texels no view saw are push-pull filled from painted neighbours.
5. Preview without the game: `render_views.gd ... --skin <repaint.png> --color-only --size 512`.

## Gotchas
- **A Compatibility SubViewport writes unshaded colour with no sRGB step** (2026-12-14): undoing sRGB in the shader scrambled the texel map. Write the bytes straight out.
- **FLUX paints a face on the back of the head** in "back view" (2026-12-14): the ferret's back views had eyes on the back of the head. Say "seen from behind, showing the back of the head, the face is hidden, no face, no eyes" for every back and back three-quarter view.
- **Guided 0.5 still invents colours** (2026-12-14): the general's armour came out with a teal tunic and the foreman's cap went from pink to mauve; Redux keeps the sides agreeing with the front but not with the Meshy texture. Small, thin bits (the ferret's black tail tip) can wash out to grey where sides disagree.

## Verdict and open questions (2026-12-14)
The user played the test scene: "the jury is out". The textures don't map perfectly, and it isn't clear that better paint with janky mapping beats the original Meshy textures. Nothing in the game uses the repaints yet; the originals stay the default.
- **Mapping.** The likely cause: guided paintings at 0.5 drift a few pixels from the render (depth and edges hold the silhouette, not every detail), so details land slightly off on the mesh, and sides that disagree blur together where they overlap. Things to try: img2img from the render at 0.6 to 0.7 with the same guides (stays pixel-aligned and keeps true colours), guide end 1.0, a sharper facing weight so one side wins each texel, and checking drift per view before baking.
- **Colour drift.** The general's tunic went teal and the foreman's cap mauve; the ferret's tail tip went grey.
- **Keep or not, per character.** Undecided for all three; the user is still not sold on the general (rerolls wanted).

## img2img from the render (2026-12-14, second round)
`paint_views.py --denoise 0.65 --end 1.0 --strength 0.6` paints each side img2img from its own render (guides to the end, no Redux). Result: colours stay the Meshy colours (the general's armour stays grey-steel, the foreman's cap stays pink, the ferret's tail tip stays black) and details land where they belong, so the mapping jury worry mostly goes away. Cost of the three: 21 paintings, about 10 minutes of RTX PRO 4500 (about $0.20 incl. the model load). Bake with `bake.py ... --power 8 --erode 9` so one side wins each texel. Files are `repaint/<id>_repaint_i2i.png`; the test scene shows these in the top row, and the first-round files stay beside them.
- Look: gentler and truer than round one, but also closer to "the original, smoothed": less Ghibli push. Raise `--denoise` toward 0.75 for more paint at the cost of some drift.
- **`render_views.gd` on Godot 4.7.2**: `global_transform` of a mesh is empty before the viewport is in the tree and the framing only works with the mesh-local box (now used); pass an absolute out dir, since a relative one lands inside the `--path` project.

## Close-up tiles (2026-12-14, third round, foreman only)
`paint_tiles.py` paints 2048 px sides in overlapping 1280 px tiles (about $0.40 for one character) and `bake.py` into a 2048 texture. Only slightly crisper than round two: the Meshy texture is 1024 px and FLUX re-softens it, so a bake can't recover detail. The user's verdict: **keep the Meshy originals** (2026-12-15). Next ideas, in order: Godot shading and ramp toggles, normal flattening, UV-space texture upscale and painterly filter, then Meshy from a painted concept.

## Cel concepts to 3D: the route that worked (2026-12-15, 132 credits for the first four characters)
Repainting textures failed (soft, mottled); regenerating the model from a flat concept worked far better. Steps with the Meshy connector: render the character's front (`render_views.gd`, `--color-only`), `image_to_image` (`nano-banana-2-lite`, 3 credits) with a prompt for **flat 2D cel shading, thick ink outlines, no gradients, no highlights, no lighting** (the input picture is what carries the look: Meshy bakes whatever shading the picture has), eight concepts per character, pick, then `image_to_3d` `meshy-t2.5` t-pose 15000 faces, texture `meshy-n1`, then `check_rigging` and `rig_model` mixamo, then `slim_meshy_glb.py`. Hand-drawn zig-zag fur strokes in the concept (the 1990s cel prompt) become real texture and give volume without the waxy look. The user also ran the general's concept through Gemini's nano banana ("darker and more menacing, keeping the flat illustrative art style") which beat the Meshy redraws. Tiny eyes in shadow turn into a black mask in 3D. Compare scene: `scenes/creature_lineup_cel.tscn`. Picks: general dark n1, Fitchwell f3, squirrel B n1; the squirrel's cel concept was the 1990s-cel one. Files are not in clips yet: shared clips retarget onto them through KitCreature.

## On Colab, in place of the pod (2026-12-31, THE-431: packed for Tad, not yet run)
`colab_jobs.py <npc> <views_dir> <out>` replaces step 3 when there is no RunPod. It packs the graphs, model list and pictures for `tools/colab/bake3d/run_jobs.py`, both Ghibli LoRAs at 0.6. For Tad:
```
xvfb-run -a -s "-screen 0 1280x1280x24" ../godot/godot --path <empty project> --rendering-method gl_compatibility --rendering-driver opengl3 -s $PWD/tools/npc_repaint/render_views.gd -- $PWD/assets/creatures/tad/tad_live.glb /tmp/tad
python3 tools/npc_repaint/guides.py /tmp/tad          # needs opencv-python-headless
python3 tools/npc_repaint/colab_jobs.py tad /tmp/tad /tmp/tadjob
```
Then `colab new` with an L4, upload everything in `/tmp/tadjob`, `comfy_up.py` and `cpu_linalg_fallback.py` to `content/`, and `exec` `run_jobs.py`. The pictures land in `/content/ComfyUI/output/`. The `_d65` and `_d80` ones can be baked; the `_free_` ones only show whether the shape is what's in the way.
