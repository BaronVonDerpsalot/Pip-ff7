# Washing Lane, Reed Row's landmark (THE-321)

Four 8.6 m masts round the square with nine lines of washing between them, plus a low line on the board's own two posts, reed bundles, tubs and baskets. Code: `scripts/landmarks/washing_lane.gd`, `washing.gdshader` (cloth and lines) and `washing_wood.gdshader` (the rest). It is made with the square from `scripts/dressed_shapes.gd` (`"RR.d1/block"`), so it streams in and out with it and `district_3d.gd` has no hook.

- **Cost:** the cloth and lines are one MultiMesh, the wood one mesh with its colours on its corners, and one ink twin. Shadows draw the first two again. Four or five draw calls in every view checked, two on Low, where it hangs still with no shadow or ink.
- **Tune it:** `MASTS`, `LINES` (from, to, height, dip), `KINDS` (size, how much wind, how often), `COLOURS`, `BUNDLES`, `TUBS`, `BASKETS`. The shapes are cut out in the shader (`cut`).
- **Check it:** `tools/landmark_probe/probe.tscn`: the three ways in and the two story people stay reachable. With `--out=` it takes each view and prints its draw calls without and with.

## Another district's landmark
The same way fits any square with a board shape to hang it on: one node, one mesh with vertex colours, one MultiMesh for whatever moves, a row in `DressedShapes.AS`. The others wait for the user's yes (`docs/plans/district-looks.md`).

## Gotchas
- 2026-12-23: the camera stands 17 m behind Pip, outside a square he is in the middle of. Anything hung round the rim is between them, so it has to thin out nearer than Pip (`clear_to`), not only nearer than the bunting's 9 m. `IN_SHADOW_PASS` keeps its shadow whole.
- 2026-12-23: from a street away the top of the picture is about 9 m up, so a landmark's height above that is wasted on Pip's camera.
- 2026-12-23: cloth facing away from the sun came out grey. A little emission by day (`LIT_THROUGH`) reads as light through it.
