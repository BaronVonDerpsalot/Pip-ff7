# Region looks: a look bible per region and a stronger Ghibli baseline

Brainstorm of 2026-12-17 (THE-144), a proposal for the user to correct. Nothing here is decided until it has a line in `docs/DECISIONS.md`; picks are marked **Picked** below once made. Settled ground it builds on: modern Ghibli screens on FLUX.1 dev + Ghibli Art LoRA + Union Pro 2.0 (DECISIONS 2026-12-08), the Spirited Away feel in every region with lanterns for Wickwater only (2026-12-16), tone darkening region by region (2026-12-16, round 1), the region flavours on the map board (THE-140), and depth-only painting (2026-12-16). Paint settings live in `docs/recipes/painting-from-blockout.md`; this doc only says what each region should look like and what words and levers get there.

## What the tests already tell us
- Depth-only ControlNet 0.7 with the LoRA gives the good painted look. Adding blockout edges makes it read as a 3D render. Depth 0.5 is more Ghibli but drifts off the layout.
- Style words move the look strongly; palette words only a little. So a region's look has to be carried by **nouns and materials** (things the painter can draw), not by colour adjectives.
- LoRA strength 1.0 vs 0.4 differs little. The LoRA sometimes paints small people and black bars.
- Prompts must name object kinds, or buildings become hedges.
- Mood words win over light words: "paper lanterns glowing" made noon paintings dark until removed.
- The ten noon Wickwater paintings (project files `wickwater-paint-test/noon_paintings.png`) all share one generic look: green-roofed timber houses, beige roads, blue sky. Nothing says "lantern town". The high, steep cameras read as a model village; the eye-level ones (old willow, toads' gate) read most like a Ghibli film.

## The shared Ghibli baseline (every region)
What makes a frame feel like a Ghibli background, as things we can ask for:
1. **Sky is a third of a wide shot**, with tall summer cumulus. Our steep cameras hide it.
2. **Eye level or a little above.** Ghibli streets are seen from a child's height looking along them. Overhead and steep views give the diorama look.
3. **Nature softens every edge**: moss on roofs, grass in wall joints, ivy, weeds along kerbs, a tree breaking the roofline. This is the single biggest "not a 3D render" cue.
4. **Lived-in clutter**: potted plants on steps, washing lines, buckets, bicycles or barrows, crates, signs with hand lettering, open windows with curtains.
5. **Warm light against cool shade**: sunlit faces warm, shadows blue-green, dappled light under trees.
6. **Air**: distant hills fade blue (aerial perspective), a little haze, steam or smoke rising somewhere.
7. **Hand-painted surfaces**: visible brush texture in walls and foliage, soft painted clouds, clean dark outlines only on near things.

Shared prompt ending (replaces the current suffix; light always last so mood words can't override it):
> "…, moss and grass softening the roof edges and kerbs, potted plants and everyday clutter, towering white cumulus clouds in a deep blue sky, distant hills fading blue in the haze, Ghibli Art, hand-painted animated-film background, visible brush texture, crisp and high definition, no grain, no people, [region light words]"

Order of a prompt, from the tests: shot type, then the named near objects (kinds from the blockout), then the region's materials and signature props, then the shared ending, then light last. FLUX dev ignores negative prompts at our settings, so "no people" is a hint at most; people and black bars stay a check, not a prompt fix.

## Regions

### Wickwater (festival lantern town, region 1): "the bathhouse town on festival day"
- **Feel:** the most Spirited Away of the four: vermilion, gold and dark timber, busy, vertical, joyful. Bright and welcoming.
- **Palette:** vermilion red posts and railings, jade-green tiled roofs (the bathhouse pairing: the painter already likes green roofs, so lean in), cream plaster, dark stained timber, gold trim, white and red lanterns. Water: clear green-blue.
- **Light:** golden late afternoon (sun low and warm, long soft shadows), so the festival heads towards its dusk. Noon stays possible.
- **Materials:** lacquered red timber, clay roof tiles, paper and cloth, cobbles, plank boardwalks over pond water, brass.
- **Shapes:** tall, stacked, climbing; flared tiered roofs with upturned eaves; buildings packed shoulder to shoulder; the Organ's pipes always somewhere on the skyline.
- **Signature props:** strings of paper lanterns across every lane (unlit by day), cloth bunting, noren curtains in doorways, festival stalls with cloth awnings, steam from vents and the baths, wind chimes, organ pipes on the horizon.
- **Prompt words:** "a festival town of tall timber houses with flared tiered roofs of green clay tiles, vermilion-red posts and railings, strings of unlit red and white paper lanterns hung across the lane, cloth bunting, cloth curtains in the doorways, steam rising from vents, organ pipes on the skyline". Keep "glowing" and "lit" out of day prompts.

### Tidesend (bayou town, region 2): "a sleepy river town in the heat"
- **Feel:** stranger and slower: humid, sagging, patched, overgrown, mirror-still water. Ghibli's flooded-railway calm (still water reflecting the sky) meets a Southern bayou.
- **Palette:** olive and moss greens, tea-brown water turning sky-blue where it reflects, silver-grey weathered planks, rust orange, with faded painted shutters (turquoise, mustard, coral) as the only bright notes.
- **Light:** hazy warm morning: soft gold through hanging moss, low mist on the water, light shafts between cypress trunks.
- **Materials:** weathered grey planks, rusted corrugated tin roofs, rope, nets, cork floats, Spanish moss, cypress bark and knees, lily pads, mud.
- **Shapes:** low, horizontal, leaning; nothing square; patched roofs, crooked chimneys, rope-lashed houseboats. Stilts only in the water (DECISIONS 2026-12-16).
- **Signature props:** houseboats and the Floating Market, the tide bell tower (the landmark on every skyline), washing lines between shacks, fishing nets drying, tide marks on posts, lanterns made from jars (not paper: that is Wickwater's), hand-painted signs, water lilies.
- **Prompt words:** "a bayou river town of crooked weathered plank shacks with rusted tin roofs, houseboats lashed together on still brown water reflecting the sky, Spanish moss hanging from cypress trees, washing lines and fishing nets, faded turquoise shutters, a wooden bell tower on the skyline, low morning mist on the water".

### Tendwell (garden village, region 3): "an English show village in high summer"
- **Feel:** abundance and pride: everything clipped, blooming, overflowing, then the wilt eating into it. Kiki's and Arrietty's gardens; the most saturated region.
- **Palette:** honey stone, cream, hedge green, sage, rose pink, lavender, butter yellow, terracotta pots, white glasshouse frames, red-white marquee stripes.
- **Light:** bright high-summer noon, crisp, deep blue sky, dappled shade under fruit trees.
- **Materials:** honey-coloured stone, thatch and old clay tile, white-painted glasshouse frames and glass, gravel, clipped hedges, picket fences, terracotta, canvas.
- **Shapes:** round and soft: rounded hedges, bulging thatch, flowers spilling over everything; low cottages with tall chimneys.
- **Signature props:** glasshouses, show marquees, rosettes and bunting, giant vegetables, sunflowers, beehives, watering cans and barrows, trellis arches with roses.
- **The wilt:** the same scenes drained towards grey-lilac with pale fungus caps on walls; done in Godot as the 3D effect already on the board, plus a colour grade, not by repainting.
- **Prompt words:** "an English garden village of honey-stone cottages with thatched roofs and tall chimneys, clipped hedges and white picket fences, flowers spilling over every wall, white-framed glasshouses, a striped show marquee, bunting, terracotta pots and watering cans, giant prize vegetables".

### Lowmere (drowned basin, region 4): "the town at the bottom of everything"
- **Feel:** dread but still Ghibli: the dead forest in Mononoke, not horror. Empty, quiet, beautiful in a sad way.
- **Palette:** slate blue-grey, wet black stone, silt brown, dead-reed straw; the purple smoke is the only strong colour, with sickly lilac highlights.
- **Light:** overcast and flat from above, the smoke lit faintly from within; or a cold dusk. No blue sky.
- **Materials:** wet slate, broken stone, silt, rusted iron, dead reeds, waterline stains.
- **Shapes:** broken, tilted, jagged; empty windows; everything steps downward into the basin.
- **Signature props:** the purple smoke lake, wisps shaped like villagers, high-water lines on every wall, a drowned bell or weathervane, the Arena's rim on the skyline.
- **Prompt words:** "a drowned old town of broken roofless slate houses stepping down into a basin, high-water stains on every wall, dead reeds and silt, a lake of slow purple smoke filling the basin, overcast grey sky, cold flat light, empty and silent".

## Pushing the Ghibli look further, cheapest first
Costs are rough pod costs from past tests (about 0.03 USD a painting with startup).

| # | Idea | Cost | What it should fix |
|---|------|------|--------------------|
| 1 | **Prompt rewrite**: region words above plus the shared ending | free (prompt only) | Regions that all look the same; missing clutter, moss, sky |
| 2 | **Camera rule on the board**: default tilt 10 to 30 degrees, eye height, sky in every wide | free (board defaults) | Diorama look of steep views |
| 3 | **Godot grade per region**: a colour grade, light tint and ambient particles (pollen in Tendwell, mist and fireflies in Tidesend, steam in Wickwater, smoke wisps in Lowmere) | free (Sonnet, engine work) | Cohesion within a region; the wilt and dusk without repainting |
| 4 | **Depth 0.6 ending 0.7**: between 0.7 (faithful) and 0.5 (Ghibli but drifts) | about 0.20 USD | A looser, more painted look that still holds the layout |
| 5 | **Second pass**: img2img of the finished painting at denoise 0.3 to 0.4, LoRA only, no ControlNet | about 0.15 USD | Hard CG edges; adds brush texture, keeps everything in place |
| 6 | **A key painting per region as Redux** at 0.3: once one scene per region is approved, feed it as the style reference to the rest | about 0.20 USD a region | Every scene in a region sharing one palette and architecture |
| 7 | **Kontext dressing pass**: add washing lines, moss, lanterns to a finished painting by an edit | about 0.05 USD a scene | Signature props the depth map has no shape for |
| 8 | **A small LoRA per region** trained on 15 to 30 approved paintings | 2 to 5 USD a region | Strongest per-region identity; only once 6 isn't enough |
| 9 | **New base model** (FLUX.2 klein 9B, already queued) | 1 USD plus a day | Unknown; only if 1 to 7 plateau |

Suggested first test (needs the user's yes, pod cap 0.50 USD): 1 and 2 together on three scenes per region (12 paintings), each painted twice, plain and with idea 5's second pass, as one side-by-side sheet. About 0.30 USD.

## Open questions for the user
1. **Picked (2026-12-17):** a light journey per region: Wickwater golden late afternoon, Tidesend hazy morning, Tendwell bright high-summer noon, Lowmere overcast.
2. **Picked (2026-12-17):** Wickwater roofs are jade green with vermilion-red trim; the board's lantern palette roof colour changed to match.
3. Run the first test above?
