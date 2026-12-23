# District landmarks (THE-321)

One tall thing you know each district by. They share a base, `scripts/landmarks/landmark.gd`: one mesh with its colours on its corners (`_make`), one MultiMesh for whatever moves, one ink twin, and the round spots Pip walks round (`solids`).

| Where | What | Script (in `scripts/landmarks/`) |
|---|---|---|
| Washing Lane, Reed Row | washing on four masts | `washing_lane.gd` |
| Organ Courtyard | three ranks of brass pipes | `organ_pipes.gd` |
| Market Square, Lantern Market | a tree of paper lanterns, lit at night | `lantern_tree.gd` |
| Bandstand Green | a maypole | `maypole.gd` |
| Hall Square, Committee Hall | flagpoles at each road's mouth | `hall_flags.gd` |

- **Where in the square:** `town_landmarks.gd` takes the free spot nearest the one asked for, off the roads and clear of everything built before it. Washing Lane is the exception: it hangs on the board's own posts, from `scripts/dressed_shapes.gd`.
- **Cost:** 5 draw calls each at most, 2 on Low, where they stand still with no shadow or ink. The pipes cost 6 or 7 in the views checked, because there are three ranks.
- **Check it:** `tools/landmark_probe/probe.tscn`: each one is up and every road out is open. With `--out=` it takes each view without and with, and prints the draw calls.
- **Add one:** a script that extends `Landmark`, a line in `TownLandmarks`, a view and a row in the probe.

## Washing Lane
Four 8.6 m masts round the square with nine lines of washing between them, plus a low line on the board's own two posts, reed bundles, tubs and baskets. **Tune it:** `MASTS`, `LINES` (from, to, height, dip), `KINDS` (size, how much wind, how often), `COLOURS`, `BUNDLES`, `TUBS`, `BASKETS`. The shapes are cut out in `cloth.gdshader` (`cut`).

## Gotchas
- 2026-12-23: the camera stands 17 m behind Pip, outside a square he is in the middle of. Anything hung round the rim is between them, so it has to thin out nearer than Pip (`clear_to`), not only nearer than the bunting's 9 m. `IN_SHADOW_PASS` keeps its shadow whole.
- 2026-12-23: from a street away the top of the picture is about 9 m up, so a landmark's height above that is wasted on Pip's camera.
- 2026-12-23: cloth facing away from the sun came out grey. A little emission by day (`LIT_THROUGH`) reads as light through it.
- 2026-12-23: nothing 5 m wide fits between two roads on Bandstand Green's south side, because of a game stall and Tuppence's spot. When the search finds no room it warns "No room for the landmark" and leaves it out, so run the probe after adding anything to these squares.
- 2026-12-23: the lanterns take 4 s to come on (`LIGHTING_UP`), so a night picture has to wait longer than that.
