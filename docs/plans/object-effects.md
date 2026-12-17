# Per-object motion effects: one shader per kind of object (2026-12-17)

The idea: SAM 3 already cuts a painted scene into typed masks (tree, lantern, water...). Each kind that repeats across scenes gets **one** reusable Godot effect, applied to every mask of that kind, so a new scene costs a mask, not a new job. Pictures and a clip: project files `object-fx/` (`object_fx_demo.mp4`: 2 s plain painting, then effects on; `object_fx_frames.jpg`; `stand_in_masks.jpg`).

## What repeats (survey of the Wickwater spec, `tools/map_board/specs/wickwater.json`)
75 scenes in the spec (the board says 74). Counted from each scene's blockout `props` line and the words in its art prompt, so a scene counts once per kind. Nothing is painted for most scenes yet, so these are plans, not measurements.

| Kind | Scenes | Evidence | Effect | Fit |
|---|---|---|---|---|
| Lanterns and lamps | about 55 | 41 prompts say "lantern", 52 scenes have `lamp` props (133 lamps) | flicker, halo, and a pulse that follows the Organ's snore clock | **best**: brightness only, nothing behind it is revealed |
| Bushes, reeds, grass | about 30 | `bush` in 23 scenes (83 objects), "reed" in 12 prompts | wind ripple across the tufts | good but quiet |
| Water (pond, canal, puddle) | about 25 | "pond" 15, "water" 10, "canal" 5 prompts; 3 `pond` blockouts | slow wobble plus glints | good where the water is a clean mask |
| Cloth: bunting, awnings, washing | about 15 | "bunting" 10, "awning" 3, "washing" 2, "cloth" 3 | wave pinned at the top edge | works for flat cloth, weak for thin lines |
| Steam | 11 | "steam" in 11 prompts | not built: particles from a chimney or pot mask, not a displacement | next |
| Trees | few | `tree`/`oak` props in only 4 scenes (background trees are in more) | leaf shiver and tilt | small payoff in Wickwater |
| Crates, fences, benches, rocks, stalls | many | 24, 19, 13, 12, 9 scenes | none: they don't move | n/a |

The older `motion-survey.md` reaches the same ranking (lanterns first) and already covers Flow clips for big water; this plan is the cheap per-mask layer under that.

How to use it in a screen: `docs/recipes/object-effects.md` (`scripts/object_fx_layer.gd`, one node per kind).

## What was built
- `scripts/object_fx.gdshader`: one shader, five effects picked by `effect` (0 water, 1 foliage, 2 lantern, 3 cloth, 4 grass), each with `amp`, `speed`, `scale`, `glint`, `strength`; lantern also takes `pulse` (0 to 1 from a clock) and a `halo` texture.
- Use: put a Sprite2D with the painting's own texture over the painting, give it a material with `effect` and that kind's `mask`. Where the mask is 0 it is transparent, so the painting underneath stays untouched.
- Mask format (`tools/object_fx/make_masks.py`): R = soft mask, G = 0 at an object's top to 1 at its bottom (per connected object, gives "pinned at the top/bottom"), B = a random number per object (so two trees don't move in step). SAM's per-object masks give G and B for free.
- Test scene `scenes/object_fx_test.tscn` (script `scripts/object_fx_test.gd`) on the Pond Square painting: keys 1 to 5 toggle a layer, 0 toggles all (compare with the plain painting), Space pauses, `[` and `]` change speed. `godot --path . res://scenes/object_fx_test.tscn`.
- **The masks are stand-ins.** The cloud can't run SAM 3, so the five masks are colour rules on the painting (pond blue, canopy green, warm lantern boxes, teal awning, foreground green). Good enough to try the shaders, rougher than SAM's. Swap in real masks by pointing `mask` at a file with the same format.

## What I checked (cloud, software GL, so no feel)
- Godot 4.7.2 imports it clean; the scene runs with no shader or script errors.
- With every `amp` and `glint` at 0 (`-- --amp=0`) the layers reproduce the painting pixel for pixel (max difference 0), so layers add no seam or tint of their own.
- With effects on, nothing outside the masks changes (mean difference 0.18 out of 765, which is the on-screen label).
- Every layer changes over time (share of its pixels that move by more than a few grey levels between two moments: water 39%, trees 64%, lanterns 97% including halo, awning 66%, grass 23%).
- Not checked: how it feels. Amplitudes (2 to 4 px) and speeds are first guesses. **A look on the PC is needed** to judge speed, amplitude and whether the glints read as water or as noise.

## Added after review: wind ripples through the inner leaves (effect 5)
The user asked for foliage that moves inside the canopy, not sway. `effect 5` (CANOPY): gust fronts about 90 px wide cross the canopy diagonally, warped so they aren't straight; inside a front, leaf clusters about 9 px flip, giving flashes of light then shade, plus a sub-2 px shimmer, with a weaker flutter between gusts. The silhouette doesn't move, so nothing behind is revealed. In the test scene press T to swap the trees between effect 1 and 5 (or start with `-- --ripple`). Clip: project files `object-fx/tree_ripple_zoom.mp4`. Checked: runs with no errors, trees change over time (mean difference about 15 to 20 of 765 inside the mask); strength and gust width are first guesses and need a look on the PC (`glint` is the strength knob, `scale` the gust size).

## Limits, honestly
- **Gentle sway only.** A pixel can only borrow colour from inside its own mask, so a silhouette can't move past its own edge. A big leaf sway or a flag that swings out would reveal the background, which needs a repainted background plate behind the object (the clean-plate idea in `screens-shader-motion.md`).
- **Mask cleanliness matters most.** A mask that spills onto the neighbouring wall drags the wall with it; a hole in the mask shows as a still patch. Soft edge and the mask-only sampling hide small errors, not a roof that is half in the tree mask.
- **Grass and trees barely read** at 2 to 4 px on a painted, busy texture; they are the cheapest to drop.
- **Cloth needs a good pin.** Bunting lines are thin, so SAM masks of them will be ragged; awnings and washing are better. G = "distance from the top" assumes it hangs from the top edge.
- Each layer is a full-screen draw. Fine for five; for many kinds, cut each Sprite2D to its mask's bounding box with a `region_rect`.
- Hide-Pip shapes draw the painting, not these layers: a lantern layer behind a shape that hides Pip would show through. Same caveat as `motion-overlay.md`.
- Dusk and night variants: the layer copies the painting it sits on, so it tints with it only if it uses that variant's own texture. Not tested.
