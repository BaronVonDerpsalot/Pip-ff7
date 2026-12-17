# Masking painted scenes: survey and bench (2026-12-17)

Question: what is the best way to get masks for the objects in a painted scene that can hide Pip (houses, stalls, crates, lamps, fences, trees, statues)? SAM 3 text prompts found roads and buildings but missed crates, carts, statues and thin things in earlier runs. Status of the work is on the board; this file holds the findings only.

Result in one line: **SAM 3 text prompts are good enough, and the earlier misses were mostly the 0.5 confidence cut-off, not the model.** At 0.25 to 0.35 it found 40 of 41 hand-marked objects, and the masks are tight. The open problem moved to choosing which masks to keep.

## What the search found (and did not)
No paper or community benchmark tests these tools on stylised game scenes with props. The closest are a 2026 survey of open-vocabulary models on visual art (Springer, paywalled, not read), an anime character segmenter (people only) and anime layer decomposition (See-through, characters only). Everything below on "will it work on paintings" is therefore either tested here or a judgement.

Evidence that shaped the shortlist:
- SAM 3's weak spot is recognition, not mask edges: it misses visible objects or confuses look-alikes, while its masks follow boundaries well ([TAG, arXiv 2610.14651](https://arxiv.org/pdf/2610.14651)). Its limits page lists stylised art, thin things and small objects ([sam3ai.com/limitations](https://sam3ai.com/limitations/)).
- SAM 3 takes text, example boxes (positive and negative) or both in the Hugging Face transformers library ([docs](https://huggingface.co/docs/transformers/en/model_doc/sam3)). The ComfyUI `SAM3_Detect` node takes text, or boxes and points *without* text ([docs](https://docs.comfy.org/built-in-nodes/SAM3_Detect)), so the two modes cannot be combined there.
- RF100-VL zero-shot (class names): Grounding DINO 15.7, SAM 3 15.2, OWLv2 13.6 ([Roboflow](https://roboflow.com/blog/best-zero-shot-open-vocabulary-detection-models)).
- SAM 2 splits regions defined by texture into pieces ([TextureSAM](https://arxiv.org/pdf/2505.16540)); a fix exists but its release is unconfirmed.
- Not tested here, worth knowing: SAM 3 Agent (a vision-language model plans prompts, [guide](https://www.mintlify.com/facebookresearch/sam3/guides/agent)), Qwen3-VL boxes into SAM, Florence-2, SAM-HQ, Mask2Former/OneFormer (ADE20K, fixed classes), YOLOE (natural-image trained), EVF-SAM, CLIPSeg (coarse masks), Entity/CropFormer (non-commercial licence).

## The bench
Scripts in `tools/segment/bench/`: `bench.py` (+ `gt.json`, `pod_run.sh`), `dump_sam3.py`, `precision.py`, `filter_masks.py`. `filter_masks.py` reads a `queue3.json` of `{scene: {walk, objects}}` taken from the review queue entries. Three midday paintings from the `wick-<scene>-noon` queue entries: Market Square, Old Willow, Toads' Gate. **Ground truth is 41 objects I marked by eye** (boxes in 1344x768 painting px): the blockout's flagged boxes drift off the painted objects (the "tree" box in Old Willow sits on a painted mill, the "bushes" are stone planters), so they could not be used. One noun list for every text tool (19 nouns: house, building, market stall, crate, wooden box, barrel, lamp post, fence, wall, fountain, statue, tree, bench, planter, stump, signboard, pillar, rock, bush), no per-scene tuning.

An object counts as found when some mask's bounding box overlaps its box with IoU 0.5 or more. "Right label" also needs the prompt word to fit the object. Models: `jetjodh/sam3` (an ungated Hugging Face-format copy of `facebook/sam3`, which is gated), SAM 2.1 large, Grounding DINO base, OWLv2 base. RTX PRO 4000 Blackwell, about 10 minutes.

| Tool | Found (IoU 0.5) | Found, tight (0.7) | Right label | Masks | Seconds |
|---|---|---|---|---|---|
| SAM 3 text, full frame, confidence 0.25 | **40 / 41** | 39 | 37 | 526 | 13 |
| SAM 3 text, full frame, confidence 0.5 (the default) | 34 | 33 | 32 | 192 | 13 |
| SAM 3 text, tiled (5 crops), 0.25 | **41 / 41** | 39 | 39 | 1617 | 50 |
| SAM 3 text, tiled, 0.5 | 40 | 38 | 35 | 582 | 50 |
| Grounding DINO boxes, SAM 2.1 masks | 34 | 34 | 26 | 104 | 15 |
| OWLv2 boxes, SAM 2.1 masks | 31 | 30 | 26 | 118 | 4 |
| SAM 2.1 automatic masks (no labels) | 20 | 20 | n/a | 207 | 9 |

The three paintings (not in git) are in the project files under `segmentation-bench/paintings/`, and are the `painting` assets of the queue entries; `bench.py` reads them from an `img/` folder as `<scene>.webp`. Contact sheets (white box = found, red = missed, colour = the matched mask): `segmentation-bench/sheet_*.png` in the project files, numbers in `results.json`.

What the sheets and numbers say:
- **The 0.5 default hides the problem.** At 0.5 SAM 3 misses all four stalls, the dark statue and the painted mill; at 0.25 it finds them. Crates, lamps (thin posts), fences, benches, planters and stumps were found at both settings. Masks on the sheets follow object edges closely, including lamp posts and rail fences.
- **Tiling is not worth it.** It matches what a lower threshold gives (41 vs 40; its one extra find is the left-hand house cluster in Toads' Gate) for three times the masks and four times the time.
- **Grounding DINO plus SAM 2.1 is a useful second opinion.** It got the left house cluster in Toads' Gate that SAM 3 only half-covered (IoU 0.43), but missed the stumps, two crates and a stall. OWLv2 missed lamps, walls and the sign. SAM 2.1 automatic masks find only what has a clean outline (20/41) and carry no labels.
- Thin things were not the problem here: lamps 4/4 and fences 3/3 with SAM 3.

### The catch: precision
Recall is easy at a low threshold; picking the right masks is not. From a per-mask dump on the full-frame run (`dump_sam3.py`, `precision.py`):

| Confidence | Distinct masks | Match an object I marked | Found (any label) | Found (right label) |
|---|---|---|---|---|
| 0.25 | 513 | 87 | 40 | 37 |
| 0.35 | 337 | 66 | 40 | 36 |
| 0.50 | 191 | 55 | 34 | 32 |

Most "extras" are real painted things I did not mark (the tree line, kerbs, left-hand houses in Toads' Gate), which is fine for hiding Pip. Some are not: the generic words `wall` and `rock` also cover the stone path and road kerbs (`segmentation-bench/sam3_text_thr035_green_matches_red_extras.png`: green matches a marked object, red is everything else). A path mask would hide Pip walking on it.

## The mask filter (built the same day, `filter_masks.py`)
It runs on the per-mask dump (`dump_sam3.py`: SAM 3 text, every noun, confidence 0.2 and up, free on CPU, about 25 s a noun) and applies four rules: a confidence cut, a noun list, dropping masks that lie in the road, and merging duplicate boxes. Same 41 marked objects, same three scenes, nothing re-run on a pod:

| Rules | Found of 41 | Masks kept |
|---|---|---|
| Confidence 0.3 only (all 19 nouns) | 40 | 326 |
| + drop masks inside the walk area (over 80%; over 35% for `wall`, `rock`, `bush`, `stump`) | 40 | 285 |
| + nouns from the blockout's object kinds only | 32 | 158 |
| + blockout kinds plus generic props (bench, planter, stump, signboard, statue, pillar, crate) | **39** | **171** |
| the same at confidence 0.35 | 38 | 147 |
| the same at 0.4 | 38 | 127 |
| Keep only masks touching the walk area grown up by Pip's height (SAM road as walk area) | 25 | 87 |

What each rule did:
- **Road rule works.** It removed the path-paver and kerb masks (326 to 285) with no loss of found objects. In the final sheet (`segmentation-bench/filter_final_blockoutplus_thr035.png`) the path in Toads' Gate and the roads in Market Square carry no masks.
- **Blockout kinds alone are too narrow** (32/41): the painter adds benches, a signboard, a statue and a mill the blockout doesn't have. Adding a short list of generic props brings it back to 39 with fewer masks than the full word list. Words the blockout lacks but the painting shows are the cost of per-scene lists.
- **Pip-height zone rule does not work with the SAM road as the walk area** (25/41). That walk area covers visible ground only: in Old Willow and Toads' Gate it is just the dirt path, so lawn objects fail, and ground hidden behind an object is never in it, which is exactly where an object hides Pip. Use the zone rule only with a walk area that includes hidden ground (the blockout's or a hand-drawn one), as the review list's "Pip zone" does.
- **What is left is almost all real.** In the final sheet the red (not matching a marked object) is the big left-hand houses in Toads' Gate, side hedges and a post under the mill. Market Square keeps 25 masks, 19 of them marked objects. The tree line, kerbs and path are gone.

## Recommendation
1. Use SAM 3 text through the transformers library, not the TBG node, one noun per prompt, **confidence 0.3 to 0.35**.
2. Nouns: the blockout's object kinds plus the generic props above; keep `building` for flat houses.
3. Drop masks inside the road (walk area) and merge duplicate boxes (`filter_masks.py` does both).
4. Optional second opinion for large house clusters: Grounding DINO plus SAM 2.1, take the union.
5. Skip tiling, OWLv2 and automatic masks. Do not use the walk-area zone rule until the walk area includes hidden ground.
6. Next step if wanted: write the kept masks into the queue entries in the same form as the mask tool (8-bit grey PNG per object), so they show up as candidate masks to accept or reject.

## Doubts
- Ground truth is my reading of three paintings in one region and style. A second region (Tidesend bayou, Tendwell) could behave differently.
- Bounding-box IoU is lenient on shape; two masks of the same box score alike. Mask shape was checked only by eye on the sheets.
- The filter rules were tuned on the same three scenes they are scored on, so 39/41 is optimistic. A fourth scene from another region is the fair test.
- `jetjodh/sam3` is a third-party copy of Meta's weights. It loaded and behaved as expected, but its hash could not be checked against the gated original.
- SAM 3 example-box prompts (find all crates like this one) were not tried. They are the next cheap thing if some prop type still fails.

## Other tool types (searched, not tested)
- **Depth:** Depth Anything 3 Mono-Large and Metric-Large are Apache 2.0 ([README](https://github.com/ByteDance-Seed/Depth-Anything-3)); the larger ones are non-commercial. Depth Pro and MoGe-2/3 claim sharper boundaries ([MoGe-3](https://arxiv.org/html/2607.17967v2)). None reports stylised-image results. The pilot already found Depth Anything V2 on the painting beats blockout depth at object level (`docs/recipes/blockout-to-screen.md`, PR 161).
- **Edges:** Anyline, TEED and DexiNed are line detectors built for illustration. Their use here would be snapping a mask to painted outlines, a refinement after SAM.
- **Colour and regions:** SLIC superpixels or GrabCut around a SAM mask clean up edges; they do not find objects. The mask tool's Object select is already this idea.
- **Layers:** Qwen-Image-Layered splits an image into RGBA layers ([paper](https://arxiv.org/html/2512.15603v1)); no illustration evidence. See-through is anime characters only.

## The other direction: making the painter follow the blockout without losing its style
We paint with FLUX.1 dev, the Ghibli LoRA and Union Pro 2.0 depth plus edges, each at 0.4 to 0.45 (`docs/recipes/painting-from-blockout.md`), then mask the result. That is generator first, masks after. Qwen-Image and Z-Image were rejected for poor blockout adherence (DECISIONS, 2026-12-14); FLUX.2 klein 9B is the planned next base. What the search found:
- **Strength is the style dial.** A FLUX depth guide at 0.7 (range 0.6 to 0.9) with a style LoRA at 1.0 kept a Dürer engraving look in one write-up ([tenitsky.com](https://tenitsky.com/guides/artist-style-transfer-3d-scenes-blender/)); near 1.0 looked bad, under 0.5 lost the pose. Our 0.4 to 0.45 is on the soft side. Releasing the guide in the last steps (end percent) is a standard ControlNet setting I found no test of; it is the cheapest thing to try, with no new model.
- **FLUX.2 Fun ControlNet Union** (alibaba-pai, 2602 variant): canny, HED, depth, pose, MLSD, scribble, grey and an inpaint mask ([guide](https://hackernoon.com/a-guide-to-flux2-dev-fun-controlnet-union)). It needs FLUX.2 dev, its licence is listed as "other", and the guide runs it through VideoX-Fun, not ComfyUI. I found nothing on control for klein 9B.
- **Seg2Any** (mask plus a regional prompt per object, on FLUX.1 dev with a LoRA): shape agreement 94.9 mIoU against 96.0 for real photos ([paper](https://arxiv.org/html/2506.00596)). If the blockout's id map were the input, the masks would be known by construction and the drift between blockout and painting (r 0.84) should shrink. Trained on photos; weights and painting quality unconfirmed.
- **TeleStyle and UniCSG** keep content and apply a style from a reference image, built on Qwen-Image-Edit-2509 ([TeleStyle](https://arxiv.org/html/2601.20175), [UniCSG](https://arxiv.org/html/2604.17850)). That reverses the order: a clay render of the blockout, then a style reference. Neither reports illustration-specific results, and Qwen was already rejected for adherence.
- **Qwen-Image control** (InstantX union, DiffSynth patches): depth held structure, canny carried over lighting from the source image ([write-up](https://diffusiondoodles.substack.com/p/qwen-image-controlnets)).
Unverified for our painter: all of the above. Order of cheapness: control strength and end percent on the current recipe, then Seg2Any if weights exist, then FLUX.2 Fun Union.

## Road test: can the roads and kerbs go flat? (same day)
Question: roads are raised 50 cm with 10 cm kerbs in the blockout so the painter draws them. If SAM can find roads afterwards, can that go? Test: three scenes (Market Square, Old Willow, Toads' Gate) with the new blockouts, one seed (101), depth guide 0.7 every time, five variants. "Flat" = path boxes 3 cm high, no kerbs. Roads counted by SAM 3 ("path", "paving") coverage of each blockout road polygon, 0.5 or more = painted. Pictures: project files `segmentation-bench/road-test/sheet_<scene>.png`, numbers in `roadcheck.json`.

| Variant | Market Square (10 roads) | Old Willow (3) | Toads' Gate (3) | Look |
|---|---|---|---|---|
| A raised, depth 0.7 | 9 | 3 | 0* | rich, clear roads |
| B flat, depth 0.7 | 4 | 3 | skipped | layout lost, spokes missing, Old Willow a different scene |
| C flat, depth 0.7 + edges 0.45 | 2** | 3 | 2 | washed out, blockout-like |
| D flat, depth 0.7 + edges 0.45, edges end at 0.6 | 10 | 3 | 2 | roads kept, duller than A |
| E raised, depth 0.7, guide ends at 0.6 | 9 | 3 | 0* | as A, slightly looser |

\* By eye the Toads' Gate path is painted in A and E (stone flags through the gate); SAM's "path" prompt missed it. \*\* On flat grey ground SAM also flagged non-road ground (extra 0.61), so C's 2 is not trustworthy either way. The checker is crude and was wrong at least once, so read the sheets, not just the counts.

What it says:
- **Depth alone on flat roads fails** (B): the painter does not draw a road it cannot see in depth. Keep raised roads for depth-only painting.
- **Flat roads need an edge guide** (D): edges plus an early release of the guide (end 0.6) kept all ten Market Square roads. The price is a duller, more blockout-like painting than A. That is the style-versus-structure trade the user asked about, and it is real.
- **End percent 0.6 on the raised recipe (E) is harmless**: roads held, painting a touch looser. It did not buy style that was visible by eye in this single seed.
- Not tested: intermediate heights (for example 10 to 25 cm raised, kerbs 2 cm). That is the likely sweet spot and the next cheap test.

### Inpaint repair (mask-guided, FLUX inpaint)
Mask = blockout road polygons that SAM found under 0.5 covered, grown 9 px; prompt a paved stone path; depth guide 0.15, denoise 1.0. Run on E.
- Market Square: mask was 1 % of the picture (two stub road ends that were already there); the repair changed nothing worth keeping.
- Toads' Gate: the mask was 23 % because SAM missed a path that was already painted, so the inpaint redrew the path wider, swapped the gate posts for a wall and replaced a fence-side bush. Worse than the original.
So repair only works when the "road missing" verdict is right, and the verdict is the weak link. Use it behind a by-eye check in the review queue, not automatically.

## Road test, round 2: intermediate heights and house words (same day, second pod)
Same three scenes, seed 101, depth 0.7, guide ending at 0.6 (recipe E). Variants: F = roads 15 cm, kerbs 4 cm; G = roads 25 cm, kerbs 5 cm (raised was 50 cm and 10 cm); H = raised, Toads' Gate prompt names "two tall timber cottages with red tiled roofs" instead of "a tall hedge". Pictures: `segmentation-bench/road-test/sheet2_all.png`. SAM road check (same crude counter): Market Square F 10/10, G 9/10; Old Willow F 1/3, G 3/3; Toads' Gate F 1/3, G 0/2, H 0/3 (the counter is unreliable there, see round 1).

By eye:
- **G (25 cm) held everything**: all 10 Market Square spokes, the Old Willow path and lawn, the Toads' Gate path. Roads and kerbs can drop to about half height.
- **F (15 cm) is borderline**: fine in Market Square and Toads' Gate, but Old Willow lost its layout (a ground-level view of the tree and a different camera). One seed, so a warning, not a verdict.
- **H works**: naming the building kind turned the hedge blocks into houses, and the gate into a torii-like frame (it was a sign board in E). The earlier buildings-to-trees result was the prompt's fault, not the model's. Prompts should carry each blockout object's kind.
- Round 1 also left faint box outlines at the building edges in A and B but not in E (user's catch), so the guide end 0.6 stays.
Not tested: several seeds, other scenes, or a taller road only where it is a main spoke.

## Floor versus everything else (CPU, free)
Question: can SAM 3 separate walkable floor from all objects, so Pip is not limited to drawn walk paths? Test: SAM 3 text prompts "ground", "grass", "path", "paving" (union, confidence 0.3) on the 6 raised-road paintings (A and E, three scenes), scored against the blockout's ground, outer ground and path surfaces (`tools/segment/bench/floor_test.py`, `floor_score.py`; picture `segmentation-bench/road-test/sheet_floor.png`: green = agree, red = blockout floor SAM did not call floor, blue = SAM floor where the blockout has an object).

| Prompts | IoU | Recall | Precision |
|---|---|---|---|
| "ground" alone | 0.51 | 0.52 | 0.99 |
| grass + path + paving | 0.58 | 0.59 | 0.97 |
| all four | 0.59 | 0.60 | 0.97 |

Precision 0.93 to 0.99 in every picture: what SAM calls floor is floor, and houses, trees, stalls, barrels, hedges and the fountain are left out. Recall 0.41 to 0.72 understates it. The red is mostly (a) painted bushes, trees and hedges standing where the blockout has bare ground (blockout drift, r 0.84), and (b) the blockout's outer ring behind the scene. Toads' Gate scores lowest (0.42) because the painted hedge covers blockout floor; by eye SAM is right there. There is no true ground truth for these paintings, so read the picture.

What it does not give: ground hidden behind an object (visible floor only, same limit that broke the Pip-height rule above), water or ledges that are floor but not walkable, and objects with grass on top. So "open everywhere" would be: floor mask, plus a footprint under each kept object mask (bottom edge, as in the occlusion recipe), minus a short list of no-go kinds. One scene with real hand-marked floor would turn this from a good-looking result into a number.

## Blockout edges showing in the paintings (user's catch, same day)
Cause, from the specs: each road is a 30 m box that starts at the centre, so it pokes about 1 m past the playable ground ellipse and stops in mid air; the ground ellipse sits 6 cm above the 170 x 90 "outer" plane, which is 8 cm thick and lower still, so the depth guide has a step and an ellipse rim where the painter draws a lawn edge. Fix tried (`tools/segment/bench/mk_ext.py`, pictures `segmentation-bench/road-test/sheet3_ext.png` and `sheet_ext_guides.png`): roads and kerbs run to 120 m, the ground ellipse is 8 times bigger, the outer plane is raised to the same top (no step). Same recipe E, seed 101, X = raised roads, Y = 25 cm roads. Pod about 12 minutes, balance 3.20 to 3.13.
- **Market Square: fixed.** Roads leave the frame, no end stubs, scenery beyond. Y (25 cm) is as good as X.
- **Toads' Gate: fixed.** The path no longer stops at the gate line and the ground has no rim.
- **Old Willow: side effect.** With no rim the painter lost the high camera and painted a low, horizon-level view of the tree (both X and Y). The rim was how the guide said "looking down". Next try: grow the ground only moderately (3 to 4 times), keep the outer plane flat and the same top, and run roads out past the frame; or keep a faint rim beyond the frame. Not run.
Prompt side: "paved roads that run out of the picture" is not in the prompts yet; worth adding.

### Old Willow fix, tried (`mk_ext2.py`, picture `sheet4_willow.png`)
Ground 3 times (Z3, flush), 3 times with a 4 cm step (Z4) and 5 times (Z5), roads 25 cm running to 120 m, prompt adds "the path runs out of the picture, open meadow all around".
- All three keep the high camera and have no lawn rim or cut-off roads. The multiplier hardly matters: Z3, Z4 and Z5 look the same, so use 3 times, flush.
- Costs: the willow's hanging fronds turned into an ordinary oak, and the second leg of the path (top left) became a thin fence line. Both are prompt and guide questions, not edge problems: say "weeping willow with long hanging fronds" and widen that road's depth step.
- Pod about 8 minutes, balance 3.13 to 3.09.

### Why the Old Willow diagonal road vanished, and how to get it back (`roadstep.py`, `sheet5_willow.png`)
User asked whether road height could be raised programmatically by how clear the road is in the depth map. `roadstep.py` measures it: the median grey-level step across each road's edge in the depth render (road pixel against ground pixel 3 px away, 0 to 255). Findings:
- Most roads are barely visible in depth even at 50 cm: median steps of 0 to 2 grey levels (Market Square spokes 0 to 2, Old Willow legs 1 and 7, Toads' Gate 17 on the near road and 0 on the two far ones). 25 cm halves it.
- The Old Willow diagonal road reads **0 at every height, even 2 m**, because it lies in the far part of the frame, where depth is clipped at the far plane (the black band at the top of the depth image). Height cannot fix that, and a height large enough to show (above 1 m) is a wall.
- So the rule "raise a road until its step reaches N" works for near roads (step grows about linearly with height: 7, 14, 28 at 0.5, 1 and 2 m) but not for clipped ones, and I would not use it above about 50 cm.
Fix that worked, round 3 (ground 3 times, roads to 120 m): Q1 raised, plain prompt: willow back, but the diagonal road became a pole and the view dropped low. Q2 25 cm: low oak, no road. **Q3 raised plus the edge guide at 0.3 (end 0.6): high camera, the diagonal road is back and runs off the frame, no rim, no cut-offs.** Cost: the big willow is gone, because the blockout only holds a small tree; the willow in earlier paintings came from the prompt alone. Next: add the big tree to the blockout (canopy box on the trunk) or strengthen the prompt.
So for roads in the far part of the frame, use a low edge guide (0.3) rather than height. Edge guide at 0.3 on the other scenes is not tested with the extended blockouts.
Pod about 8 minutes, balance 3.09 to 3.00.

### Angle words in the prompt (`sheet6_angle.png`)
The prompts only said "Wide shot" or "Close shot". Tried "High-angle wide shot looking down from above, three-quarter overhead view" (38 degree scenes) and "Close shot at slightly raised eye level" (Toads' Gate), each against the same prompt without, on extended blockouts with edge guide 0.3, end 0.6, seed 101.
- Almost no difference: Market Square the same picture, Old Willow the same view (the willow turned into a stone tower, a side effect), Toads' Gate a glyph on the sign. With the edge guide at 0.3 the camera is already locked, so this test could not show an effect.
- The same picture shows the cost of the 0.3 edge guide: roads and layout follow the blockout, but the colour goes dull and blockout-like (Market Square grey-green, Toads' Gate brown-roofed hedges). Depth-only (X and Y above) kept the style.
- The fair test of angle words is depth-only, where the camera flips (Old Willow ground x3, Q1/Q2). Folded into the LoRA bench.
Pod about 10 minutes, balance 3.00 to 2.94. Card facts for the Ghibli-Art LoRA: trigger "Ghibli Art", 20 training images, natural-language captions, advised 30 to 35 steps (we use 28), best size 1280 x 832.

## LoRA bake-off (2026-12-17, user asked for side-by-side)
Question: is Ghibli-Art (20 training images) the best style LoRA for FLUX.1 dev? Same seed 101, same guides, six setups: no LoRA, Ghibli-Art 1.0, [Ghibsky](https://huggingface.co/aleksa-codes/flux-ghibsky-illustration) (35 images, `GHIBSKY style painting`), [InstantX](https://huggingface.co/InstantX/FLUX.1-dev-LoRA-Ghibli) (`ghibli style`), [gh1bli](https://huggingface.co/ikmalsaid/studio-ghibli-flux-dev-lora) (`in the style of gh1bli`), and a stack of Ghibli-Art 0.6 plus Ghibsky 0.6. Three scenes. Condition "std": extended blockout, raised roads, depth 0.7 only, guide ends at 0.6, angle words in the prompt, object kinds named. Condition "stress": flat roads, depth 0.7 plus edges 0.45 to the end (the setup that used to kill style). 36 paintings, 28 steps, 1344 x 768. Scripts `stage_lora.py`, `lora_metrics.py`, `floor_lora.py`, `lora_report.py` (scratch paths inside; the metrics need CLIP base and Depth Anything V2 small, CPU). Pictures and raw numbers: project files `segmentation-bench/lora-bench/`.

Metrics: Sharp = Laplacian variance (higher also means more texture noise); Sat = mean saturation; Ghibli = CLIP share of "Studio Ghibli animated film background painting" against "flat grey 3D blockout render" and "photograph" (crude); Depth r = |Pearson| between Depth Anything on the painting and the blockout depth (layout and camera match); Floor IoU/prec = SAM 3 "ground"+"path" against the blockout floor (std only). Averages over three scenes, one seed.

| Condition | LoRA | Sharp | Sat | Ghibli (CLIP) | Depth r | Floor IoU | Floor prec |
|---|---|---|---|---|---|---|---|
| std | none | 772 | 0.38 | 0.80 | 0.96 | 0.70 | 0.96 |
| std | art | 1619 | 0.37 | 0.86 | 0.91 | 0.54 | 0.95 |
| std | ghibsky | 2145 | 0.44 | 0.68 | 0.97 | 0.67 | 0.95 |
| std | instantx | 687 | 0.45 | 0.64 | 0.97 | 0.52 | 0.94 |
| std | gh1bli | 1234 | 0.30 | 0.66 | 0.97 | 0.76 | 0.96 |
| std | stack | 2149 | 0.42 | 0.88 | 0.95 | 0.70 | 0.94 |
| stress | none | 228 | 0.37 | 0.24 | 0.97 | - | - |
| stress | art | 410 | 0.34 | 0.39 | 0.98 | - | - |
| stress | ghibsky | 404 | 0.39 | 0.32 | 0.97 | - | - |
| stress | instantx | 257 | 0.37 | 0.33 | 0.97 | - | - |
| stress | gh1bli | 318 | 0.30 | 0.36 | 0.97 | - | - |
| stress | stack | 426 | 0.36 | 0.30 | 0.98 | - | - |

Reading it (pictures `sheet_std_*.png`, `sheet_stress_*.png`):
- **Ghibli-Art stays the best single LoRA for look.** Richest Ghibli feel and the only one that painted the willow's hanging fronds (Old Willow); in the stress case it keeps the most style (CLIP 0.39 against 0.24 with no LoRA), grass and texture survive where the others go flat beige. Its cost: it invents more, so layout match is lowest (depth r 0.91) and SAM floor IoU lowest (0.54).
- **The stack (Ghibli-Art 0.6 + Ghibsky 0.6) is the best all-rounder in this run**: highest CLIP (0.88), sharpest, layout match 0.95, floor IoU 0.70, warmer game-like palette. Worth a second seed and a strength sweep before trusting it.
- **Ghibsky alone** is sharp and colourful but flat-2D warm; **InstantX and no LoRA look like the blockout** (InstantX adds little); **gh1bli** is flat pastel, tiny file (18 MB), best floor IoU (0.76, flat grass is easy for SAM).
- **Stress case**: every setup goes dull and blockout-like, as before; the LoRA choice softens it but does not fix it. The composition method, not the LoRA, is the main style killer.
- **Angle words worked depth-only**: all 18 std paintings kept the high camera, including Old Willow with its bigger ground (which had flipped without angle words). Under an edge guide 0.3 they made no difference.
- Caveats: one seed, crude CLIP metric, laplacian variance rewards noise, floor IoU compares against a drifted blockout. Pod ran about 55 minutes, balance 2.94 to 2.41 (about $0.53, more than the $0.35 I quoted: each painting took about 70 s with LoRA swaps, not 45).

## Free walking, first cut (CPU, free)
`tools/segment/bench/walkable.py`: walkable = SAM floor (ground, grass, path, paving at 0.3) plus ground behind objects, minus object footprints. Objects are the filter's kept masks. A footprint is the bottom 14 px of an object mask. "Behind" is the rest of the mask, up to 2 Pip heights above its base, and only for objects whose base rests on floor (about 70 to 85 % of them; the rest, such as things on walls, count as solid). On the three noon paintings (picture `sheet_walkable.png`, masks in `walkable_masks/`; green floor, yellow behind-object, red footprint):

| Scene | Floor | Behind objects | Footprints | Walkable |
|---|---|---|---|---|
| Market Square | 60 % | 8 % | 3 % | 68 % |
| Old Willow | 32 % | 2 % | 4 % | 34 % |
| Toads' Gate | 35 % | 11 % | 8 % | 45 % |

It looks sensible by eye: lawns and roads walkable, stalls, houses, barrels and benches blocked at their bases, with space to walk behind them. Not checked: any number against a hand-marked answer, and Old Willow's low floor share (the painted lawn behind the tree is far away, small and partly called "grass" under 0.3). Known gaps: water and ledges look like floor, big objects such as houses get a "behind" band that may not be ground, and distance is not used (the reach is a fixed 2 Pip heights). The depth map or blockout ground could cap that.

In the review queue (2026-12-17): the three noon entries carry this as `walk` (holes = footprints, to be cut or filled by hand in the Walk area tool), `walkGuess.source` `sam-floor`, and the earlier road-only area as `walkRoad`. See `tools/map_board/walk_from_sam/README.md`.

## Old Willow with a big lumpy willow (2026-12-17, job 2 of the hand-over)
Why: the willow in earlier paintings came from the prompt alone, because the blockout held a small stacked-cylinder oak, and the far diagonal road only came back with an edge guide that made the colour dull. Fix: build the tree in the blockout (`tools/segment/bench/mk_willow.py`, from `specgen.js` output). A root flare and a leaning, knobbly trunk that forks into two limbs (jag cylinders stacked with offsets), six uneven canopy lumps, and a ring of 16 hanging fronds (long narrow jag cylinders reaching near the ground) with a gap on the camera side so the trunk shows. Ground 3 times, outer plane flush but 1 cm lower (flush and coplanar z-fought: stripes in colour and edges), roads and kerbs to 120 m. Two heights: r50 (roads 50 cm, kerbs 10 cm) and r25 (25 cm, 5 cm).

Painted 8 ways on one pod, seed 101, depth 0.7 ending at 0.6, same prompt (angle words, "weeping willow with a gnarled trunk, uneven crown and long hanging fronds", benches, round bushes, rocks, paved path running out of the picture): road height r25 or r50, guide depth-only or depth plus edges 0.3, LoRA Ghibli-Art 1.0 ("art") or Ghibli-Art 0.6 plus Ghibsky 0.6 ("stack"). Pictures: project files `segmentation-bench/willow-repaint/sheet_willow_8.png` (and the single paintings, guides and specs).
- **Depth-only now works on this scene, all four ways** (r25 and r50, art and stack): high camera kept, the diagonal road is there and runs off the frame, no rim, no cut-off roads, a real weeping willow with a trunk and hanging fronds. The Q3 trick (edge guide 0.3) is no longer needed.
- **Edge guide 0.3 is worse**: colours go flat, the willow becomes a squat bush with the fronds as a skirt, the bench and rocks look blockout-like, and the lumpy crown shows its jag facets.
- **25 cm against 50 cm**: little difference; r25 stack has the best path (stone mosaic) and the most tree-like willow. Use 25 cm.
- **Art against stack**: art is a darker, stiffer, more "palm" crown with a grey cobbled path; stack is brighter, with a looser crown and richer stones. One seed, so a hint (job 3 does the second seed).
- Pod: RTX PRO 4000 Blackwell ($0.57/hr), first painting 144 s (model load), then about 80 s each (LoRA swaps); balance 2.39 to about 2.28, stopped, none running.

## Seeds and strength sweep (2026-12-17, job 3)
User asked for 2 to 3 seeds "to rule luck out". Same recipe on all three scenes: extended blockouts with roads 25 cm and kerbs 5 cm (`mk_ext3.py` for Market Square and Toads' Gate, ground x8; Old Willow is the rebuilt `mk_willow.py` one, ground x3), depth 0.7 ending at 0.6, angle words, object kinds and "runs out of the picture" in the prompt, no edge guide. Configs: Ghibli-Art 1.0 ("art", seeds 101, 202, 303) and the stack at Ghibli-Art + Ghibsky 0.6 ("s60", seeds 101, 202, 303), plus stack strengths 0.45 and 0.8 on seeds 101 and 202 (`sweep_paint.py`). 29 paintings (one Market Square s45 seed 202 file was cut off when the session restarted, not repainted). Sheets: project files `segmentation-bench/seed-sweep/sheet_<scene>.png` (rows art, s45, s60, s80; columns seeds 101, 202, 303). Judged by eye only: the CLIP and depth metrics need Hugging Face models the cloud can't download.

- **Seed matters more than LoRA.** Old Willow holds on every seed and config: high camera, weeping willow with fronds, road present (seed 202 and 303 draw the path as a Y junction, seed 101 as a bend). Market Square and Toads' Gate each have a seed where the structure slips, and it slips for both art and stack: Market Square seed 303 paints sand and grey asphalt roads (art and s60), seed 202 stack paints grey slab roads where art keeps cobbles; Toads' Gate seed 303 loses the gate (a plain wooden board) and seed 202 turns the timber cottages into planks. Seed 101 is the best seed on both scenes, so the earlier 101-only results were a lucky draw.
- **Stack against Ghibli-Art is a wash on structure.** Both lose the same seeds. On Old Willow the stack is brighter with a looser crown and a stone mosaic path; on Market Square seed 202 art was the better one. So "stack is the best all-rounder" holds for look on one scene, not as a robust win. Keeping the stack is fine (user's pick), but it is not safer.
- **Strength 0.45, 0.6, 0.8 barely differ.** 0.45 is a touch flatter and closer to the blockout, 0.8 is more sparkly and posterised, and on Old Willow seed 202 at 0.8 the diagonal road thins. No setting rescued a bad seed. Keep 0.6.
- **Practical rule:** one painting is not enough. Paint 3 seeds per scene and pick in the review queue (one pod session holds about 30 paintings), or reroll when SAM or a by-eye check finds a missing road or gate.
- Pod: RTX PRO 4000 Blackwell, 45 s a painting on Old Willow and Toads' Gate, 75 s on Market Square (bigger prompt or more guide detail), about 45 minutes. Balance 2.28 to 1.93 (about $0.35, under the $0.50 cap). The session restarted once mid-run and the pod kept billing for about 12 minutes before I noticed; stopped, none running.

## The other seven Wickwater scenes (2026-12-17, job 5)
Same recipe on Organ Courtyard, Hall Square, Lantern Avenue, Stair Alley, Reed Row Crossing, Dumpling Stand and Treaty Stone: extended blockout (`mk_ext4.py`: roads and kerbs to 120 m, outer plane 1 cm down, roads 25 cm, kerbs 5 cm; ground x3 for the two low wide scenes Organ Courtyard and Hall Square, x8 for the rest), render.gd plus edges.py, angle words by camera (high wide, low wide, close at raised eye level), every blockout object kind named, midday tail, stack 0.6/0.6, depth 0.7 ending at 0.6, no edge guide, seeds 101, 202, 303 (`ext4_paint.py`). 21 paintings, pictures in project files `segmentation-bench/ext4/` (`paint_sheet.jpg`: blockout, then seeds 101, 202, 303 per row).
- **Layout held on all 21.** Every road, every house cluster and each landmark (the six organ pipes, the committee hall, the dumpling stall, the treaty stone) is there on every seed. No blockout rim, road end or edge shows; the low scenes show a plain horizon.
- **Seed trouble was milder than on the first three scenes** (no lost road or gate). Weak ones, by eye at sheet size: Lantern Avenue seed 202 (asphalt road with a figure), Stair Alley seeds 101 and 303 (ground and roofs both red, so the alley reads as a field of roofs; 202 is the readable one), Dumpling Stand seed 303 (flat grey road, stall small), Treaty Stone seed 202 (invented writing on the stone, may be wanted).
- **Provisional picks, for the user to overrule in the review queue:** Organ Courtyard 202, Hall Square 101, Lantern Avenue 101, Stair Alley 202, Reed Row Crossing 101 (all three fine), Dumpling Stand 202, Treaty Stone 101.
- Not done: SAM floor or mask checks on these paintings (CPU, not asked), and rerolls (nothing was missing).
- **The board JSON was not reachable** (the project file `map-board/wickwater/board-wickwater-2026-12-16.json` is not in this account's project files, and this account's board database is empty). The blockout specs were rebuilt from `tools/map_board/specs/wickwater.json` with `tools/segment/bench/spec2board.js` (board.html's own spec import, then its `boSpec`): 75 scenes, object counts match the three scenes already done (Toads' Gate 14 walls, Old Willow 2 rocks and 4 bushes). Card ids differ from the board's, and any layout the user edited by hand on the live board is not in them, so a scene the user has since moved may differ from its blockout here.
- Pod: RTX PRO 4000 Blackwell, up 16:47 UTC, first painting 143 s, then 42 to 45 s each, 21 paintings in 18 minutes, stopped 17:05. Balance 1.88 to 1.71 (about $0.17, under the $0.30 cap). `desiredStatus` EXITED confirmed, no pod running.

## Money
Startup retries (a start command the pod did not understand, two quick deletes, one GPU type out of stock) about $0.06, the bench pod about $0.07, balance 3.72 to 3.59. The road test pod ran about 50 minutes, balance 3.59 to 3.30 (about $0.29); the round-2 pod about 15 minutes, balance 3.30 to 3.20 (about $0.10); the edge test pod about $0.07, balance 3.20 to 3.13; the willow pod about $0.04, balance 3.09; the diagonal-road pod about $0.09, balance 3.00. Every pod deleted, none running. Gotchas are in `recipes/comfyui.md`, "Driving RunPod from the cloud", item 15.
