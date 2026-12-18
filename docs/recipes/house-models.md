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
`python3 tools/houses/houses.py pick --pod <podId> --concept <png> --name <name> --out <dir> [--seeds 11,22,33]` runs the ComfyUI template `3d_pixal3d_trellis2_image_to_model` (read from the pod at `/templates/`) once per seed, saves each GLB and scores it (`trimesh`: open-edge fraction and loose shells, a ragged roof scores high). `<name>_pick.json` names the best seed. Look at the sheet before trusting the score (`tools/houses/glb_sheet.gd`).
About 4 minutes a seed on an idle 4090, about $0.05; on a shared pod with a queue it was about 10 minutes. Drop the metallic-roughness map afterwards (`tools/the177/shrink_glb.py` on the look-spike branch).

**First result (2026-12-18, Wickwater single house, flared stacked jade roof):** TRELLIS.2 failed all three seeds (11, 22, 33): the roof came out as ragged, torn folds with a glossy sheen, and the upper windows shattered. Meshy t2.5 + n1 from the same concept was clean, with a crisp tile roof, trim and doors. So for Wickwater's curved-eave roofs use Meshy; keep TRELLIS for plain boxy shapes (wells, carts, plain gabled houses) and re-test it there. The roof-score in `houses.py pick` ran out of memory in the 8 GB cloud box (trimesh splitting a 20k-face textured mesh): run it on a decimated copy, or skip it and judge the sheet. Sheets: project files `houses/wick_single_meshy_vs_trellis.jpg`.

## 3. Model, Meshy
Image to 3D, t2.5 geometry, n1 texture, 15 credits, remesh target about 20k. The coordinator runs it (the account on the cloud connector).

## 4. Recolour and scale (THE-186)
`scripts/town/house_model.gd` (`HouseModel`, a Node3D with exports) and `scripts/town/house_recolour.gdshader`. Set `model`, then edit in the editor or at run time: roof and trim hue shift, saturation and value, wall tint, `house_scale`, plus presets in `HouseModel.PALETTES` (`apply_palette("plum_roof")`). `source_roof_hue` and `source_trim_hue` say which colours are baked in (0.40 jade, 0.03 vermilion). Probe: `tools/houses/recolour_sheet.tscn` renders every palette on one sheet.
