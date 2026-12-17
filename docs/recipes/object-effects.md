# Recipe: per-object motion effects (ObjectFxLayer)

One reusable layer per kind of painted object (all trees, all lanterns...), driven by that kind's mask. Survey, effect list, limits and what was and wasn't judged: `docs/plans/object-effects.md`. Working example: `scenes/object_fx_test.tscn` (Pond Square painting, five layers; T swaps the trees to wind ripples).

## Add to a screen
1. Have a mask PNG per kind, packed as R = mask, G = 0 at each object's top to 1 at its bottom, B = random per object (`tools/object_fx/make_masks.py` shows the packing; its colour-rule masks are only stand-ins, real ones come from SAM 3 per-object masks). Put them in `assets/screens/<screen>/fx/`.
2. Under the screen root, right after `Background` and before `World`, add a node with script `scripts/object_fx_layer.gd` (`ObjectFxLayer`) per kind. Set `kind` (WATER, FOLIAGE, CANOPY for leaf ripples, LANTERN, CLOTH, GRASS) and `mask`; lanterns also take `halo` (a blurred copy of the mask). It copies the painting, size and place from `Background`.
3. Tune on the node: `amp` (pixels), `speed`, `pattern_scale`, `glint`, `strength`; `pulse` 0..1 makes lanterns follow a clock (the Organ's snore). The defaults (-1) are per-kind presets.
4. Run the scene and look. Test with `amp` and `glint` 0: the layer must reproduce the painting exactly.

## Gotchas
- **A layer is a full-screen draw** (2026-12-17): fine for a handful; with many kinds, cut each to its mask's bounding box.
- **Hide-Pip shapes draw the painting, not the layers**: an effect behind a shape that hides Pip shows through.
- **A new copy needs an import before running** (2026-12-17): without `--import`, autoload scripts fail to parse (`DebugMenu` not declared) and the scene is blank.
- **The test scene turns off content scaling** (2026-12-17): the project's stretch settings otherwise shrink the 1344x768 painting.
