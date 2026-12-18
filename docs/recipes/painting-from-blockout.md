# Recipe: paint a scene from a blockout (best known settings)

The short version of the painting tests of 2026-12-13 and 2026-12-14. The full evidence, scripts and sheets are in `recipes/blockout.md` ("Painting test" and the rounds under it) and `tools/blockout/shape_test/`. Start here, go there for why. Rule of thumb from `CLAUDE.md`: Sonnet runs this; Opus only if the user asks for a redesign.

## The setup that works
- Model: FLUX.1 dev + Ghibli LoRA, 1344x768, about 24 s a painting on a 4090. No LoRA is muddy; "watercolour" kills the colour.
- Guides: depth **and** edges, as two chained Union Pro 2.0 applies, strength 0.4 to 0.45 each (0.6 is stiff, 0.8 keeps the blockout look). Depth alone drops the composition. Blurring the depth (radius 4 to 6) gives more organic trees.
- One layout for every camera: build one spec and change only `camera`. Never give each view its own scene id.
- Camera: at least 3 to 5 m from the nearest prop, not at the exact centre of a fountain, a low street camera is fine. A close box that isn't recognisable gets repainted as something else.
- People: never in the positive prompt; add them in the engine. Pip comes from the rig.

## Keeping what each object is
- Colour start image (`init` = the view's `color.png`) at denoise 0.9 keeps trees, barrels and benches in place. 0.95 loses it, 0.65 to 0.8 stays pale. It fights other worlds (swamp, snow, night stay sunny): use no start image for those.
- Name the near objects in the prompt, awning words last, or the stripes jump onto the biggest box (the tree canopy).
- Redux (style reference) is global: 0.3 to 0.5 carries palette and architecture between views; higher copies the reference's composition. It can't give one building its own identity.
- Count check: SAM 3 on the pod (`sam_count.py`), then `reroll.py` until every projected spot has a mask. Compare at projected spots, not piece counts.

## Editing a finished painting
- FLUX Kontext (`flux1-dev-kontext_fp8_scaled`, no guides) is the tool for edits: banner to tree, snow, night with lamps all worked. Edit the object first, the weather after.
- Inpainting with the blockout guides on repaints the box as a box; with guides at 0.15 it follows only the mask outline. The blockout shape has to be roughly right already.
- Extra guides (grey shading, id image) don't help.

## Shapes
- Read well: oak, bench, large regular grids. 
- Need a cue: shopfront and barn read as red-roofed cottages (give them a sign box, a big door, a different roof); stilts need water or a deck above them; a bridge needs water or a gap below.
- The board's shape set (`tools/blockout/board_layout.js`, a copy of the planning board's code as of 2026-12-14) has these; the repo's `layout.js` does not yet. Merging the two is open work.

## Doesn't work yet
- Pan (four views round one point): the painter paints a high overview and the views don't join. Needs a reference from the same eye level, or no Redux.
- Other base models: Qwen-Image 20B and Z-Image Turbo are the candidates, not run (`docs/plans/base-model-comparison-2026-12-13.md`).

## Gotchas from the 2026-12-17 painting threads
- **House words turn hedge blocks into houses.** Name hedges and walls as such and keep "house", "cottage" and "building" out of the prompt for scenes whose blockout has hedge blocks.
- **Seed luck beats LoRA choice**, so paint three seeds per scene and pick (DECISIONS, 2026-12-17). A bad seed gives asphalt roads, lost gates and plank cottages; Old Willow held on every seed.
- **Depth only, ending at 0.6.** Flat roads lose the layout, and an edge guide at 0.3 gave a dull bush.
- **Blockout edge cause:** roads poking past the ground ellipse show up as edges in the guide. The first fix (roads run to 120 m, ground scaled x8, `mk_ext.py`) cured the edges on Market Square and Toads' Gate but lost Old Willow's high camera; ground x3, flush, with roads to 120 m kept it (the segmentation survey in PR 200 onwards, "Blockout edges showing").
- Source: the other account's handover, `docs/handover/other-side-answers-2026-12-17.md`, section 9.

## Pods
Every test cost 0.15 to 0.60 USD. Always under the watchdog; check `desiredStatus` is EXITED through GraphQL after (the status line lags). `recipes/runpod-killswitch.md`, `recipes/comfyui.md`.

## Base model (bake-off 2026-12-14; numbers in `blockout.md`)
- FLUX.1 dev + Ghibli-Art LoRA + Union Pro 2.0 (depth and edges, soft guides) stays the painter. Qwen-Image 20B was rejected (aligned only when it copies the blockout flat; painterly only when it ignores the layout) and Z-Image Turbo was rejected (muddy look, painted people in). Their files were deleted from the volume (Qwen) or are surplus (Z-Image).
- Ghibli LoRAs for other bases live outside git, in the project files: Ghiblioror for Qwen (`6.safetensors`, 236 MB) and one for FLUX.2 klein 9B (`Ghibli_style_Flux 9B.safetensors`, 166 MB). FLUX.2 klein 9B is the next candidate: its weights are gated, and for control only RefControl depth and canny LoRAs (reference plus depth map, trained mostly on people) exist, not a depth and edge control net.
- Repainting finished 3D renders (Meshy NPCs) with FLUX, guided by depth and edges taken from the render, is the next test; birefnet and moge were deleted from the volume (SAM 3 and Depth Anything V2 remain), re-download only if needed.

## Repainting a Meshy render (2026-12-14)
Route 2 works: render the GLB on a plain background (`godot -s res://tools/blockout/render_glb.gd -- model.glb out.png`), get depth with Depth Anything V2 and edges from colour+depth, then paint with FLUX depth+edges guides at 0.5. Pose and silhouette hold on all three NPCs (a villager, a ferret, an armoured mushroom). Img2img from the render at denoise 0.6 to 0.8 keeps the original colours best (outfit and fur colours stay true); pure guided txt2img at 0.5 gives the most Ghibli look but invents colours (a ferret's fur went grey, armour gained a belly plate). Guide strength 0.8 flattens and dulls. Route 1 (repainting texture bakes) was not tried; the UV islands carry no shape cues for depth/edge guides, so it needs a different method. No deleted models were needed.

### Keeping faces sinister (2026-12-14)
Guided repaints of Meshy NPCs came out friendlier than the renders because the prompt said nothing about mood and the Ghibli LoRA leans cute. Putting the render's expression in the prompt ("scowling, cruel downturned mouth, heavy furrowed brows", "snarling with clenched teeth, deep scar") restored the menace in the guided columns (0.5 and 0.8) on all three NPCs; img2img at 0.7 barely changed anything with or without it. Recipe: caption each render's face and mood with a vision model, put the caption in the prompt, never hand-judge which creatures should stay sinister. The user's picks from the first sheet: foreman guided 0.8, ferret guided 0.5. Sheet: project files `shape-test/31-npc-sinister-captions.png`. Not built: the automatic face-crop drift check.
Role decides the caption (the user, 2026-12-14): animals are friendly or neutral, mushrooms are the villains. The ferret is scholarly and kind ("gentle warm eyes, soft friendly smile" reads right), the general is grim with a closed mouth ("tight closed mouth, no teeth showing" hides the teeth at guided 0.5; at 0.65 and 0.8 a smirk comes back). So write the caption from the character's role, not only from the render's face. Sheet: `shape-test/32-npc-ferret-general-tweak.png`.

## Paint test on ten Wickwater scenes (2026-12-16)
Scripts: `tools/blockout/paint_test/` (README there has the run order). Ten scenes (squares with hubs, lanes, close/mid/wide), three variants each: depth-only 0.7, colour start with road patterns on, colour start with patterns off. Total pod cost about 0.50 USD (30 paintings, then SAM 3 and Depth Anything on all of them).
- Depth-only: rich but dark and lantern-lit even with "bright daylight"; roads often change material (cobbles to planks or slabs); objects drift. Colour start (denoise 0.9) holds layout and road colour but looks flat and blockout-like. The cobble pattern only reaches the painting through the colour start (faint cobbles with patterns on, plain bands off); depth-only cannot carry it.
- Accept-or-flag (pilot thresholds, SAM/depth IoU 0.6 and SAM/silhouette 0.35, or sil 0.55 and depth 0.35, area 0.4 to 2.5x) accepted 24 to 30 percent of 101 objects per variant. No clearly wrong accepts by eye, so the thresholds hold but are conservative. Houses, lamps, fountains, counters accepted; stalls, crates, trees, fences, big blocks mostly flagged. Near misses: lamps with area ratio 1.8 to 2.4.
- SAM prompts per kind matter: "timber house" misses flat colour-start houses, a second prompt "building" rescued many. Houses in rings merge into one cluster object.
- Carving accepted base lines (mask bottom edge plus a Pip foot strip) out of the walk area removed about 4 to 8 percent of it on average, up to 21 percent where the painting drifted from the blockout. The Godot hiding probe with the base line as Occluder `edge` was not run yet.
- Gotchas: `board.html`'s second script is one IIFE, so expose what you need in a patched copy before driving it from Playwright. `upload_asset` and `list_assets` print ids inline and ids can't be derived, so small masks go into queue docs as `data:` URLs. SAM 3 node param is `text_prompt`. RunPod create body uses the recipe field names (`gpu`, `disk`, `mounts`).

### Midday repaint, road count and hiding probe (2026-12-16)
- Why the first paintings were dark: the region style words ("paper lanterns glowing everywhere", "lantern-hung") outweighed the "bright daylight" at the end. Dropping lantern and glow words and ending the prompt "midday sun high overhead, clear blue sky, soft short shadows" gave blue skies on all ten depth-only scenes, same seed and guides. Cost about 0.30 USD for 10 paintings plus SAM, depth and road masks.
- Roads: by eye the spoke count held on the big hubs (market square 8 and 8, reed row crossing about 8 and 8), on the single-road close shots, and on hall square. It slipped where the painter added extras (stair alley gained winding dirt paths round the edges) or dropped them (organ courtyard shows 2 boardwalks of about 5). `roads.py` (SAM 3 "road", "path", "street" masks against the blockout's path pixels) is too crude to trust: it found no road at all on the sandy market hub. Judge the side-by-side sheet instead.
- Hiding probe (`build_probe.py`, `probe.gd`, `probe.tscn`): builds a scene with one `occluder.gd` sprite per accepted object, puts Pip at a spot behind it and a control spot in front, and measures hidden share as 1 minus (his visible pixels with shapes on over his pixels with shapes off). 25 behind spots hid 0 to 69 percent of him (mean 24; roughly 60 percent of the share of his rectangle the mask covers, because his sprite doesn't fill the rectangle); 24 front spots hid 0 (one at 10 percent, one slightly negative from noise). So no false hiding, and the misses are spots whose rectangle overlaps the mask only at a corner. Not measured against hand masks.
- Gotcha: `occluder.gd`'s `edge` property uses only its first and last point and draws a straight line between them. For an object's real base line, leave `edge` empty so the sprite's own lowest pixels per column are used, which is what check.py's base line is.
- Gotcha: a Godot probe from a cloud thread needs `--import` once after adding assets, a `.tscn` wrapper to run a `Node` script (a script run with `-s` must extend SceneTree), and `xvfb-run` with `--rendering-driver opengl3`.

## Roads, edges and camera: what the road tests settled (2026-12-17)
Evidence, pictures and numbers: `docs/plans/segmentation-survey-2026-12-17.md` (PR 200). Seed 101, three scenes, so treat as strong hints.
- **Keep roads raised, but 25 cm with 5 cm kerbs is enough** (50 cm and 10 cm before). 15 cm lost Old Willow's layout. Flat roads with depth alone lose the spokes; flat plus edge guide 0.45 keeps them but goes dull and blockout-like.
- **Guide end percent 0.6** on the depth guide is harmless and removed the faint box outlines at building edges that showed at 1.0.
- **Blockout edges must not show**: make roads and kerbs run to 120 m, grow the ground ellipse (3 to 8 times) and raise the outer plane to the same top, so there is no road end or lawn rim in the frame (`tools/segment/bench/mk_ext.py`). Side effect: with no rim the painter may drop the high camera (Old Willow); the guides alone do not say "looking down".
- **Far roads vanish** when they lie in the part of the frame where depth is clipped at the far plane: they read 0 in the depth render at any height (`tools/segment/bench/roadstep.py` measures it). Use a low edge guide (0.3) for those scenes, and expect duller colour, or leave the road out of the far part.
- **Name every object kind in the prompt**, taken from the blockout: "a tall hedge" turned timber cottages into hedges, "two tall timber cottages with red tiled roofs" fixed it. Everything the blockout has that the prompt does not mention may be painted as something else.
- **Angle words** ("High-angle wide shot looking down from above, three-quarter overhead view" for the 38 degree scenes, "close shot at slightly raised eye level" for Toads' Gate) keep the high camera on depth-only paintings with extended ground (18 of 18); under an edge guide 0.3 they do nothing (camera locked).
- **LoRA bake-off** (6 setups, 3 scenes, survey doc): Ghibli-Art 1.0 gives the best look and survives the edge-guide stress best; Ghibli-Art 0.6 plus Ghibsky 0.6 is the best all-rounder (sharper, closer to the blockout) but needs a second seed; InstantX and no LoRA look like the blockout; the guide settings, not the LoRA, decide how much style survives.
- **LoRA Ghibli-Art** (strangerzonehf): one trigger phrase, `Ghibli Art`; 20 training images, long natural-language captions; card advises 30 to 35 steps (we use 28).
- **Stylised blockout objects read as concrete**: stacked-cylinder trees come out as stone towers. Lump and taper them, and add a gnarled trunk.
  Done for the Old Willow (2026-12-17, `tools/segment/bench/mk_willow.py`): knobbly forked trunk, six uneven jag lumps for the crown, a ring of hanging jag cylinders for fronds, a gap on the camera side. It painted as a real willow in all four depth-only variants. Putting the landmark in the blockout also fixed the far diagonal road with no edge guide, so the edge-guide-0.3 workaround above is only for scenes whose far roads still vanish. Keep outer and ground tops 1 cm apart (coplanar tops z-fight).
- **Seven more Wickwater scenes (job 5, 2026-12-17)**: the same recipe held on all 7 x 3 seeds, no layout lost; the weak ones were a Stair Alley whose ground and roofs both paint red and one asphalt road (survey doc, "The other seven Wickwater scenes"). Scripts `mk_ext4.py`, `ext4_paint.py`. With no board JSON, `spec2board.js <spec.json> "<region>" wick_specs.json` rebuilds the scene specs from a region spec in `tools/map_board/specs/`.
- **Seeds (2026-12-17 sweep, `survey` doc "Seeds and strength sweep")**: with the recipe above, a bad seed breaks structure on about one scene in three (asphalt roads, a lost gate, cottages turned to planks), for the stack and for Ghibli-Art alike. Paint 3 seeds per scene and pick, strength 0.45 to 0.8 makes no real difference.

## One seed and an automatic check (2026-12-18, THE-161)
Scripts: `tools/wick_paint/` (README there has the run order). All 63 outdoor Wickwater scenes painted at seed 101 with the settled stack and golden late-afternoon light, in one pod session (about 0.84 USD with the calibration and rerolls; 23 s a painting on a 4090, the first 112 s).
- **The check** (`check.py`) needs no person: layout (Depth Anything vs the blockout depth, rank correlation at 96x55, reject under 0.80), road count (each blockout road piece is lost when SAM 3 road|path covers under 30 % of it and the painting put grass or roof tiles there), red ground (over 25 % tile red on ground and roads) and asphalt (road median saturation under 0.08 and value under 0.65). Calibrated on the 21 ext4 paintings of 2026-12-17: it rejects both known bad ones (Lantern Avenue's asphalt, Stair Alley's roof field) and passes the good ones; it also rejects spokes painted in the wrong place (Reed Row Crossing, all three noon seeds) and far spokes turned to grass (Organ Courtyard 101 and 303). Thresholds are fitted to those 21, so watch the first new batch by eye.
- **Result:** 54 of 63 passed at seed 101; 4 of the 9 rejects passed at seed 202, so 58 of 63 have a passing painting. Still rejected: Bandstand, Nutkeep Tree and Old Willow (layout: big round or tree blockouts; Old Willow wants `mk_willow.py`'s tree), Picnic Bank and Tadpole Pool (a road lost). Sheet and paintings: project files `wickwater-all-2026-12-18/`.
- **SAM alone can't count roads:** it misses big paved courtyards (Treaty Stone seed 101 scored 0 % with a perfect courtyard), so the grass or roof colour on the piece is the second witness.
- **Bulk queueing:** posting every depth job, then every road job, then every path job to ComfyUI's queue keeps one model loaded: 2.4 s a call instead of 6 to 10 s one at a time.
- **Gotchas:** `/free` answers with an empty body (don't parse it). Depth maps saved beside the paintings are the same size, so filter `*.da.png` out of any "every PNG" list. `sweep_paint.py` reads `sys.argv` when imported. `spec2board.js` and `specgen.js` must inject after the script that defines `boSpec`, not the last one (the overworld script from PR 209 came after it).
- **Painting quirks seen, not checked for:** white lane markings on Reed Row Crossing's roads, fake lettering on Toad's Gate's sign.

### Free walking beyond the roads (2026-12-18)
`walk.py` takes the walk area from the blockout's 3D layout: a ray from the spec camera through every pixel onto the ground; walkable where it lands on the scene's ground ellipse or a road, outside every standing object's footprint grown by Pip's radius (0.35 m); water no-go for now. Points drawn behind an object stay walkable (the occlusion shapes hide Pip there).
- Camera maths proven: the projected roads match the road pixels in the blockout's own index render at IoU 0.83 to 0.95 on 10 scenes (the misses are kerbs and road edges).
- Freedom: 1.1 to 2.6 times the road-only area (Market Square 1.2, Treaty Stone and Dumpling Stand 2.6); 4 to 26 % of it lies behind objects.
- Agreement with the paintings: 61 to 94 % of the visible walk area is floor in the painting (SAM road or path, grass, or pale paving); on the road part 83 to 100 %, on the new off-road part 40 to 88 %. The low ones (Dumpling Stand 0.40, Reed Row 0.47, Stair Alley 0.48) are bare brown dirt, which the floor test doesn't count, so these are lower bounds. Overlays: project files `wickwater-all-2026-12-18/walk/`.

### Occlusion on the first ten scenes (2026-12-18)
Ten passing scenes (Bandstand Green, Dumpling Stand, Festival Way, Hall Square, Lantern Avenue, Market Square, Organ Courtyard, Stair Alley, Toad's Gate, Treaty Stone) went through `tag.py`, a tagged re-render (same depth, so the paintings stay valid), `paint_test/sam_da.py` on the pod (about 7 minutes for all ten) and `paint_test/check.py`, then `build_probe.py` and the Godot hiding probe.
- 30 of 118 objects accepted automatically, mostly houses (the occluders that matter); stalls, lamps and fences are mostly flagged. Two fixes went into `check.py` the same day: a SAM component over 15 % of the frame is no longer thrown away when it sits on the object's own silhouette (a near house fills 20 % of the frame), and each pixel of a merged mask goes to the nearest object of the same kind. Houses now mostly pass; what stays flagged is stalls (SAM finds nothing where the painter drew no stall), thin lamps, and close-up walls SAM calls nothing. Re-run: 38 of 118 objects accepted, 36 behind spots hiding a mean 36 % of Pip (21 at 30 % or more, 4 at none), 31 front spots hiding at most 11 % (2 over 5 %). Files: `occlusion-10-v2/`.
- Hiding probe: 32 behind spots hid a mean 38 % of Pip (21 of 32 at 30 % or more, 6 at none), and 28 front spots hid at most 5 %, so no false hiding.
- Everything (masks, screen.json, overlays, probe sheets, contact sheet) is in project files `wickwater-all-2026-12-18/occlusion-10/`.
- After three seeds, Bandstand, Nutkeep Tree and Old Willow still fail on layout and Picnic Bank on a road: those need their blockouts fixed (a real tree like `mk_willow.py`, the bandstand's round shape), not more seeds.

### Building a checked scene (2026-12-18, THE-161)
- `tools/wick_paint/build_screen.py <chk_dir> <painting.png> <project_dir> <slug> [--time 0.15]` turns a `check.py` result into `scenes/screens/wick/<slug>.tscn` plus `assets/screens/wick/<slug>/` (bg.jpg and one cut-out per accepted object). No exits yet.
- The walk area comes from `walk_boxes` in the spec (the board's own ground and roads, not the extended ones). Pixels behind objects with no accepted shape are cut out, so Pip can't walk where he would show through a wall.
- Probe on the first ten scenes: 30 behind spots hid a mean 29% of Pip (11 at 30% or more, 5 at none); 32 front spots hid at most 13%. Flagged objects are mostly stalls (SAM finds nothing), thin lamps and close-up walls.

### Stripping signatures, sign lettering and people (2026-12-18)
Run `tools/strip/` on every painting before occlusion: `strip-painting.md`. It found 2 signatures, 22 scenes with people and 22 with fake lettering in the 72 Wickwater paintings. Wording in the prompt is only a nudge (FLUX.1-dev has no real negative; true CFG changed the look and didn't help).

### Blockout silhouettes as shapes (2026-12-18, THE-161)
The user looked at the flagged (red) outlines and judged them correct occluders. `paint_test/check.py --sil` now uses the blockout silhouette (closed 5 px, feathered 1 px) as the shape of any object SAM and depth could not confirm; the painting already passed the layout check. On the first ten scenes all 118 objects get a shape, and the probe on the rebuilt scenes shows 87 behind spots hiding a mean 21% of Pip (houses 26%, lamps 23%, stalls 39%, trees 69%; fences about 4% because Pip is taller than a fence) and 103 front spots hiding at most 14%, 0 script errors. Rebuild with `check.py --sil ...` then `build_screen.py`.

### Cross-reference: is the object really in the painting? (2026-12-18, THE-161)
The painter drifts from the blockout and sometimes leaves an object out; an occluder over nothing makes Pip vanish. `check.py` now writes `xref.json`: the painting's edge strength (colour and Depth Anything) sampled along each silhouette contour, shifted over a +-48 px grid. `r0` is the score at shift 0 over the median of far shifts, `rbest` the best shift's. With `--sil`, a silhouette is used only when `r0 >= 1.5` and `r0 >= 0.7 * rbest` (edges sit on the outline); otherwise the object is flagged ("painting has no edge along the blockout outline") and the ground behind it is cut from the walk area, so Pip can't vanish or show through it. Houses score 3 to 8; thin lamps, fences and low platforms score low and are dropped, including some that are really there (the bandstand's octagon, the market stalls and fountain): safe, not perfect. On the ten scenes 59 of 118 objects keep a shape (SAM or verified silhouette); probe: 56 behind spots hid a mean 26% of Pip, 58 front spots at most 7%, 0 script errors. Next: a vision check on the dropped ones, or hand-accepting from the red outlines.
