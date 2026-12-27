# Recipe: the plank kit (houses, boats and props made by script)

Plank-and-post models written as Blender scripts instead of bought from Meshy (THE-350, a test, 2026-12-27). No credits and
no pod; a shack takes seconds. The user's verdict on the look is on THE-350: read it before making more or putting any in the game.

## Making some
`pip install bpy pillow` (Python 3.13; works in the cloud), then:
- `python3 tools/plank_kit/build.py all --out=/tmp/k`
- `python3 tools/plank_kit/build.py shack --out=/tmp/k --crook=1.6 --seed=4 --skin=teal --shape=tall --name=shack_teal`

| Setting | Does |
|---|---|
| `--crook` | how crooked, in one number: 0 nearly straight, 1 as designed, 2 about to fall over |
| `--seed` | deals other planks, sheets and patches |
| `--skin` | the colours of a house (`models.SKINS`): which wood, paint or tin each part wears |
| `--shape` | the main sizes of a house (`models.SHAPES`): every part works out where the walls and roof are from them |

Files: `atlas.py` paints the one 1024 px picture everything shares, `kit.py` holds the plank, sheet, tube and flat shape,
`models.py` has one function a house part (stilts, deck, wall, door, window, roof, awning, chimney, railing, net) and the models.

## Looking at them
- Beside other models: `tools/art3d/side_by_side.tscn` (`new-models.md`).
- Together on the water: `tools/plank_kit/dock.tscn`; it also needs `shack_teal`, `shack_mustard` and `skiff_coral` built into its `--dir`.

## Gotchas
- **Not in the game yet.** The .glb files aren't in `assets/`; the scripts remake them. Each file carries its own copy of the
  picture (about 105 KB): when they go in, share one material so a whole town costs one picture.
- **The ink line comes from the game, the lines between planks from the picture**: each plank row has dark edges painted in,
  so a new wood or paint needs them too (`atlas.edge`).
- **Bend last.** Build a house straight, then `lean()` moves all of it, so doors and windows stay on their walls. The deck and
  stilts are left out of it, so the feet stay where they were put.
- Good at: planks, tin, rope, barrels, boats. Not tried: soft shapes, creatures, anything with a face.
