# Recipe: the plank kit (houses, boats and props made by script)

Tidesend's plank houses, boats and dock props, written as Blender scripts instead of bought from Meshy (THE-350, from
2026-12-27). No credits and no pod; a house takes seconds. The user's verdicts on the look are on THE-350.

## Making some
`pip install bpy pillow` (Python 3.13; works in the cloud), then:
- `python3 tools/plank_kit/build.py all --out=/tmp/k` (every model), or `street` for what the test street shows
- `python3 tools/plank_kit/build.py shop --out=/tmp/k --crook=1.6 --seed=4 --skin=teal --on=land --name=shop_teal`

Houses: `shack two_storey corner shop row lookout grand privy hut boathouse winch_house houseboat`.
Props: `skiff barrel crate lamp_post signpost crab_pot jetty`.

| Setting | Does |
|---|---|
| `--crook` | how crooked, in one number: 0 nearly straight, 1 as designed, 2 about to fall over |
| `--seed` | deals other planks, sheets and patches |
| `--skin` | a house's colours: `grey teal mustard coral brown cream` (`parts.SKINS`) |
| `--on` | `water` (stilts) or `land` (short stumps, with grass round them). Stilts only in the water (DECISIONS, 2026-12-16) |

Files: `atlas.py` paints the one picture everything shares; `kit.py` has the plank, sheet, tube, flat shape and leaves; `parts.py`
the house parts; `houses.py` one function a house; `models.py` the boats and props.

**A new house** is a function in `houses.py`: `stilts` and `deck`, then one `wing()` for each box, with a roof line (`gable`, `flat`
for a floor with another on top, `barn`, `arch`, or your own points; a lean-to is two points) and a `fill` that hangs the doors
and windows on it, then `lean()` over the lot. Add its name to `HOUSE_FNS`.

## The painted look
The user, on the first version: "not particularly Ghibli...y". What brought it nearer the painted concepts:
- **Calm surfaces.** One wall colour and one roof a house, with a stray board in sixteen. The patchwork was the loudest thing wrong.
- **Little grain.** The game's fill shows the picture with no smoothing, so fine lines turn to scratches. Broad washes and few nicks.
- **Warm brown lines**, never black, and painted light: damp green at the foot of each wall board, purple shade under the eaves (`_up` rows).
- **Something growing:** flower boxes, a vine, moss on the tin, grass at the feet.

## Looking at them
- One by one: `tools/art3d/side_by_side.tscn` (`new-models.md`). Look from `--yaw=30`, `-35` and `160`: backs show what fronts hide.
- Together: `tools/plank_kit/street.tscn` (command in the script), `--view=street` or `boats`.

## Gotchas
- **Not in the game yet.** The .glb files aren't in `assets/`; the scripts remake them. Each carries its own copy of the picture
  (about 145 KB): when they go in, share one material so a whole town costs one picture.
- **Budgets:** houses are 2,400 to 8,400 triangles and the grand house 10,100, against 8,000 for a house and 12,000 for a landmark.
- **Bend last.** Build straight, then `lean()`, so doors and windows stay on their walls. The dark box behind the planks is cut into
  rows for this: as one flat piece it poked out through the boards of a tall leaning wall.
- Not tried: soft shapes, creatures, anything with a face.
