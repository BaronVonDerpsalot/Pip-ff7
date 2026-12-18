# THE-177: 3D-first look spike (Market Square)

Run `scenes/market_square_look.tscn` (same keys and flags as the market3d probe; `--kenney` shows the old houses for a side by side). Sheets here: `sheet_vs_painted.jpg` (painted bg, 3D, 3D + paint pass, golden low), `sheet_look.jpg` (3D vs Kenney and other cameras), `sheet_meshy.jpg` (the six buildings).

## Done
- 6 Meshy buildings (house_a, house_b, shop, inn, stall, tower) in `assets/town3d`: Ziva painted concept, `image_to_3d` Meshy 7.5 + n1, 30 credits each = 180 of the 300 cap (balance 854 to 674). The tower is made but not placed yet.
- Painted cobble ground tile and painted sky panorama in `assets/generated/the177_*`; new toon shader kind 8 lays a painted tile in world space.
- Compatibility renderer on the PC (GTX 1050 Ti Max-Q): 60 fps at 1920x1080, 628 draw calls. Forward+ the same. Buildings are heavy (about 1.1M primitives with all six); they need remeshing or smart topology before a full Wickwater.

## Not done / open
- Grass and dirt painted tiles (still the shader's flat green and tan). Foliage is still the Kenney trees and bushes.
- Concepts here came from Ziva, with no ink strokes; the goose, ox and foreman look has sparse dark red-brown strokes baked in. The user prefers FLUX + Ghibli LoRA concepts on RunPod; redo the buildings that way before any full roll-out.
- Screen-reading painterly or outline shader trial not started; the existing Kuwahara paint pass (PgDn) is what the sheet shows.
- Some buildings face the wrong way (their front is guessed as +Z).

## Findings, 2026-12-18 (concepts on RunPod, TRELLIS.2 vs Meshy)
Sheets: `sheet_flux_concepts.jpg` / `sheet_flux_meshy.jpg` (FLUX concepts and their Meshy models), `sheet_trellis.jpg`, `sheet_trellis_matte.jpg`, `grid_bakery.jpg`, `grid_townhouse.jpg`, `stall_trellis_vs_meshy.jpg`, `ice_trellis.jpg`, `ice_meshy_parts.jpg`, `house_tint_test.jpg`.
- **Concepts:** FLUX + Ghibli-Art LoRA on RunPod (`tools/the177/concepts.py`), then Meshy t2.5 + n1 (15 credits a model, 120 for the 8). The ink-stroke look carries through. Keep Meshy for characters (T-pose) and for small detailed props (stall: fruit, bread and baskets stay separate objects).
- **TRELLIS.2 on the pod** (native in ComfyUI 0.45, `tools/the177/ui2api.py`): about 3 to 4 minutes a model on a 4090, about $0.05, 20k triangles and a 2k texture. Good for big simple shapes (houses, well, cart, ice creams as singles). Poor for small detailed props: fruit comes out as soft blobs at any texture size.
- **Shine:** TRELLIS exports a metallic-roughness map that makes it glossy; `shrink_glb.py` drops it and sets metallic 0, roughness 0.9. Subtle in plain lighting, invisible under the toon shader.
- **Ragged roofs:** mostly the seed. Remesh 1280 did not help (seed 7 got worse). Run 3 seeds and keep the one with a solid roof. Pixal3D gives cleaner awnings but torn walls, so it is not better overall.
- **One-sheet Meshy then split** (`split_parts.py`): the lollies shattered and only the cones were usable, with 120 to 700 px of the shared 2048 atlas each. Singles through TRELLIS are better for props like ice creams.
- **Recolour:** a hue-window shader on the baked albedo (`tint_test.gdshader`) shifts roof and trim colours cleanly, so one Meshy house gives many variants. Needs roofs that differ clearly from the brown trim (the red townhouse roof overlaps it a little). House kits were judged not worth it: about 17 houses (3.5 regions x about 5 types) at about 15 credits is about 260.
- **Pod pitfalls:** ComfyUI listens on 127.0.0.1:18188 inside the pod (8188 is the auth proxy). `/root` is wiped when a pod is stopped and started again. `exec-pod` returns one command per call, 25 s max, and about 1 MiB of stdout, so files come off as base64 parts; run long jobs with `setsid nohup`.

## THE-181 / THE-182: painted ground and foliage (2026-12-18)
Sheet: `the181_182_before_after.jpg` (Market Square, same cameras, before and after), `the181_tile_swatches.jpg`, `the182_foliage_concepts.jpg`. Run `scenes/market_square_look.tscn`; `--flat-ground` brings back the old ground, `--kenney` the whole old look.
- **Ground:** FLUX + Ghibli-Art (`tools/look3d/flux_batch.py tiles2`) paints a *scene* when asked for a texture. What worked: prompts that say "extreme close-up, the whole frame is one uniform surface, no horizon, no trees", then crop the clean centre 60% (the edges grow foliage) and wrap-blend it with `seamless.py`. Grass and dirt tiles are in `assets/look3d/ground/`; shader kind 9 in `m3d_toon.gdshader` lays the tile twice (second copy turned and rescaled, mixed by slow noise) so a big lawn doesn't show repeats. Cobble swatches ghosted when blended, so the older cobble tile stays.
- **Foliage concepts** (white background, one subject) came out clean on the first try: round, tall and crooked tree, bush, hedge, grass tuft, reeds.
- **TRELLIS.2 is wrong for leafy canopies.** The round tree came out as a trunk plus a single torn sheet carrying a picture of leaves (8k tris). Thin foliage has no solid shape for it to find. The bush run was still queued behind the houses thread when this was written, so bushes are untested.
- **What shipped instead:** the concepts cut out on transparency (`cutout.py`) and stood up as single quads (`foliage_card.gdshader`, Y-billboard for trees, bushes, tufts and reeds, fixed for hedges). 2 triangles each, no outline pass, painted ink lines stay as painted. Market Square draw calls went 381 to 285. Cards read well from the game camera and the low cam; seen from straight above they are flat (the orbit cam shows it), so a top-down camera would want crossed cards or real models.
- Still the old way: the ring of sphere bushes round the fountain.
