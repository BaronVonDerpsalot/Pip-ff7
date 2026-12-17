# Branching and tall screens: specs with prompts (proposal)

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

Companion to [`wide-and-branching.md`](wide-and-branching.md), 2026-12-09. Mike said go on the whole shortlist (project chat, 2026-12-09 15:37); it isn't logged in DECISIONS yet, so treat these as proposals until he's seen them. Prompts follow [`screen-prompts.md`](screen-prompts.md): style-free here, with the style suffix from that file added when painting. Daylight only, as the painting run does; dusk and night come from the time-of-day sliders.

Ids: a **changed** screen keeps its Story Room id and replaces its prompt and route. A **new** screen gets a new id ending `_01` and is tagged `invented`. If Mike keeps them, the Story Room gets the same changes and `screen-prompts.md` is refreshed from a fresh export.

## Sizes and depth holds

| Shape | In game | Painted at | Depth hold |
| --- | --- | --- | --- |
| Normal | 1920×1080 | 1920×1088 | generic ground ramp |
| Wide (W1) | about 2520×1080 | 1792×768, upscaled ×1.41 | generic ramp, stretched sideways |
| Tall (T1) | 1920×2700 | 1088×1536, upscaled ×1.765, cropped to 2700 | a block-out map per screen, below |

The game needs every painting at least as wide as the view (1920), so tall screens are 1920 wide, not portrait-narrow.

**Tall depth maps** are in the project files under `screens-tall/` (`<id>_depth.png`, 1920×2700), made by `tools/screens/tall_depth.py`. Each is a rough block-out ray-traced with an orthographic camera looking down at 45°, so things keep one size from bottom to top and the camera scrolls instead of the scene shrinking. Nearer is whiter, sky is black. Rebuild with `python tools/screens/tall_depth.py <out dir>` after changing a block-out.


## Tall screens (vertical pan)

These replace the prompt of the same id. Routes now climb, so each says which way is up.

### `h1_squirrel_tree_day_01` (changed, tall) — The squirrels' tree, climbed
`playable` · tall 1920×2700 · depth `screens-tall/h1_squirrel_tree_day_01_depth.png` · canon tag: mixed

Was a dead end at the trunk's foot. Now Pip climbs it: the best vertical screen in the game.

```
A tall upright picture of something that rises in front of the viewer, seen from a raised viewpoint looking down at about 45 degrees, with even scale from bottom to top and no strong perspective: things near the top are the same size as things near the bottom. Only a thin band of sky at the very top. An enormous old tree at the edge of a village clearing in a marsh, daytime, its trunk filling the middle of the picture from the ground at the bottom to the leafy crown at the top. Round doors and little windows are cut into the trunk. Three wooden balconies ring the trunk one above another, joined by a wooden stair that spirals up the bark with a rope handrail. A ring of flat stones round the foot of the trunk. Bunting and seed-pod lanterns hang from the lowest branches. The crown spreads wide at the top with a few squirrel-sized platforms in it. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge onto the ring of stones, climbs the spiral stair round the trunk past the three balconies and ends on the highest balcony under the crown. A dead end at the top. Frame the walkable ground with taller things nearer the camera than the ground's edge (leaves and branches, the spiral stair's handrail, the balcony rails), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: quiet and cosy, high and airy. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, climbs the spiral stair to the top balcony (dead end).
- Pip walks behind: the trunk itself when he goes round the back of it, balcony rails, the lowest branches.
- `/occlusion` SAM 3 terms: tree trunk, wooden balcony, spiral stair, handrail, branches, leaves, stone ring.
- Variants: `h1_squirrel_tree_dusk_01` is now the sliders on this painting. `h1_sq_bunting_tree_day_01` is an edit pass: bunting tangled in the crown.

### `m1_hill_path_dawn_01` (changed, tall) — The hill Firefly comes down
`playable` · tall 1920×2700 · depth `screens-tall/m1_hill_path_dawn_01_depth.png` · canon tag: canon

Already climbs; tall lets the hill be a hill. Firefly's entrance is a scripted pan down it, top to bottom, before control returns.

```
A tall upright picture of something that rises in front of the viewer, seen from a raised viewpoint looking down at about 45 degrees, with even scale from bottom to top and no strong perspective: things near the top are the same size as things near the bottom. Only a thin band of sky at the very top. A grassy hillside rising out of a marsh, daytime. At the bottom of the picture, the edge of the marsh with reeds and a plank path. Above it a narrow dirt path zigzags up the slope between gorse bushes and flat grey rocks, in five or six turns. Halfway up, beside the path, a large flat rock with a dent in its top like a seat. At the very top, the grassy crest of the hill against the sky. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the marsh on the plank path, zigzags up the hillside and leaves at the top edge over the crest. Frame the walkable ground with taller things nearer the camera than the ground's edge (gorse bushes, flat rocks, reeds at the bottom), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: fresh and open, a first glimpse of somewhere new. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, zigzags up, leaves at the top edge.
- Pip walks behind: gorse bushes and rocks beside the turns, reeds at the bottom.
- `/occlusion` SAM 3 terms: dirt path, grass slope, gorse bush, rock, reeds, plank path.
- Characters: Firefly's seat is the dented rock, halfway up.

### `r23_c_terraces_morning_01` (changed, tall) — Route C, the terraces
`playable` · tall 1920×2700 · depth `screens-tall/r23_c_terraces_morning_01_depth.png` · canon tag: invented

Stepped fields climbed by stone steps; each wall is a natural stop. Entry moves from the left edge to the bottom.

```
A tall upright picture of something that rises in front of the viewer, seen from a raised viewpoint looking down at about 45 degrees, with even scale from bottom to top and no strong perspective: things near the top are the same size as things near the bottom. Only a thin band of sky at the very top. A hillside of old stepped fields, daytime, rising in level after level from the bottom of the picture to the top, each level held up by a low dry-stone wall. The fields are overgrown with long grass, wild herbs and leggy vegetables gone to seed. A flight of rough stone steps climbs straight up through the walls in the middle. A wheelbarrow left on one level, a scarecrow pole without its scarecrow on another. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the fork and climbs the stone steps level by level to the top edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (the dry-stone walls, long grass and herbs, the wheelbarrow), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: warm, overgrown and forgotten. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, climbs the steps, leaves at the top edge.
- Pip walks behind: each dry-stone wall in front of him as he climbs, long grass.
- `/occlusion` SAM 3 terms: stone steps, dry-stone wall, grass field, vegetables, wheelbarrow.
- Route change: the fork's right exit now leads to the bottom edge of this screen.

### `h2_rope_walkways_day_01` (changed, tall) — The high route
`playable` · tall 1920×2700 · depth `screens-tall/h2_rope_walkways_day_01_depth.png` · canon tag: invented

Hub 2's second level. Climbs from the flooded half up through the huts to the crossing over the jammed gate (`h2_gate_crossing_day_01`, below).

```
A tall upright picture of something that rises in front of the viewer, seen from a raised viewpoint looking down at about 45 degrees, with even scale from bottom to top and no strong perspective: things near the top are the same size as things near the bottom. Only a thin band of sky at the very top. A village of tall narrow huts on long wooden stilts standing in water, daytime, seen climbing from the water at the bottom of the picture to the highest huts at the top. Five huts stand at rising heights, each with a small deck. Rope walkways with plank floors sag from deck to deck, zigzagging upwards, and one crosses another. Washing lines and potted plants on the decks. At the bottom, the floodwater laps the stilts with a moored rowing boat and a ladder. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge up the ladder from the boat, climbs from deck to deck along the rope walkways and leaves at the top edge from the highest deck. Frame the walkable ground with taller things nearer the camera than the ground's edge (stilts, hut walls, rope handrails, washing lines), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: breezy and a little dizzy, homely. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters at the bottom edge, climbs, leaves at the top edge to the gate crossing.
- Pip walks behind: stilts and hut walls, rope handrails.
- `/occlusion` SAM 3 terms: rope walkway, wooden deck, hut, stilt, ladder, water.
- Characters: a villager on a bench on the middle deck.

### `h2_tide_bell_dusk_01` and `h2_tallest_hut_night_01` (changed, tall)
`playable` · tall 1920×2700 · depth `screens-tall/h2_tide_bell_dusk_01_depth.png` and `screens-tall/h2_tallest_hut_night_01_depth.png`

Both are dead ends at the foot of something very tall. The tall painting makes the height the point; the camera can be nudged up by a script when Pip stands at the foot, and both stay unclimbable (the tallest hut is a mystery nobody can reach).

Prompts: the existing scene text with the camera sentence swapped for the tall one above, and "the tower (or hut) rising from the water at the bottom of the picture to its top near the top edge" added. Painted in daylight; dusk and night from the sliders.
- Walkable: unchanged (enters at the bottom edge to the platform at the foot; a dead end).
- Pip walks behind: the stilts and the neighbouring huts.
- `/occlusion` SAM 3 terms: tower, stilt, hut, platform, water.

### `m1_treetop_post_day_01` (changed, tall, lowest priority)
`playable` · tall 1920×2700 · depth `screens-tall/m1_treetop_post_day_01_depth.png`

The squirrels' treetop route: three trunks with branch walkways zigzagging between them.

Prompt: the existing scene text with the tall camera sentence, and "three tree trunks rise from the marsh at the bottom to their crowns at the top, with thick branches running between them as walkways that zigzag upwards".
- Walkable: enters at the bottom edge, zigzags up along the branches, leaves at the top edge.
- Pip walks behind: trunks, leaves.
- `/occlusion` SAM 3 terms: tree trunk, branch, leaves, marsh.


## Branching: the opening marsh becomes a crossroads with a loop

Today: arrival, sign, lily pad, light in the mist, bog 1, bog 2 (fork: left to the gulch, a dead end; right onward), bog 3, gulch, first tub... in a line. Proposal: bog 2 becomes a wide crossroads with four ways out, and the tubs become a side loop that comes back.

```
          first tub ── tub loop ──┐
              │                   │
bog 1 ── CROSSROADS ──────────── bog 3 ── onward
              │
         slippery gulch (dead end)
```

### `m1_deeper_bog_day_02` (changed, wide) — The marsh crossroads
`playable` · wide W1 · generic ramp · canon tag: mixed

Turns the one fork in the opening marsh into a place: four ways out, so the first area feels like somewhere to wander.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A very wide panoramic picture, the scene continuing left and right, the walkable ground running across the whole width. A marsh in the daytime, where paths cross on a broad patch of firm mud around a small island of reeds. From the left a muddy path comes in. To the right it carries on past a leaning wooden post with no sign on it. Near the bottom, a short wooden footbridge leads down over a channel into a gully. Towards the top, a row of stepping stones crosses a pool into the reeds, where a round ice cream tub glints on a hummock in the distance. Mist low on the water, still pools reflecting the sky. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge; leaves by the right edge (onward), down the footbridge at the bottom edge (the slippery gulch), and over the stepping stones at the top edge (the first tub). Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the leaning post, the footbridge rails), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, a little choice. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters left; exits right, bottom (gulch) and top (first tub).
- Pip walks behind: reeds, the leaning post, footbridge rails.
- `/occlusion` SAM 3 terms: muddy path, stepping stones, footbridge, reeds, pool, wooden post.

### `m1_first_tub_day_01` (changed route only)
`playable` · normal 16:9 · existing prompt, route sentence swapped

Now reached from the crossroads, and leads on into the loop.

Swap the walkable sentence for: "enters at the bottom edge over the stepping stones from the crossroads; the path round the pool leaves at the right edge; a short detour of stepping stones leads out to the tub on the hummock."
- Walkable: enters bottom, leaves right to the tub loop.
- Pip walks behind: unchanged.
- `/occlusion` SAM 3 terms: unchanged.

### `m1_tub_loop_day_01` (new) — Through the scattered tubs
`playable` · normal 16:9 · generic ramp · canon tag: invented

Closes the loop: the tubs scattered by the blast (the layout shot `m1_scattered_tubs_day_01`) become a place Pip walks through, and come back out onto the main path past bog 3.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A marsh in the daytime. A plank path on short posts winds through reeds and pools. Round lidded ice cream tubs lie scattered around it: one upright on a hummock, one tipped on its side in the mud with its lid off, one floating in a pool, one stuck up in the top of the reeds. A tipped tub lies across the plank path so the path steps round it. Mist low on the water. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge along the plank path, winds round the tipped tub and leaves at the bottom edge, down onto the main marsh path. Frame the walkable ground with taller things nearer the camera than the ground's edge (reeds along the path edges, the tubs on hummocks), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: calm, curious, gently whimsical. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters left, leaves bottom (rejoining past bog 3).
- Pip walks behind: reeds, tubs on hummocks.
- `/occlusion` SAM 3 terms: plank path, ice cream tub, reeds, pool, hummock.
- Pickups: one tub on the path is a pickup, placed in-engine.


## Branching: hub 1 gets a way round the back

Today the side streets each hang off the courtyard. Proposal: the back lane (`h1_lane_barrels_day_01`, which already bends out of sight at the right edge) leads behind the huts to the fairy nooks (`h1_fairy_nooks_dusk_01`, which already runs left to right), and the fairy nooks come back into the courtyard by the washing lane. One new screen.

```
courtyard ── back lane ── BEHIND THE HUTS ── fairy nooks ── washing lane ── courtyard
```

### `h1_behind_huts_day_01` (new) — Behind the huts
`playable` · normal 16:9 · generic ramp · canon tag: invented

A narrow path between the backs of the huts and the reed wall at the clearing's edge: the village's 'round the back', where the clutter and the secrets are.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A narrow strip of trodden grass between the round back walls of thatched huts and a tall wall of reeds at the edge of a village clearing in a marsh, daytime. Woodpiles stacked against the huts, a rain barrel, a pair of muddy boots by a back door, a hen-house made of an upturned basket. A small hole in the reed wall with a tiny doorway glowing inside, the first of the fairy homes. Over the hut roofs, the tops of tall pale bone pipes from the courtyard. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge from the crooked back lane and leaves at the right edge along the reed wall towards the fairy homes. Frame the walkable ground with taller things nearer the camera than the ground's edge (woodpiles, rain barrel, the huts' eaves, reeds along the path edges), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: tucked away, nosy, a bit secret. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters left (from the back lane), leaves right (to the fairy nooks).
- Pip walks behind: woodpiles, the rain barrel, hut eaves, reeds.
- `/occlusion` SAM 3 terms: grass path, hut wall, woodpile, rain barrel, reeds.

### Route changes for the loop (no new painting)

- `h1_lane_barrels_day_01`: right edge now leads to `h1_behind_huts_day_01`.
- `h1_fairy_nooks_dusk_01`: enters at the left edge from `h1_behind_huts_day_01`; its right edge leads into `h1_lane_washing_day_01`.
- `h1_lane_washing_day_01`: enters at the bottom edge from the fairy nooks; leaves at the top edge into the courtyard (unchanged).


## Branching: hub 2 gets a high route over the divide

Today the divide (`h2_split_afternoon_01`) has no crossing: the flooded half and the beached half leave by separate edges. Proposal: the rope walkways (tall, above) climb from the flooded half to a rope bridge across the top of the jammed gate, which comes down on the beached side. Ground level and high level, which is what a stilt village should have.

### `h2_gate_crossing_day_01` (new, wide) — Over the jammed gate
`playable` · wide W1 · generic ramp · canon tag: invented

The way across the divide, high up. Looks straight down on the hub's problem.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A very wide panoramic picture, the scene continuing left and right, the walkable ground running across the whole width. High above a channel in a village of tall narrow huts on long stilts, daytime. A long rope bridge with a plank floor sags across the top of a wide wooden sluice gate jammed with purple-black sludge and tangled reeds. Below the bridge on the left side the water is high, up to the doors of the huts; on the right side the channel is nearly dry mud with stranded boats. The bridge is tied to the decks of a tall hut at each end. A rope handrail, a few missing planks. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge from the high deck on the flooded side, crosses the rope bridge over the gate and leaves at the right edge onto the deck on the beached side. Frame the walkable ground with taller things nearer the camera than the ground's edge (the huts at each end, rope handrails, stilts), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: windy, a little scary, the whole problem in plain view. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters left (from the rope walkways), leaves right (down to the beached half).
- Pip walks behind: hut walls at each end, handrails.
- `/occlusion` SAM 3 terms: rope bridge, wooden deck, sluice gate, hut, water, mud.
- Route change: `h2_rope_walkways_day_01`'s top edge leads here; the right edge comes down a ladder into `h2_beached_lane_morning_01`.


## Branching: the road from hub 1 to hub 2 crosses itself once

### `r12_ab_overlook_midday_01` (new, wide) — Where the wood meets the causeway
`playable` · wide W1 · generic ramp · canon tag: invented

Routes A and B side by side for one screen, with a way down from one to the other, so the three routes feel like one landscape and the player can change their mind. Sits after `r12_b_root_bridges_midday_01` on route B and beside `r12_a_causeway_midday_01` on route A.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A very wide panoramic picture, the scene continuing left and right, the walkable ground running across the whole width. The edge of a wood of trees standing in still dark water, midday. On the left, thick tree roots arch out of the water and join up from trunk to trunk to make a winding walkway, with hanging moss and shafts of light through the canopy. On the right, the wood ends and a raised path of old flat stones runs across open marsh. In the middle, a fallen tree trunk slopes down from the root walkway onto the stone path like a ramp. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge along the root walkway (route B) and leaves at the top edge into the wood; the fallen trunk leads down to the stone path, which runs from the bottom edge to the right edge (route A). Frame the walkable ground with taller things nearer the camera than the ground's edge (tree trunks, hanging moss, rocks along the causeway), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: the wood's hush on one side, open air on the other. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: route B: left edge to top edge; route A: bottom edge to right edge; the fallen trunk joins them.
- Pip walks behind: tree trunks, hanging moss, causeway rocks.
- `/occlusion` SAM 3 terms: root walkway, fallen trunk, stone path, tree trunk, water, moss.


## Hub 3: a hub from the start

Hub 3 has one screen, and it's an establishing still with no playable ground. These four turn its own description (the vine bridge over the ditch, the wilted corner, the bean-swallowed shed) into a hub with branches. All `invented`, and the Story Room should catch up before they're painted for real.

```
            wilted corner
                 │
gate ── GARDEN SQUARE (wide) ── vine bridge ── bean shed
```

### `h3_garden_square_day_01` (new, wide) — Hub 3, the centre
`playable` · wide W1 · generic ramp · canon tag: invented

The hub screen. Four ways out.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A very wide panoramic picture, the scene continuing left and right, the walkable ground running across the whole width. A village inside a high stone garden wall covered in climbing vines, daytime. A square of packed earth in the middle, with a stone well and a bench, surrounded by small houses with vines over their doors, raised vegetable beds, trellises of runner beans and rows of flowers. Watering cans sit beside the beds. On the left, the tall wooden gate in the garden wall stands open. Paths lead off between the beds to the right and towards the back. Walkable ground, one clear continuous surface with nothing tall standing on it: the hub screen: enters at the left edge through the gate; leaves by the right edge (the vine bridge), the top edge between the beds (the wilted corner) and the bottom edge (the houses). Frame the walkable ground with taller things nearer the camera than the ground's edge (raised beds, trellises, flowers, the well, the houses' eaves), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: tended, green and busy, with a hint that something's off. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: hub: gate left, vine bridge right, wilted corner top, houses bottom.
- Pip walks behind: trellises, raised beds, the well, flowers.
- `/occlusion` SAM 3 terms: earth path, raised bed, trellis, well, house, stone wall, gate.

### `h3_vine_bridge_day_01` (new) — The living bridge
`playable` · normal 16:9 · generic ramp · canon tag: invented

From the establishing still: the deep ditch bridged by a thick living vine.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A deep ditch running across a garden village, daytime, with steep earth sides and a trickle of water at the bottom. A single enormous living vine bridges it, its stems woven flat on top to make a walkway, with leaves and curling tendrils along its edges and a few flowers. Raised vegetable beds on both banks. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge, crosses the vine bridge over the ditch and leaves at the right edge. Frame the walkable ground with taller things nearer the camera than the ground's edge (the vine's tendrils and leaves, the raised beds), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: a little wobbly, green and alive. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters left, crosses the vine, leaves right to the bean shed.
- Pip walks behind: tendrils, leaves, raised beds.
- `/occlusion` SAM 3 terms: vine bridge, ditch, raised bed, earth path.

### `h3_wilted_corner_day_01` (new) — Where the murk got in
`playable` · normal 16:9 · generic ramp · canon tag: invented

The corner of the establishing still where the plants have wilted grey: hub 3's problem, a dead end until it's fixed.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A corner of a garden village against its high vine-covered wall, daytime. Along the path the plants have wilted grey and flat, with purple-black stains on the soil. Drooping sunflowers, collapsed bean poles, grey cabbages. Just behind, still-green beds show where the wilt stops. A watering can lies on its side. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the bottom edge from the square; a dead end against the wall. Frame the walkable ground with taller things nearer the camera than the ground's edge (the drooping sunflowers, bean poles), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: quiet and wrong, the colour draining out. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters bottom, dead end.
- Pip walks behind: sunflowers, bean poles.
- `/occlusion` SAM 3 terms: earth path, wilted plants, raised bed, stone wall.
- Variant **restored**: an edit pass, plants green again.

### `h3_bean_shed_day_01` (new) — The shed the beans ate
`playable` · normal 16:9 · generic ramp · canon tag: invented

The overgrown shed from the establishing still: a puzzle or fight spot.

```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, close enough that the walkable ground is wide and fills the lower half of the picture, with only a thin band of distant horizon and sky along the top. A garden shed in a village garden, daytime, swallowed by a bean plant that has grown out of control: stalks as thick as tree trunks wrap round the shed and burst through its roof, with leaves the size of umbrellas and pods as long as boats. The shed door is just visible between two stalks. Garden tools hang half-buried in the leaves. Walkable ground, one clear continuous surface with nothing tall standing on it: enters at the left edge from the vine bridge and loops round the base of the stalks to the shed door; a dead end. Frame the walkable ground with taller things nearer the camera than the ground's edge (the bean stalks and giant leaves), overlapping its edges so a character can walk behind them; keep the middle of the ground clear. Lighting: bright daylight, blue sky with white clouds. Mood: overgrown and slightly menacing, funny up close. Avoid: no people, no animals, no characters, no lettering.
```
- Walkable: enters left, loops to the shed door, dead end.
- Pip walks behind: bean stalks, giant leaves.
- `/occlusion` SAM 3 terms: bean stalk, giant leaf, garden shed, earth path.


## Routes turned for the wide screens

A pan earns its keep when Pip walks across it, so these wide screens' routes turn. The painting run adds `A very wide panoramic picture, the scene continuing left and right, the walkable ground running across the whole width.` to the prompt and swaps the walkable sentence:

| Screen | Route now | Route wide |
| --- | --- | --- |
| `m1_reed_bridge_day_01` | bottom to top | left to right, the reed walkway runs across the pool |
| `m1_reed_bridge_day_02` | bottom, forks to top and right | left, forks to right and top |
| `m1_low_branches_day_01` | as now | left to right along the branches |
| `h1_market_day_01` | bottom to top | left (from the courtyard) to right, stalls along the top and bottom |
| `h1_approach_afternoon_01` | as now | left to right along the boardwalk, the village growing at the right |
| `r12_a_causeway_morning_01`, `r12_c_lily_flats_morning_01` | bottom to top | left to right |
| `h1_courtyard_day_01` | four edges | four edges kept; absorbs north (the top of the wide frame) and south (the bottom) screens |

Hub and fork screens (`h2_split_afternoon_01`, `r12_fork_morning_01`, `r23_fork_morning_01`, `r23_wall_approach_morning_01`, `r12_flats_low_morning_01`) keep their routes: they already leave by the side edges.
