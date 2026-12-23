# Night lighting and Christmas lights on a GTX 1050 (THE-209)

What lights cost in our 3D districts, what the fairy-light prototype does, and a light budget. Code: `scripts/fairy_lights.gd`,
`scripts/fairy_bulb.gdshader`, `scripts/fairy_pool.gdshader`, the point lights in `scripts/pip_toon.gdshader`, the hook in
`scripts/district_3d.gd` (`fairy_lights`, `--no-fairy`), the debug menu's "Christmas lights (night only)" rows. Pictures:
`docs/probes/night-lights/`.

## The two facts that decide everything

1. **Pip ignores real lights.** His shader (`pip_toon.gdshader`) is unshaded with a fixed sun direction, so no OmniLight
   or SpotLight can reach him, in either renderer. That is why the prototype hands him the lights itself: every frame the
   8 bulbs and lamps that would light him most are passed to his shader as point lights (a short loop on Pip's pixels
   only). Cost: nothing measurable. This also means any future light effect on Pip (torches, spells, fart glow) can use
   the same 8 slots.
2. **Compatibility draws at most 8 omni lights and 8 spot lights on any one mesh** (`rendering/limits/opengl/max_lights_per_object`,
   default 8; at most 32 positional lights in view, `max_renderable_lights`). Above that, the engine drops lights per
   mesh and they pop. A Market Square already has up to about 9 lamps on its ring at night, so its ground piece is
   already at the cap. Forward+ has no per-mesh cap (clustered lights), but the game runs Compatibility.
   Source: [Godot docs, 3D lights and shadows](https://docs.godotengine.org/en/latest/tutorials/3d/lights_and_shadows.html).

## What the prototype does (all off by day)

| Part | How | Cost on the 1050 (expected) |
|---|---|---|
| Bulbs, about 200 per square | one MultiMesh per string, unshaded, brighter than white | 1 draw call per string |
| Bulbs bloom | glow switched on at night (bright parts only), put back by day; Low and Medium graphics tiers keep glow off | glow, which the user already runs at max with no loss |
| Colour chase | red, gold, green, blue, pink each take a turn | free (a number per frame) |
| Pip takes the colours | 8 point lights in his own shader | free |
| Pools on the ground | additive painted discs, two per span | a few hundred pixels each |
| Real coloured lights (debug toggle, off) | one OmniLight3D per span, no shadows | the only costly part; see the budget |

Measured in the cloud (software rendering, Lantern Market, Pip under a string, 120 frames each): day, night without
fairy lights, night with bulbs, Pip tint, pools, and all of those plus 24 real lights all came out within the run-to-run
noise of each other (about ±10%). Software rendering can't stand in for the 1050, so these say "no big cost", not
"free". For real numbers, on the PC: `godot --path . res://scenes/lantern_market_3d.tscn -- --night-probe`
(prints `PROBE_NIGHT cost ...` rows with GPU times; add `--shot=<dir>` for pictures).

## Light budget (Compatibility, GTX 1050, 60 fps)

- **Fake lights: no practical limit.** Bulbs, glow, pools, halos and Pip's 8 point lights are where the look should come from.
- **Real lights: at most 8 reaching any one mesh, and keep 16 or fewer in view.** Lamps count. A square's ground is
  one mesh, so at night a ring of lamps plus real fairy lights goes over 8 and lights start to pop. So the real fairy
  lights stay off by default; turning them on is for comparing looks.
- **No shadows from omni or spot lights.** In Compatibility each shadowed light is another full pass of everything it
  touches. Only the sun casts shadows.
- **Ambient occlusion** is the one effect the user saw halve the frame rate; leave it off at night too.

## Other cheap effects that suit the toon look (not built yet)

- **Lit windows at night** (built, `docs/recipes/night-look.md`): an emissive tint on the window parts of the house models, or small glowing cards in the
  window holes. Cheap, and the biggest win for night mood after the strings.
- **Lamp halos** (built, same place): a soft glowing billboard round each lamp head. Free.
- **Fireflies** at night on grass edges (the marsh already has them, `scripts/marsh_life_fireflies.gd`).
- **Rim light on Pip**: his shader already has `rim` and `rim_colour`; a cool blue rim at night separates him from the dark.
- **Light cookies** (a pattern projected by a spot light) work in Compatibility, but cost a real light each.

## Look notes for the user

- Lamps (and any point light) now light the world as a soft pool that fades with distance, not in the sun's hard
  toon bands, which had made each lamp a flat, over-bright orange disc; night lamps are at energy 2.2 (was 3.0).
  `lamp_gain` in `m3d_toon.gdshader` scales every pool. Before and after: `docs/probes/night-lights/soft-lamps-before-after.jpg`.
- Gotcha: no `return` inside a spatial shader's `light()` in Compatibility. It is inlined into the light loop, and
  the early return dropped the sun's light everywhere (the scene went flat). Use if/else.
- Pip's colour shift is clear but pastel; "Colour on Pip" in the debug menu turns it up or down live.
