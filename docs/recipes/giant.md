# The sleeping giant of the Broken Hills

A test (THE-451): one giant's head in one cliff, to settle whether he looks like part of the land. He stands north-east of The Divide, 90 m off the Quay road, and faces it. What he is for: `../plans/tidesend-wilds.md`, "The Broken Hills".

| What | Where |
|---|---|
| Makes him and his crag from the raw Meshy head, in about 10 s | `tools/giant/build.py <raw head.glb>`, then Godot's `--import` |
| What it writes | `assets/giant/`: `giant.glb`, `giant_base.png` (his paint, with the eye openings in its alpha), `crag.glb`, `crag.json` (where plants, the nest and the big oak go) |
| Breath, gaze, blinks, turning to Pip, the camera tipping up, plants | `scripts/towns/giant.gd`, added by `wilds.gd` |
| His paint, eyes and lids; the land | `scripts/towns/giant.gdshader`, `giant_land.gdshader` |
| Pictures: Pip's own view from the road to the chin, and free views | `scratch/giant/look.tscn` (`--pics=`, `--only=road,near,shut`). `left`, `right` and `under` have Pip there to be watched, and `film` is ten seconds of it, in about six minutes |

The raw heads aren't in the repo. All four, and the user's picture of him, are in account m35's project files, `giant/`; the one in use is `head-4-mossy-raw.glb`.

## Why he doesn't look stuck on
- **The land is made round him, not he put on it.** Cliff, soil and ground are one solid, and where it nears him it is drawn up over him (`grip`). `clear` and `chest` in `solid()` keep it off his face, ears and collar.
- **Soil is heaped round the collar** (`scarf`), roots run over soil and wool alike (`roots()`), and the same grass grows on both.
- **The same paint picture** is brushed over him and the rock, in the same light and haze.
- **Something whose size everybody knows** is beside him: an oak, toadstools, ferns.

## Watching Pip
Within 52 m (`CLOSE`) his eyes go to Pip, his head comes round after them and he smiles; past 62 m he lets him go, and the smile fades over six seconds. There are no bones or shape keys: `vertex()` in `giant.gdshader` turns everything above the collar about `neck` (`turn`) and pulls the corners of his mouth, his cheeks and brows up (`glad`). What sits on his head (the nest, the grass in his hair) hangs on `_head` in `giant.gd`, which turns with it.

## Another head
1. Run `build.py` with it once to see that it loads, then `scratch/giant/flat.py` (front and side with a grid) for where the collar, ears and beard are, and set the heights in `build.py` by it. The smile's places in `vertex()` and the height his neck turns at are read off the same grid.
2. `scratch/giant/eyes.py` shows both eyes flat with a grid. Draw `EYES` in `build.py` round the openings, and set `eye_right` and `eye_left` in `giant.gdshader` and the 0.166 in `giant.gd`'s `_eye_height` to their middles.
3. Build, run `python3 tools/art/model_textures.py --check` for `assets/giant`, import, and take `near`, `chin`, `shut` and `aside`.

## Gotchas
- 2027-01-01: words alone took three heads and 90 Meshy credits and never got his face. The user's own picture of him, cut out on white with the tree and soil gone, got it in one (30 credits, image to 3D, latest and meshy-n1), with the moss modelled on.
- 2027-01-01: Meshy digs a pit for each pupil. It can't be seen in an open eye, but throws a shadow on a lid drawn over it, so `round_eyes()` fills it in.
- 2027-01-01: Pip's camera looks down and could not see a face 25 m up. `_heads_up` in `giant.gd` tips it up as Pip walks towards him, no further than keeps Pip in the picture.
- 2027-01-01: the ground before him rises about a metre at 12 m out, which hid the collar. He is stood a metre proud of it (`SUNK`).
- 2027-01-01: `wilds.tscn -- --check=country` runs Pip at everything and calls the crag's side "stuck", so it asks `Giant.is_cliff` first.
- Not measured: the frame rate near him on the laptop. He is 30,000 triangles and his crag 47,000.
