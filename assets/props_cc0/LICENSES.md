# CC0 props (THE-198)

Every file under `assets/props_cc0/` is public domain (Creative Commons CC0 1.0), so no credit is required. Credit is given anyway, because it is polite and because it records where each came from.

Source: Poly Haven (https://polyhaven.com), whose licence page says all its 3D models, textures and HDRIs are CC0 (https://polyhaven.com/license). Fetched through its public API on 2026-12-19 by `tools/fetch_polyhaven.py`. Only the 1k glTF's colour texture is kept, shrunk to 512 px, because the toon shader reads nothing else.

| Folder | Model (Poly Haven id) | Triangles in original | Artist |
|---|---|---|---|
| polyhaven/wooden_crate_01 | Wooden Crate 01 | 6576 | James Ray Cock |
| polyhaven/wooden_crate_02 | Wooden Crate 02 | 5176 | James Ray Cock, Jurita Burger |
| polyhaven/wine_barrel_01 | Wine Barrel 01 | 10820 | James Ray Cock |
| polyhaven/wooden_bucket_01 | Wooden Bucket 01 | 5116 | James Ray Cock |
| polyhaven/wicker_basket_02 | Wicker Basket 02 | 17850 | Kuutti Siitonen |
| polyhaven/planter_box_01 | Planter Box 01 | 8094 | James Ray Cock |
| polyhaven/painted_wooden_bench | Painted Wooden Bench | 630 | Kirill Sannikov |
| polyhaven/painted_wooden_stool | Painted Wooden Stool | 676 | Kirill Sannikov |
| polyhaven/painted_wooden_table | Painted Wooden Table | 600 | Kirill Sannikov |
| polyhaven/wooden_table_02 | Wooden Table 02 | 196 | Serhii Khromov |
| polyhaven/wooden_lantern_01 | Wooden Lantern 01 | 8321 | James Ray Cock |
| polyhaven/vintage_oil_lamp | Vintage Oil Lamp | 7208 | Monsta3D |
| polyhaven/planter_pot_clay | Planter Pot Clay | 3080 | Amal Kumar |
| polyhaven/jug_01 | Jug 01 | 5770 | Kuutti Siitonen |

Rules for adding more: CC0 only. No CC-BY unless credit handling is in place, no paid packs. Record each model here with its licence source.

Other CC0 sources checked on 2026-12-19: Quaternius (CC0, but its packs are Google Drive FBX/OBJ/Blend downloads, so they need the PC browser route in `docs/recipes/godot.md`), Kenney (already used, refused from the cloud), Poly Pizza (refused from the cloud, and mixes CC0 with CC-BY per model).


## Quaternius Medieval Village MegaKit (THE-218, Reed Row house trial)

`quaternius_village/` holds 29 pieces of the **Standard (free) pack** of Medieval Village MegaKit by Quaternius, licence **CC0 1.0** (public domain, credit optional but given). Checked 2026-12-20 in three places: the pack's itch.io page ("Asset license: Creative Commons Zero v1.0 Universal", https://quaternius.itch.io/medieval-village-megakit), the pack page on https://quaternius.com/packs/medievalvillagemegakit.html ("License CC0"), and `License_Standard.txt` inside the zip ("CC0 1.0 Universal (CC0 1.0) Public Domain Dedication"). Downloaded from the itch page's free download (the cloud proxy lets itch.io through; the zip is 153 MB and stays outside the repo).

Only the glTF pieces used by `scripts/kit_house.gd` are kept, packed into `.glb` with their textures dropped (`tools/free_kit/pack_glb.py`): the toon fill paints plaster, tiles and timber itself. Walls (plaster, windows, round door), corner posts, six gable roofs, chimney, shutters, balcony, crate, wagon, overhang and three gable fronts; only walls, corners, roofs and the chimney are used so far.

Kenney's Fantasy Town Kit (CC0, already in `assets/fancy_world/town/`, see `assets/fancy_world/CREDITS.md`) supplies the stalls, fences and hedges Reed Row already uses; nothing new was taken from it.

## Stylized Nature MegaKit (standard, free), Quaternius, CC0 1.0
`assets/nature_kit/`: 22 pieces (grasses, clover, flowers, bushes, fern, pebbles, rocks, mushroom) with their textures downscaled to 512 px. Source: https://opengameart.org/content/stylized-nature-megakit (licence text in `assets/nature_kit/LICENSE.txt`). Scattered by `scripts/district_3d.gd` (`_scatter_tufts`).
