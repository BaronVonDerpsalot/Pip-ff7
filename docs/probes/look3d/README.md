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
