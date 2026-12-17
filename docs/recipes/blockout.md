# Recipe: scene blockout (board sketch, Godot depth and edge images)

Draws a rough 3D blockout of a scene from its card on the Map planning board, so the painting run has a clean depth and edge guide that matches the map. If a dead end gains an exit on the board, the blockout gains an opening. Prototype from the Market square district (2026-12-12); nothing here is built ahead for later games.

## The pieces
- `tools/blockout/layout.js`: one file that turns a scene (kind, exits with compass angles, props text) into a **spec** (ground, paths, buildings, props, a fixed camera), and draws the spec as a sketch or depth view on a canvas. A copy is embedded in the board (Details panel, "Blockout sketch"; card thumbnails for scenes with no image yet; Export, "Scene specs" tab). Node: `node tools/blockout/layout.js scene.json > spec.json`.
- `tools/blockout/render.gd`: reads a spec (or the `{"specs": [...]}` export) and builds the same scene in Godot from boxes, cylinders and prisms, then renders `color.png`, `depth.png` (nearer is whiter, like the game's depth maps), `normal.png` and `id.png`. `--kenney` swaps stalls, trees and the fountain for the Kenney pieces in `assets/fancy_world`.
- `tools/blockout/edges.py`: makes `edges.png` (white lines on black) from id, normal and depth.
- `tools/blockout/market_square.input.json` and `.spec.json`: the sample, six exits.

## Props
Names go in the card's props text (`heap x2, house, pond`). A count is `x3` (max 12). Sizes in metres; footprints are w (x) by d (z).
| Prop | Shape and size |
|---|---|
| fountain / well | round basin 4.4 wide, 0.6 high, water, pillar 2.0 high (centre) |
| stall | counter 2.4x1.2x1.0, awning 2.8x2.0 at 2.1 m, two posts; faces the centre |
| tree | trunk 0.6 x 2.4, canopy about 3.4 wide x 2.4 high from 1.9 m |
| bush / barrel / crate / rock / lamp / sign / hut | as before (bush 1.8x0.9, barrel 0.9x0.95, crate 0.95 cube, rock 1.5x1.1x0.9, lamp 3.0 high, hut 3.2x3.0x2.2 + roof) |
| heap (also `pile`, `trash`) | three stacked round lumps, 5 to 6.4 wide, 2.6 high in all, plus two crates and a barrel; kept near the middle |
| house (`cottage`) | walls 4.4x3.8x2.8, gable roof 4.9x4.3, ridge 1.5 high, door 0.95x1.75 on the side facing the centre |
| fence | run 4.2 long: two rails (0.25 and 0.68 m up) and three posts 0.95 high, random angle |
| pond | flat: muddy bank ellipse 5.4x4.0, water 4.4x3.0 on top (about 0.1 m, so it shows in `edges.png`, hardly in depth) |
| log | box 2.8x0.6x0.55 lying down |
| mushroom | stalk 0.3 wide x 0.6, cap 1.1 wide x 0.35 |
| stump | cylinder 0.9 wide x 0.55 |

Plurals and a few alternative names work (`heaps`, `houses`, `ponds`, `trash heap`...). An unknown name is ignored; if a scene is crowded some props may not find a free spot (80 tries each).

**Building blocks.** `block WxDxH` (box), `cyl WxH` (cylinder, W is the **diameter**), `roof WxDxH` (gable, ridge along W). Optional `@x:z` places it (scene metres from the centre; north is -z) and `^y` lifts it, e.g. `block 3x2x1 @2:-1 ^0.5`. Without `@` it is dropped on a free spot. A **recipe** is a named group of blocks, passed in the input as `"custom": {"shed": "block 3x2.5x2; roof 3.6x3x1.2 ^2"}` and used as `shed x3`: inside a recipe `@x:z` is relative to the spot the recipe was placed on. A recipe with the name of a built-in prop replaces it. Blocks get the role `block` (roofs `roof`), so they show in the sketch and render with no change.

`render.gd` reads the spec camera (yaw, pitch, dist, fov, target, near, far; yaw 0 = camera south of the target, positive turns it toward the east, `pos = target + dist*(cos p sin yaw, sin p, cos p cos yaw)`, overhead keeps north at the top), so board presets wide, mid and low work; clip planes follow near and far. It draws any box, cylinder, ellipse or gable in the spec, so new props only need a colour in `PALETTE` (and `COLORS` in `layout.js`); no Godot code per prop.

## Run it (cloud or PC, no pod, no cost)
```
godot --headless --import --path .            # once per fresh clone
xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
  -s res://tools/blockout/render.gd -- tools/blockout/market_square.spec.json <out_dir> --size 1920x1080 [--kenney]
python3 tools/blockout/edges.py <out_dir>/sc_market_square
```
Needs a window, so xvfb and not `--headless`. About 3 s for one scene. Godot 4.7.2 from the godot-builds release (see `godot.md`).

## How the spec works
- World: x east, y up, z south (toward the camera); compass 0 = north = the top of the board. Exit angles come from the neighbour card's position on the board, or from the card side (`ea`/`eb`) when the link has one; an exit with no direction gets the emptiest free angle; exits closer than 24 degrees are pushed apart.
- Kind (auto, or chosen on the card): plaza (central, 3+ exits), junction (3+), lane (2), yard (0 to 1), clearing (no buildings). Props are a text box on the card (`fountain, stall x6, tree x3`); empty means the kind's default.
- Buildings ring the ground with a gap at every exit; the camera side (south) gets low fences so the view stays open.
- Layout is seeded from the scene id, so a scene keeps its look until its exits or props change.
- The JS sketch and the Godot render come from the same spec and the same camera maths. Checked 2026-12-12: board depth and Godot depth of the Market square differ by 0.4 grey levels on average.

## Gotchas
- Godot writes shader output as is: do not apply gamma to a depth shader's ALBEDO (the first try used `pow(v, 2.2)` and came out too dark).
- Two flat layers within about 0.03 m z-fight in the render (paving over paths showed as fan shapes in the edge image). Keep stacked flats at least 0.03 m apart.
- Coplanar tops z-fight too (2026-12-17): where two shapes share a top plane, drop the outer one by 1 cm.
- `CylinderMesh` is round only; ellipses are a cylinder scaled on z.
- Lanes running east to west are cramped in the fixed camera; a wide lane needs its own camera distance.
- A flat plaza reads as one smooth gradient in depth: paths and paving do not show in depth at all. They only show in `edges.png`. So any painting guide wants depth **and** edges.
- **Roads are raised 50 cm by default, 1 m for high and overhead shots, and meet on a raised round hub in the middle, with 10 cm kerbs (role `kerb`, sitting on the road top along its edge; 25 cm read as a painted feature, and full-height kerb boxes drew over buildings in the sketch) left out wherever they would cross another road** (2026-12-16; the user asked for more on high shots and for no dip where roads meet): flat paths (3 cm) never showed in depth. In a sketch camera's 14 to 110 m depth range a 20 cm rise is about 1 grey level (a third of the frame changed by 1, almost nothing by 2); 50 cm gives about 2, more once the depth range is tightened. The user saw 20 cm "working a bit" and asked for more, so 50 cm is the default. Tightening the shot's depth range to the scene (Fit in the board's depth plot or the editor) adds more contrast than raising further. Raised beats sunken: a sunken road's kerb would sit in front of Pip's feet in depth occlusion.

## Board sketch or Godot render?
Godot for the guide, the board sketch for the planning. Board sketch: instant, redraws as you drag links, but the depth is faked per face (close, not exact) and edges are only strokes. Godot: true per-pixel depth, normals and ids for exact edges, can use the Kenney models and later real heights and the walk area for occlusion, and takes 3 s. Both come from one spec, so there is no second source of truth.

## Painting test (run 2026-12-13, 13 shape-generation scenes)
Board TEST region (plain, structured with row/grid, fringe), `tools/blockout/shape_test/`: `make_inputs.py` (board doc -> specs, applies the board's `bo.cam.custom` camera, which `layout.js` itself ignores), `paint.py` (drives the pod's ComfyUI from the cloud: depth plus optional edges as two chained Union Pro 2.0 applies, 1344x768, 44 s a painting), `guide_variants.py`, two sheet scripts, `prompts.json`. `layout.js` now has the board's `row`/`grid ... step ... turn` repeat (the market-square spec is byte-identical). 49 paintings for about $0.47 on an RTX PRO 4000 Blackwell ($0.57/hr; the 4090 and 4500 had no stock). Sheets are in project files `shape-test/`.
- **Strength 0.4 with edges 0.4 is the sweet spot; 0.6 is a little stiff; 0.8 keeps the blockout look** (grey cylinders stay grey-brown drums, trees stay drums). Depth only at 0.4 drops the composition completely (orchard became a field view); depth only at 0.6 to 0.8 holds the layout but loses thin things. So always depth plus edges.
- **Softening the guide helps the painted look without losing layout**: depth blurred (r6) or edges blurred (r4) gave more organic trees and a convincing hollow-tree trunk; warping both with low-frequency noise made walls wobbly but dropped detail. Next test: blur on both, mixed with strength 0.5.
- **The ground disk shows**: kind `clearing` draws a round ground; FLUX paints it as an island, pond-water disc or a lawn patch. "Ground continues to the horizon" in the prompt barely helps. Fix next: render the ground bigger than the frame, or make it a plain plane.
- **Tree canopies are cylinders and read as drums** from above. Add a rounder canopy shape (or several overlapping cylinders) before expecting forest.
- **Prompt tricks work when the geometry is neutral**: upside-down room and impossible stairs came out right only with an explicit prompt (reversed gravity, Escher loops) at strength 0.4 to 0.5 and edges 0.3. Geometry alone can't express them.
- **Style**: Ghibli LoRA is needed (no LoRA: muddy and dark); a watercolour prompt kills the saturation.
- Pod notes: `rest` create fields are `image`, `gpu`, `disk`, `mounts` (not `imageName`); the watchdog on the volume had `max_hours` 1.0, raised to 1.5 with `killswitch.py set`; a `bash -c 'while pgrep -f ...'` chain matches itself and never starts.

## Multi-angle, street shot, Redux, negatives (run 2026-12-13, second round, about $0.20 on a 4090 at 24 s a painting)
Scripts: `tools/blockout/shape_test/make_views.py` (market square from 3 cameras, and a plaza plus a street built from `row ... turn 45` shapes with the camera at eye height in the street looking back, yaw 135 puts the camera north-east), `paint.py` (`ref` and `ref_strength` for Redux, `neg` and `cfg` for negatives). Sheets in project files `shape-test/` (6 to 8).
- **Same spec, new camera, same layout**: the spec's camera yaw, pitch and dist are all that change; exits, buildings and fountain stay put in all three views.
- **A low street camera works**: the plaza reads at the end of the street, and the painting matches the intent. A flat near/far range makes the street depth almost all white (near stuff); it still painted well, but tighten `far` for more depth contrast.
- **Redux (FLUX style reference) carries palette and architecture between views** (slate roofs, stone, the same fountain), but at `ref_strength` 0.7 it also copies the reference's composition: the street shot came out as the top-down plaza and ignored the guide. Use a lower strength (0.3 to 0.5) or `attn_bias` for cross-view use, and test. Models are not on the volume by default: install `Comfy-Org/sigclip_vision_384` (clip_vision) and the ungated mirror `Runware/FLUX.1-Redux-dev` (style_models) through the Manager API (comfyui.md item 8; `POST /v2/manager/queue/install_model`, then the queue starts itself, `GET` the status).
- **Negative prompts**: the workflow runs at CFG 1.0, where the negative text does nothing. At CFG 3 with a negative the street came out empty, but a plaza prompt that asked for a crowd still got people. Never mention people in the positive prompt, keep "no people", and add people in-engine; Pip comes from the rig.
- **One layout for every camera** (2026-12-13): the layout is seeded from the scene id, so a test that gives each view its own id gets a different layout per view. Build one spec and copy its boxes, changing only `camera` (`make_views.py`). Re-render only when the user re-rolls. Redux at `ref_strength` 0.4 kept the reference's roofs and stone and the guide's composition; a few small people still appeared in these paintings despite "no people".
- **Counts: not proven either way** (2026-12-13): the first multi-angle run used a different layout per view, so its "6 to 9 stalls" tells nothing. In the single-layout run (sheet 9) stalls looked about right by eye, but nobody counted. Large, regular shapes did hold their count (the 6x5 orchard grid came out as 6x5). Test small props by counting in the paintings (SAM against the blockout mask) before trusting or distrusting FLUX here.
- **Placement is random, not per sector**: stalls drop on random free spots (three landed in one sextant). Use a ring recipe to put one per sector when the count per sector matters.
- **The RunPod status line lags**: `spending $X/hr` can still show a stopped pod's rate for a minute or two; check `desiredStatus` is EXITED through GraphQL instead.
- **Close cameras at 3 to 4 m work** (2026-12-14, locked market square, sheet 11): camera on an exit path looking across (yaw = 180 - exit compass angle puts it on that exit), behind a stall, and down a side lane, all fov 60, near 0.5, depth blurred r4, edges 0.5, strength 0.45, Redux 0.4 from the front painting. Fountain, stalls, houses and the far lanes came out where the blockout put them. Close boxes that are not recognisable (a stall counter or crate filling the foreground) get repainted as something else (striped benches), and a camera right under an awning fills the frame: stand 5 m or more from the nearest prop.

## SAM 3 count and reroll, colour start image (2026-12-14, on the pod)
- **Colour start image** (`paint.py` job keys `init` = the view's `color.png`, `denoise`): the tree, barrels, crates and benches of the foreground kept their identity and place in all three close shots, which no-start-image paintings did not. At denoise 0.65 and 0.8 the result stays pale and blocky like the blockout render (flat lawn colours, white walls). Next: denoise 0.9 or a more painterly colour palette in `render.gd`'s `PALETTE`; the right setting is between 0.8 and 1.0, untested.
- **SAM 3 counting works on the pod** with no setup (the TBG SAM3 nodes are already on the volume): `tools/blockout/shape_test/sam_count.py <pod_url> specs.json cams.json <paint_dir> "market stall" stall` prints SAM pieces, blockout stalls, and how many projected blockout spots have a SAM mask. On the locked market square it agreed with counting by eye (front 5/6, right 5/6, left 6/6), unlike the colour test in `count_stalls.py`. Touching stalls merge into one SAM piece, so compare at the projected spots, not piece counts. It does not catch extra stalls the painter invented.
- **Reroll until it matches**: `reroll.py` paints seed after seed and stops at the first painting where every projected spot has a SAM mask. The front view went from 5/6 (seed 7 and 8) to 6/6 on seed 9: about 30 s a try plus SAM about 5 s.
- SAM text prompt "market stall" worked as is; an awning-colour prompt was not needed.

## Round three (2026-12-14, 36 paintings, about $0.43; sheets 15 and 16 in project files `shape-test/`)
- **Colour start at denoise 0.9 is the sweet spot for keeping what each object is** (tree stays a tree, barrels and benches in place). At 0.95 the identity is lost again (the striped banner came back where the tree was). With the tree named in the prompt, 0.9 held it on all four seeds tried; seed 10 came out washed out, so reroll on washed-out paintings. The look is paler and less Ghibli-rich than no start image.
- **The banner bug**: "stalls with red and white striped awnings" in the prompt moves the stripes onto the biggest boxy thing near the camera (the tree canopy). Name the near objects in the prompt ("a large leafy green tree in the left foreground") and put awning words later in the sentence.
- **A colour start image fights the prompt's world**: swamp, candy and metro prompts on the colour start came out as the same sunny daylight lawn. The same goes for night and snow (barely changed). Use no start image for other worlds, or recolour the start image to that world's palette; do weather with Godot's time of day or an edit pass.
- **Painterly palette** (saturation x1.9, contrast, warm tint, low-frequency noise, `denoise` 0.85) gave a vivid cartoon look and kept identities, with no cost in layout. Worth building into `render.gd`'s palette.
- **Bigger ground plane did nothing visible** in the close shots. **Seed spread** at 0.9 changed lighting and washout more than layout. **Refine to 1920x1088** (Lanczos upscale, `denoise` 0.4, same prompt, guides resized, about 56 s) kept the painting and added a little sharpness.
- **The same shapes carry other worlds** (no start image, strength 0.45, edges 0.5, Redux off): swamp on stilts, a haunted bayou, a candy kingdom and an abandoned overgrown cyberpunk city all came out with fountain, stalls, houses, tree and lanes where the blockout put them. Prompts that map each shape to the new world ("the stalls are rickety shacks with thatched roofs") worked best.
- **SAM counts are noisy across worlds**: "market stall" found 6/6 in the stall shot, 4/6 in the side shot and 2/6 in the exit-gap shot (stalls are far or hidden behind foreground boxes there); "hut" and "kiosk" matched buildings and gave false 6/6; "ice cream cart" found nothing. Check that a spot is visible (not behind a nearer box) before counting it, and tune the SAM word per world.

### Round four: masks, Kontext, extra guides, pan, battle (2026-12-14, 4090, about $0.60)
- **Exact masks from `id.png` work** (`masks4.py`: project a box centre, take the id colour there, mask that colour, grow 6 px; skip colours covering a huge area, which means the point hit the ground). But **inpainting with the blockout guides still on repaints the box**: the canopy box became a wooden crate/cabinet, and the barrel inpaint barely changed. Guides must be off or very weak inside the mask for a new shape to appear (not tried).
- **FLUX Kontext (`flux1-dev-kontext_fp8_scaled`, `ReferenceLatent`, no guides) is the winner for edits**: "turn the banner into a large leafy green tree" gave a real tree and kept the rest; "add snow" and "change to night, lamps lit" both worked on the whole plaza (the banner stays in the first two, so edit the banner first). 30 to 110 s each (model switch costs about 60 s).
- **Extra guides (grey shading, id image at 0.3) don't help**: the banner stayed a banner; grey and id together built a boxy stack of crates. Depth drift is no better (r 0.79 to 0.84, against 0.83 with depth and edges only). Drop them.
- **Naming the tree in the prompt without a start image** keeps the layout (depth r 0.83 to 0.90 on three views) but the tree is not clearly a tree.
- **Depth drift** (Depth Anything V2 Large on the painting vs blockout depth, `depth_drift.py`; Pearson r, 1 = same): no start 0.72 to 0.83; colour start 0.85 to 0.89; other world (swamp) 0.79; Kontext tree edit 0.74. The painting keeps the blockout's depth order well in every method that uses the guides.
- **Pan test (four 110 degree views from beside the fountain) fails**: the painter ignores the low eye-level blockout and paints a high overview with the Redux reference (from the high shot) in all four, so the four views don't join up (different stalls, different fountain size). The camera must not sit at the exact centre (inside the fountain basin: first try gave a useless depth map). Needs a reference from the same eye level, or no Redux; not tried.
- **Battle shot works**: a low camera at the plaza edge looking at the fountain gave a flat, empty cobbled foreground with the plaza behind; nothing stands in the foreground. Camera must be at least 3 m from boxes.
- Tools: `paint.py` now has `inpaint` (base, mask), `kontext` (base, prompt) and `extra` (more guides); `jobs4.py` builds the round-four jobs; `views_pan.py` builds the pan and battle specs.

### New shapes test (2026-12-14, 4090, about $0.15)
Board layout code of 2026-12-14 (`/mnt/project-files/planning-board/layout.js`; its `buildSpec` gives different boxes for the market square than the repo's `layout.js`, so keep locked specs). Lane with `stilt x14, bridge, bench x3, oak x2, shopfront, barn`, three cameras, soft guides 0.45/0.5, no start image, no Redux, objects named in the prompt. `render.gd` needed the `deck` colour (added).
- **oak**: reads as a round leafy oak in every view (only one of two placed). **bench**: reads as a wooden bench. **shopfront and barn**: read as timber cottages with red roofs, matching the ring of houses, not as a shop or a barn; naming them helps little. **stilt**: thin posts read as fence or hitching posts; on dry ground they are not stilts. **bridge**: the long plank reads as a raised plank or ramp; no bridge without water or a gap below it. Arch, pillar and lowwall were not in the scene.
- Depth match with the blockout: 0.80 (mid view) to 0.43 (low close view, the painting moved the houses).

### Barn and shopfront references, masked inpaint with weak guides (2026-12-14, 4090, about $0.20)
References painted by the same model (no guides, Ghibli LoRA): a red barn and a shopfront with striped awning and sign look right on their own.
- **Redux with a barn or shop reference (0.45) on the whole lane scene** turns the whole scene into that building: red barns everywhere, or shop awnings and signs on every house. Redux is global, so it cannot give one building a different identity. Use it for the look of a whole scene only.
- **Masked inpaint with guides at 0.15 / 0.1** (mask from `id.png`, house wall plus roof): the shopfront got a striped awning and a door (small, right idea); the barn became a domed stone tower (the blockout shape does not suit it). The same setting on the tree gave a stump with no crown. Inpainting only follows the mask's outline, so the blockout block must already be the right shape for the new object.
- Conclusion so far: give the object a blockout shape that suggests it (barn: wide, tall gable, big door box; shopfront: awning box and sign box on the front), and name it in the prompt. References and inpaint do not fix a wrong shape.

### Base-model bake-off: FLUX.1 dev vs Qwen-Image 20B (2026-12-14, 4090)
Same locked market square (three angles and three close crops), same prompt and seed, soft guides, no start image, no Redux. Qwen-Image fp8 + Lightning 8-step + InstantX Union (depth then edges chained, `paint_bake.py`), Ghiblioror LoRA (0.8; the Civitai download needs a login, so the file came from the user). Numbers: Depth Anything V2 on the painting against the blockout depth (Pearson r, 1 = same).
- **Verdict: FLUX stays the baseline. Qwen rejected for blockout adherence.** The user's call after the sheets: "No blockout adherence".
- **Qwen has one narrow control window.** Strength 0.6 to 1.0: r 0.87 to 0.97 (well aligned) but the painting is a flat, colourised copy of the blockout, blockout colours leaking through, no Ghibli look, also at 0.45. Strength 0.3: clean Ghibli-looking painting but r only 0.23 to 0.66 (tree and fountain move, camera zooms; stall counts loose). Below 0.3 it ignores the layout. There is no setting that is both painterly and aligned. LoRA weight changed the look much less than strength did.
- **FLUX (0.45 depth and 0.5 edges, end 0.6)**: r 0.58 to 0.92 across the six views (0.76 to 0.85 on the close crops), a painterly look, and the object positions agree less between views than we'd like. FLUX at 0.8 aligns better (0.80 to 0.96) but looks like the blockout.
- **Speed**: Qwen about 15 s a picture at 1344x768 (8 steps); FLUX about 26 s. 1920x1088 Qwen fits a 24 GB 4090 (196 s with first load).
- **Pod lessons**: the network volume still enforced about 81 GB after being grown to 100 GB in RunPod, with and without a pod restart, so a full download stalls silently (about 0.4 GB for the Z-Image control patch) and ComfyUI fails at SaveImage; the user says it should apply without a restart, so check again before relying on it. Manager downloads can leave one queue item stuck; `install_models.py` (new) queues them, `POST /api/v2/manager/queue/start` with a body starts the queue. Qwen needed about 34 GB, Z-Image about 27 GB. JupyterLab's contents API can delete files and upload in chunks (`chunk` field, base64) when there is no shell.
- **Z-Image Turbo (6B, 8 steps) + Fun Union 2.1 + Ghibli LoRA** (`paint_bake.py`, strength 0.65/0.9, end 0.6/1.0, about 15 s a picture, 12 GB model plus 6.7 GB control patch): depth match r 0.58 to 0.87 on the six views (0.77 to 0.96 across the sweep) so it follows the blockout about as well as FLUX, but the look is dark, muddy and brownish (not Ghibli-bright), and it painted people into the plaza (no-people prompt, no negative at cfg 1). The user judged by sheet; FLUX is the better painter.
- **Final: FLUX.1 dev + Ghibli-Art LoRA + Union Pro 2.0 stays the baseline.** Qwen rejected (no blockout adherence), Z-Image rejected (muddy look, people). Qwen's weights were deleted from the volume (about 35 GB); Z-Image's stay for now. Sheets: `shape-test/25` to `29`.
- **Road surface patterns are colour only** (2026-12-16): the board sketch and render.gd's color.png draw cobbles (lantern), flagstones (garden), planks (bayou) or pebbles (drowned) on the tops of `path` and `paving`; set `roadPattern` in a spec to override. Depth, normal and id passes stay plain: a 3 cm dip is about a fifth of a grey level over a 20 to 60 m range, so patterns can only reach the painting through the colour start image and the prompt. The pattern fades with on-screen size (full at 8 px a row, gone at 2 px) rather than stopping: a hard cut-off read as a change of road material. Untested in a paint run.

## Occluder flag (2026-12-15, from the Pond Square pilot)
The 3D editor's Export JSON gives every box `occluder` (true when it can hide Pip). Default by role: anything standing, not a flat ground layer (outer, ground, paving, path, water, bank) and at least 0.35 m tall; the same rule the walk area uses to keep Pip off it. The "occluder" checkbox in the inspector (Identity and tags) overrides it either way (`occ` true or false on the box); the old `occluder` tag still forces it on.

