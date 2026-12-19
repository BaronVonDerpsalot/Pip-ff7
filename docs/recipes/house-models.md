# House models (3D-first)

How a Wickwater-style house goes from idea to a recolourable model. Tool split: TRELLIS.2 on RunPod for houses and other big simple shapes, Meshy t2.5 + n1 for characters and small detailed props. No house kits: one model per type, recoloured per district (THE-186).

## 1. Concept (THE-187)
`python3 tools/houses/houses.py concepts --pod <podId> --out <dir> [--types single,row,shop,stilt,inn] [--seeds 7,8,9]` (FLUX + Ghibli Art LoRA over the pod's proxy, about 30 s a concept on a free 4090).
The prompt rule, built into `RULE` in the script:
- one subject on white, flat colours, sparse dark red-brown strokes (the goose look);
- **the roof is plain tiles of one flat colour, the wood trim is a clearly different hue** (Wickwater: jade-green roof, vermilion trim, cream walls), so the recolour shader's two hue windows never overlap;
- no awning folds, cloth, banners, signs, antennas or plants on the roof.
Gotchas (2026-12-18): FLUX has no negative prompt, and "no trees, no grass" adds trees. The LoRA keeps drawing a small grass-and-stone base and trees round the house whatever the wording; "stands alone on a thin flat plinth" cut the clutter a little. The base is baked into the model, so crop or accept it, and the roof window also catches grass a little. A "chimney" in the prompt brings a TV antenna. Roll 4 seeds, take the cleanest silhouette.

## 2. Model, TRELLIS.2 (THE-188)
`python3 tools/houses/houses.py pick --pod <podId> --concept <png> --name <name> --out <dir> [--seeds 11,22,33]` runs the ComfyUI template `3d_pixal3d_trellis2_image_to_model` (read from the pod at `/templates/`) once per seed, saves each GLB and scores it (`trimesh`: open-edge fraction and loose shells, a ragged roof scores high). `<name>_pick.json` names the best seed. Look at the sheet before trusting the score (`tools/houses/glb_sheet.gd`; each cell needs `own_world_3d`, or models from other cells show through and look identical).
About 4 minutes a seed on an idle 4090, about $0.05; on a shared pod with a queue it was about 10 minutes. Drop the metallic-roughness map afterwards (`tools/the177/shrink_glb.py` on the look-spike branch).

**First result (2026-12-18, Wickwater single house, flared stacked jade roof):** TRELLIS.2 failed all three seeds (11, 22, 33): the roof came out as ragged, torn folds with a glossy sheen, and the upper windows shattered. Meshy t2.5 + n1 from the same concept was clean, with a crisp tile roof, trim and doors. So for Wickwater's curved-eave roofs use Meshy; keep TRELLIS for plain boxy shapes (wells, carts, plain gabled houses) and re-test it there. The roof-score in `houses.py pick` ran out of memory in the 8 GB cloud box (trimesh splitting a 20k-face textured mesh): run it on a decimated copy, or skip it and judge the sheet. Sheets: project files `houses/wick_single_meshy_vs_trellis.jpg`.

## 3. Model, Meshy
**Rule (the user, 2026-12-19): start every Meshy job from a RunPod-made reference image** (FLUX + the Ghibli Art LoRA, section 1), so the model matches the Wickwater look. Image to 3D, t2.5 geometry, n1 texture, 15 credits, remesh target about 20k; crop or slice the baked base afterwards.
What happened without it (2026-12-19, THE-195): 21 models were made from text prompts alone (t2.5 preview 5 + meshy-7 2k texture 10, 15 each, no PBR) to dodge the LoRA's baked trees and ground. They came out clean, with no trees, but a thin grey ground slab stays under some, and they look slightly out of place beside the concept-led Wickwater set. Text-only also gave one long hall for a "row of three townhouses" and a single bead for "bead necklace": say it in the reference image, not the words. Meshy text and image jobs both leave a ground slab on some models; cut it in code.
Committed set (shrunk to 1024 px JPEG with `tools/the177/shrink_glb.py in out 1024 85`, 18 MB for 21 models): `assets/houses/<region>/`, `assets/creatures/baddies/` (T-pose except the crawler), `assets/props/costume/`. Full-quality 2k originals: project files `meshy-batch/glb/`. Dropped as weak: wick_row, beads, tea house, glasses (never made).
The coordinator runs Meshy (the account on the cloud connector); a thread without the Meshy tools writes a batch file and hands it over.

## 4. Recolour and scale (THE-186)
`scripts/town/house_model.gd` (`HouseModel`, a Node3D with exports) and `scripts/town/house_recolour.gdshader`. Set `model`, then edit in the editor or at run time: roof and trim hue shift, saturation and value, wall tint, `house_scale`, plus presets in `HouseModel.PALETTES` (`apply_palette("plum_roof")`). `source_roof_hue` and `source_trim_hue` say which colours are baked in (0.40 jade, 0.03 vermilion). Probe: `tools/houses/recolour_sheet.tscn` renders every palette on one sheet.

## 5. Polycount, facing and the outline (THE-185, THE-184, THE-183; 2026-12-19)
- **Cut a heavy model:** `python3 -I tools/town3d/decimate_glb.py in.glb out.glb <target triangles>` (needs `pip install meshoptimizer numpy`). It keeps UVs and the texture (attribute-aware simplifier). The six `assets/town3d` buildings went from 30,000 to 7,000 to 9,000 triangles; Market Square's frame primitives fell from 1.107M to 0.47M (`PROBE_INFO`, headless GL). The originals are in git history before THE-185. Every placed house also draws an ink-line twin, so triangles count twice.
- **Gotcha:** a model whose vertices are split by normal alone (the shop) stalls near 18k triangles; the tool welds those and averages normals, then reaches the target. The package's own wrapper crashes on a Python float, so the tool declares the C signature first.
- **Facing:** `tools/town3d/facing_sheet.tscn` renders each model from four sides so the door can be read off. All six `town3d` models and the four Wickwater houses have their door on +Z in Godot, so "front is +Z" was right. `FRONT_YAW` in `scripts/market_square_look.gd` is where an exception goes. `--probe-facing` on `scenes/market_square_look.tscn` prints PASS/FAIL for each building's front against the square's centre.
- **Tower:** placed in the Market Square probe at `TOWER_POS`, 17 m tall, behind the north-east houses.
- **Outline:** the Meshy textures carry ink on timber, windows and edges inside the model, not round the silhouette. The hull line (0.035 m plus 0.0011 per metre of distance) only shows outside the silhouette and is about 2 px at the default camera, so it does not double the baked lines. No change was needed; `--nohull` on the look scene is the A/B.
