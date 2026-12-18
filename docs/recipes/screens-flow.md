# Recipe: screens from Google Flow

Since 2026-12-08 stills are painted on ComfyUI, not in Flow (DECISIONS: modern Ghibli, FLUX.1-dev with the Ghibli Art LoRA, held to a depth map): `comfyui.md`, "Painting a screen on RunPod". The Flow parts below ("Accounts", "Style block", "A still screen" steps 1 to 3, "Collecting from Flow") are the old route, kept for Flow video loops; "Building a screen in Godot" applies to every screen.

## Accounts
Image generation is free but rate-capped per account, so work is spread across five, known by suffix: hsd, m35, wgv6, wgv7, wgv8. Each has its own Flow project. Which address each suffix is: `../kept-assets/flow-accounts.md` (outside git, since the repo is public).

Before generating, confirm the active account by clicking the username at the top right of Flow. Never trust the user number in the URL. If you can't confirm it, stop and ask the user.

## Style block
Use the user's prompt shape, word for word apart from the scene in the middle, and attach the style montage as a reference:

> In the style of Hayao Miyazaki, but slightly more subdued colours, I'd like high angle overhead image with ray tracing and reflections of a marsh land path, seen from a raised viewpoint about as high as a two-storey house, looking down at the path at about 45 degrees, close enough that the path is wide and fills the lower half of the picture. **[The scene: where the path runs, what's in it, what it passes.]** Only a thin band of distant marsh and sky along the top. Soft, muted greens and browns. There should be a few very small red and white mushrooms along the path, there should be the occasional puddle. Sunset lighting

- **Reference:** attach `kept-assets/look-reference/flow_style_montage.jpg` (outside git; the user drags it in, since agents can't upload).
- **Say "image with ray tracing and reflections", not "photo"** (2026-11-19, supersedes 2026-11-13): "photo" sometimes pushes the result too photorealistic. "With ray tracing and reflections" is still the look the user is after (`kept-assets/style-tests/reeds_bridge_stream_raytraced.jpg`). The montage keeps it painted.
- More looks to aim for, for later screens with people: `kept-assets/look-reference/village_market_squirrels_1.jpg` and `_2.jpg`. Marsh screens still have no characters in them.
- **The camera sentence is fixed** (2026-11-19): "seen from a raised viewpoint about as high as a two-storey house, looking down at the path at about 45 degrees, close enough that the path is wide and fills the lower half of the picture", plus "only a thin band of distant marsh and sky along the top". Without it Flow drifts to ground level; "seen from high above" swung between ground level and a drone shot with a tiny path. With it, 3 of 3 test screens matched the marsh's raised three-quarter view. Keep words like "towering" out of the scene: they pull the camera down.
- **Name the path's route** (bottom left corner to top right, and so on) so exits line up between screens, and leave open ground where characters will stand.
- **Keep the artist's name in** (2026-11-13): without it the style drifts.
- The screens to match are the three accepted ones in `assets/screens/` (marsh, boardwalk, stream). Pip on them looks right: the brightest thing on screen, at a size that fits the path. To judge a new screen with Pip in front, use the style bench in `tools/style_test/`; to compare many styles side by side, the style browser (`style-browser.md`).
- Check each result for stray people (the montage has some) and lettering on signs. If they keep turning up, add "no people, no writing" and see whether the style holds.

## A still screen
1. Generate the painting at 16:9 from the style block, with no characters in it. The block's fixed camera sentence is what sets the camera.
2. Check the camera steepness against the screens already accepted. Pip is drawn from one fixed camera angle (22 degrees, live 3D or sprites), so screens must roughly agree.
3. The user picks. Download at 1K (original size); 2K is an upscale.
4. Layer anything that should pass in front of a character in Affinity (`screens-layering.md`).
   To make a still screen move without a video, see `screens-shader-motion.md`. To animate only one part (a fountain) over the sharp painting, from a Flow clip or with no Flow, see `motion-overlay.md`.
5. Mark where characters can walk and where the exits are. See "Building a screen in Godot" below.

## Building a screen in Godot
A screen is a flat picture (see DECISIONS, 2026-11-13). Copy `scenes/screens/marsh.tscn` as the template.
1. Put the painting in `assets/screens/<name>/` and set it as the `Background` texture (not centered, at 0,0).
2. Hide Pip behind things with `/occlusion <name>` (`screens-layering.md`, "Depth occlusion"): a depth map plus automatic shapes from SAM 3, and a first-guess walk area. Draw shapes in Affinity (`/layering`) only where that fails: each shape hides him only when he's behind it, and "Over..." layers always do. On an animated screen, add the `Loop` node first ("An animated screen" below). The older scripted route is "Cut-outs" below.
3. Draw the walk area by editing the `WalkArea` polygon's points in the 2D editor. Press F in game to see it.
4. Set the two depth numbers on the screen root: `far_y`/`far_height` and `near_y`/`near_height` are where Pip's feet are and how tall he should be there, in pixels. Judge by eye against something in the painting, like the path's width.
5. Pip's shadow and light (DECISIONS, 2026-11-20). On the screen root, set `shadow_dir` to where his head's shadow falls from his feet, per unit of his height, away from the painting's sun (the stream's is `(-0.35, 0.3)`, toward the viewer and a little left), and `depth_map` to the painting's depth map (`assets/screens/<name>/<name>_depth.png`, made by `/occlusion` on ComfyUI; `tools/depth/depth.py` is the offline fallback; see "Depth occlusion" in `screens-layering.md`), which the shadow bends over. `shadow_strength` (0.7) sets how dark it is. The shadow (`scripts/pip_shadow.gd`) is his own frame, blurred by `blur` (5 px) in `pip_shadow.gdshader`, and it fades out over the water masks of a shader-motion screen; puddles not in a mask still take it. His light tint needs nothing: it's made from the `Background` at load. His reflection needs nothing either: on a shader-motion screen `scripts/pip_reflection.gd` draws his flipped frame into the `Loop`'s viewport inside its water masks (so reeds and hide-Pip shapes stay in front), rippling with the water and wavering on its own, and starts a ring at his feet when he steps into water. Tune it on `pip_reflection.gdshader` (`strength` 0.85, `darken`, `tint`, `waver` 2.5 px, `fade_heights`).
6. Place `Pip` where he enters.
6a. A villager (the mole, M5): instance `scenes/mole.tscn` under `World` with his feet in the walk area. He is sized by the same depth numbers (`height_factor` 1.25 on `scripts/villager.gd`), takes the same light, shadow and reflection, and turns to face Pip. To hide him behind reeds and posts, add a `Sprite2D` with `scripts/depth_occluder.gd` under `Overhead` with `target` set to him and his frame (`frame_half_width` 200, `frame_above_feet` 345); it needs the screen's `depth_map`. Hide-Pip shapes (`Occ_` and `Auto_`) act only for Pip and draw only inside his frame, so a villager is touched only where he overlaps Pip. He is drawn live in 3D from `live_model` (`assets/mole/live3d/mole_live.glb`, `pip-blender.md`, "Other characters"); his sprite sheets in `assets/mole/` are the fallback when `live_model` is cleared, rebuilt with `BuildPipFrames.build_mole()`. He blocks Pip (`block_radius`, in Pip-heights) and talks when Pip is within `talk_range` and presses `talk` (pad A, E, Space or Enter): `conversation` names a block in `lines/slice.txt`, whose top explains the format. The box (`scripts/dialogue_box.gd`) goes along the top when the villager stands in the lower half of the screen. Both export presets include `lines/*.txt`; a new kind of non-resource file needs adding there too.
6b. A hypnotised villager (M6): tick `hypnotised` on him, point `guards` at the `ScreenExit` he stands in front of (it stays shut until he wakes), and set `aside_at` to where he walks once awake, off the path so he doesn't block it. Pip's fart (`fart`: pad X, Q) within `fart_range` wakes him: his `wake_<dir>` sheet if he has one (a hop until then), `conversation_waking`, then the walk aside and the exit opens; after that he talks with `conversation_awake`. He stays awake for the rest of the run. While he stares (`stare`) his live model has swirls in its eyes (`live_eyes`, see `pip-blender.md`), which pop away as he wakes, and his idle plays slowed and swaying (a `hypnotised_<dir>` or `wake_<dir>` sheet, if he ever has one, plays instead).
7. Exits: under `Exits`, add a `Polygon2D` with `scripts/screen_exit.gd` over each end of the walk area where the path leaves the picture, and set `to_screen` and `to_entry`. Under `Entries`, add a `Marker2D` with `scripts/screen_entry.gd` for each way in, named to match an exit's `to_entry`, inside the walk area and clear of every exit, with `facing` set to the way he walks in. F shows exits in blue. The fade itself is the `ScreenChanger` autoload (`scripts/screen_changer.gd`). The three marsh screens chain marsh → boardwalk → stream; the marsh's near end and the stream's far end have no exit yet.

## A wide or tall screen
Proven on `marsh_wide` (3840x1080, DECISIONS 2026-11-28); the bulk run painted about 32 wide and 6 tall (DECISIONS 2026-12-09). Which screens go wide is decided screen by screen (`docs/story/wide-and-branching.md`); the three slice screens stay 16:9.

**Pick the paint route**
- **Up to about 2.5:1: paint it wide in one pass** (W1). Use `bulk_paint.py --only <id> --wide 2304x1008` (`comfyui.md`, "Driving RunPod from the cloud", step 4). It adds the wide sentence to the prompt, stretches the generic depth ramp sideways (it only changes top to bottom, so that's free), and scales the result to 1080 high. Stay under about 2 MP, because FLUX-dev starts repeating huts and trees above that.
- **3:1 and wider: paint the middle 16:9, then outpaint** (W2) with `tools/wide/comfy_outpaint.js`: Flux Fill, two steps each side of 480 px, each seeing 960 px of what's already there, stitched with a blend so the seam doesn't show. Its prompt is the marsh's, so edit `PROMPT` for another place. About 45 minutes on a T4 for four steps.
- **Tall: only where the thing rises towards the camera** (a hillside, a tree, a tower). Flat ground at 45 degrees recedes and shrinks towards the top, and Pip would have to shrink with it. Paint 1920 wide and as tall as needed (`bulk_paint` crops to 2700), held to a block-out depth from `tools/screens/tall_depth.py`, not the ground ramp.
- Check the result by eye before anything else: repeated objects, a drifting horizon, a seam, small people. Reroll with another seed rather than patching.

**Build it** (the same steps as "Building a screen in Godot", with these differences)
1. The painting must be at least 1920x1080 and 1080 high if wide, 1920 wide if tall. `scripts/screen.gd` does the rest: a painting bigger than the view gets a `Camera2D` that follows Pip's middle (dead zone 0.12, smoothing 4: the `camera_dead_zone` and `camera_smoothing` exports) and stops at the painting's edges (`limit_left`, `limit_top`, `limit_right`, `limit_bottom` are 0 and the painting's size). Nothing to add to the scene: the camera is made when the screen loads, so don't put a Camera2D in the `.tscn`.
2. Make the depth map at the painting's own size, not 1920x1080 (`/occlusion <name>`). Masks, `Auto_` shapes, the walk area, exits and entries are all in painting pixels, so a wide screen's right exit sits at x = 3800 or so, not 1900.
3. `far_y`, `far_height`, `near_y` and `near_height` are in painting pixels too. On a wide screen they work as on a normal one; on a tall one the near end is far down the painting.
4. Turn the route: a pan earns its place when Pip walks across the screen, left to right, so give a wide screen a left and a right exit, and move the neighbouring screens' exits to match. An exit on the painting's edge works because the camera stops there, so the edge is on screen when he reaches it.
5. Tune `camera_elevation` as on any screen. Run it with F6, walk end to end, and watch the camera at both edges and at the corners of the walk area.

**What code already follows the painting's size:** the camera, `depth_occluder.gd`, `screen_fx.gd` (time of day, clouds, mood), `pip_reflection.gd` and `ambient_particles.gd` all read `Screen.painting_size()`.
**What still assumes the view** (checked in code on 2026-12-17, not yet by eye on a tall screen): the first-visit box (`screen.gd`) and the villager's (`villager.gd`) choose top or bottom by `global_position.y` against 540. On a wide screen that's right, since height is still 1080. On a tall screen it compares world y, not view y, so a box may land on Pip: check one. Anything new that places something "on screen" must use the camera, not `VIEW`.

## Cut-outs
`tools/cutout.gd` cuts a foreground piece straight out of the painting: it finds the ink lines inside a rough outline, bridges small gaps, fills enclosed shapes (leaves, reed heads) and keeps the painting's own colours. Because the colours are the painting's, a cut-out is invisible until Pip walks behind it, so rough edges don't show.
1. The user marks what should hide Pip on a screenshot (blue pen works).
2. Run `Cutout.cut(painting, outline, options)` from `execute_script` for each piece and save the PNG to `assets/screens/<name>/`. Useful options: `keep = "tall"` drops flat ground lines, `keep = "top"` keeps only shapes hanging from the outline's top edge (canopies), and `source_alpha` starts from an existing mask instead of finding ink.
3. Play it, look for lines that cross Pip where they shouldn't, and erase them.
4. Works because Flow screens are ink outlines over watercolour. A soft painted shape with no outline won't cut cleanly.

When a person would rather select the pieces by hand in Affinity, use `screens-layering.md` (the `/layering` skill): they draw the layers, press a button, and the agent brings them into the scene.

Godot-side gotchas (stale imports and so on) are in `godot.md`.

## An animated screen
Proven on the marsh and the lily pond, 2026-11-19 (M4). Flow's video models change often, so check the model picker rather than trusting a name written here. Cowork's part ends at `preprocessing/<name>/`; masking and putting the loop in the game are Code's (`screens-layering.md`).

1. **Start from the picked still**, the one the user moved into Flow's "For video" folder.
2. **Flow, Video, "Frames" mode**: the same still as Start and End (pick it from the library; nothing needs uploading), 16:9, 720p, length 3 seconds, **x2**, and the loop prompt below. x2 makes the two clips in one submit (2 × 9 credits). On 2026-11-19 the picker said Omni 1.2 Flash.

   > Cinemagraph: a locked-off, perfectly still shot of this painting where almost nothing moves. Only quiet ambient life: **[2–4 light, water and breeze details for this screen, e.g. warm sunlight shimmering softly on the water, faint ripples spreading under the lily pads, the reflections wavering slightly, the tips of the reeds barely swaying in a light breeze, a few specks of pollen drifting through the low sunbeams]**. The path, ground, trees, sky and every outline stay exactly where they are. No camera movement, no zoom, no new objects or creatures, no gusts. Seamless loop.
3. **Title the clips** `<name>_loop_a` and `_b` and download both at 720p (original size), plus the still at 1K.
4. **Join and colour-lock them here, not in Flow** (Scene mode dropped): `python3 tools/flow/flow_loop_colourlock.py <a.mp4> <b.mp4> <still.jpg> <out.ogv>` (run from the repo; it needs `ffmpeg` on the PATH) concatenates a then b, scales to 1920x1080, drops the audio, locks each frame's coarse colour (a 96x54 grid) to the still, and encodes Theora `.ogv` (Godot plays nothing else). Don't crossfade: the marsh clips looped cleanly as they were.
5. **Save to `preprocessing/<name>/`**: `<name>_bg.jpg` and `<name>_loop.ogv`. The raw clips go to `kept-assets/screen-video/`. Only Code moves anything into the repo (`.ogv` under Git LFS).

## Collecting from Flow
The user sorts picks into two Flow library folders in the project: **Game images** (stills) and **For video** (stills to animate). Cowork then:
1. Downloads each still at 1K (original size). Chrome's download location is `Pip FF7\preprocessing\_inbox\` (never import from there: `delivery.md`, "Downloads"), with "Ask where to save" off: the Chrome extension can't drive a Save As window, and desktop control can only look at Chrome, not type in it. Flow adds a short hash to each name (`reedbed_v3_4ae1dc7b.jpg`).
2. Sorts each file into `preprocessing/<name>/<name>_bg.jpg`, using the Flow title without the hash or any `_vN` round suffix.
3. For each For video still, runs "An animated screen" above.

Gotchas
- **Judge the loop by eye, not by numbers** (2026-11-19): measured frame to frame, the marsh clip's join and loop point looked like jumps, so a crossfade was added. Watched, the uncut clip loops cleanly and the crossfade wasn't needed. When a loop is in question, watch it wrap before changing it.
- **Video eats the credits** (2026-11-19): each account gets 50 free credits a day and a video costs 9, so about five clips per account per day; stills are cheap by comparison. A pooled 1000-credit top-up comes every so often (next around 21 Nov). When a batch is big, plan which account does what, and save big video runs for after a top-up.
- **Ask for light, not events** (2026-11-19): with `subtle looping animation, seamless, no camera movement`, Omni spent the motion on one thing flying across the pond. The cinemagraph prompt spreads it over shimmer, reflections and swaying reeds instead, which reads as alive rather than busy. A stronger version (sweeping sunbeams, cloud shadows, waves through the grass) doubled the movement but added sunbeams over open ground that a drawn mask would cut off, so the gentler one was kept. Keep creatures out of stills meant for video: Omni animates them across the frame.
- **Generating in Flow** (2026-11-19): stills cost 0 credits on Nano Banana 2.1, High, x1. Attach the style reference by searching the asset picker for "style" and choosing Add to prompt; it clears after every submit. The X in the prompt box clears the prompt and its references; close the settings popup with Escape instead. Retitle each image by clicking its title in the image view.
- **"Not enough credits" after a submit** (2026-11-20): with x2 at 19 credits, the clips generated and then a "not enough credits" popup appeared, because the 1 credit left can't cover another run. Check the grid for the new clips before assuming the run failed. When regenerating a clip, rename the old one in Flow (`_old`) first, so the titles don't clash.
- **Each clip drifts in colour** (2026-11-20): over its 3 s a Flow clip slowly shifts its overall tint, so the picture snapped every 3 s at the join and the wrap (about 20x a normal frame step). Locking each frame's coarse colour to the still cut the jump by about three quarters and keeps fine motion (shimmer, ripples, reeds); a 96x54 grid beat 48x27 by eye. It also makes the clip match the painting where Code masks it. When a loop jumps every few seconds, check the colour lock ran before regenerating.
- **The video redraws everything, not just what moves** (2026-11-19): it comes back at 720p with every ink line slightly re-rendered (the colours stay true). So the game plays the masked clip, where everything that doesn't move stays at the painting's own sharpness (DECISIONS, 2026-11-19).
- **Some movement sits on the ground, some in front of Pip** (2026-11-19): on the marsh the fronds and bulrushes should cover Pip, and the puddle glints should go under him. Don't make a mask for what covers him: layer the screen in Affinity like a still one (`screens-layering.md`); the sent shapes draw the video's pixels over him.
- **PyAV reads `.ogv` frames on this PC** (2026-11-19, M4): there's no ffmpeg on the PATH, but `import av` (PyAV 18) decoded the marsh loop frame by frame for the motion check. When you need a video's frames in Python, try `av.open(path).decode(video=0)`.
- **A shape in front of Pip at the bottom of the screen can be behind him further up** (2026-11-19): one front mask drawn over Pip always made the marsh's far bank cover his face while he stood in front of it. When a shape should hide Pip only once he has walked past it, it needs the bottom-edge rule (`screens-layering.md`), not a mask.

## Gotchas
- Flow paints every scene in its own perspective. Asking for a flat top-down view doesn't work; judge steepness across screens instead.
- Don't use Pip's sheet as a style reference: it makes every character look like Pip, and childish. Describe the rendering style in words and ask for grounded proportions.
- Agents can't upload files into Flow (the Chrome file upload fails). The user drags references in by hand. Don't retry in a loop.
- References and prompt text clear after every submit, so re-attach each run. Check the mode chip says Image before submitting.
- The grid reshuffles. Identify images by title, never by position. Titles are editable and a good place for scores.
- Downloads are JPEG named after the image title, plus a short hash Flow adds (see "Collecting from Flow").
- Images kept in Drive can't be seen by the planning room. Attach them in the chat.
- **Check what's actually covering Pip** (2026-11-13, M1): a "reed blade across his belly" turned out to be faint grey wash in the old cut-out, not a reed. When judging whether Pip passes behind something, make sure the overlap is the object itself: compare with the cut-out hidden, or look at the cut-out on a bright background.
- **A sharp corner in a walk area snags Pip** (2026-11-20, M4): Pip slides along an edge one axis at a time, so on the boardwalk the corner at (1335, 303) stopped him walking straight up until he stepped right. When drawing a walk area, keep corners that point into the path shallow.
