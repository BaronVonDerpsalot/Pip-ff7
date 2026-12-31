# Recipe: rocks, gravel, shrubs and scruffy bits in a Tidesend district

Strews a district's bare ground from a short list of ingredients. First used in The Divide (THE-388, 2026-12-31). Code:
`scripts/towns/town_scatter.gd`. Everything is made by script: rocks are cut on the spot in the cliff's own stone, gravel is painted by the
ground's shader, and the shrubs come from `tools/plank_kit/scatter.py` (`assets/houses/scatter/`).

## Give a district some
Two things in its script (see `the_divide.gd`):
1. `_scatter()` returns how many of each go on a hectare of dry ground. Leave out what it shouldn't have; `{}` is nothing at all.
2. `_strew(kit)` as the last line of `_stand_houses()`, when every house, stall and hut has its plot.

| Ingredient | What it is | Where it likes to be |
|---|---|---|
| `outcrops` | two to four big rocks leaning together, with stones and a bush | under a cliff, by water, beside streets, on slopes |
| `boulders` | one rock, about Pip's size | the same |
| `stones` | a handful of small ones | the same |
| `gravel` | a patch 3 to 6 m across, with pebbles; no grass grows there | under a cliff, on the shore, at the edge of a street |
| `bushes`, `ferns` | round bushes in ones to fours; ferns in drifts | near trees |
| `gorse`, `scrub`, `flowers` | spiky with yellow flowers; dry twigs; wild flowers | open sunny ground |
| `driftwood` | a log | the waterline |

The Divide: `outcrops` 7, `boulders` 22, `stones` 30, `gravel` 19, `bushes` 46, `gorse` 14, `scrub` 18, `ferns` 14, `flowers` 10, `driftwood` 5.
Fewer than about half of those can't be seen in the tall grass. A new plant is one entry in `PLANTS` and one `_strew` line.

**Drawn on the map** goes in as well, whatever the recipe says: shapes on the layers `gravel` and `thicket`, and pins of kind `boulder` with a radius
`r` in metres. A boulder drawn there is put exactly there, so keep it off the streets yourself.

## What it keeps clear
Streets, squares, the race and its short cut, doorsteps, cave mouths, the ends of climbs, and whatever `TownDressing` was told to keep clear. It draws
its own random numbers and comes last, so nothing that already stood there moves. A rock over half a metre high is solid and gets a plot on
`TownGround` with `"rock": true`, so grass, villagers and trails go round it; the house builder and the small map skip those plots.

## Check it
- `scratch/scatter/check.tscn` (headless, `-- --only=rocks`): pushes Pip at every rock from six sides, and measures the race against them. `--only=low`
  (or `mid`, `high`, `freed`) runs every road. `--bare` does the same with nothing strewn, to tell whose fault a failure is.
- `scratch/divide_land/layout.tscn` before and after: no model may move.
- The town's own checks (`--check=land`, `rest`, `quest`, `folk`, `shop`, `trouble`), and `tidesend.tscn -- --check`.
- Pictures and cost: `scratch/scatter/look.tscn`, with and without `--bare`. The Divide pays 1 to 4% more triangles and 3 to 7% more draw calls.

## Gotchas
- 2026-12-31: `--check=low`, `mid`, `high` and `freed` fail "runs them all without snagging" at (24.6, 219.5) on the causeway with nothing strewn too.
  Two more old snags: (21.3, 118.7), and (92.7, 198.5) when freed. The path finder doesn't know about something solid that stands there.
- Compare costs only between `--bare` and not, in the same build. Two runs on different days differed by 10% from villagers and grass alone.
- A ternary of two array literals isn't typed: `var a: Array[Vector2] = [..] if x else [..]` fails when it runs. Use two typed constants.
- A plot has to be as wide as the rock's hull (`r * 2.15`), or the path finder sends people into its corners.
