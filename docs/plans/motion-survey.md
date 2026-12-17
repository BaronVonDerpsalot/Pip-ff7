# Motion survey: what in the four regions needs a Flow clip or a 3D model

2026-12-16, read from the region specs (`tools/map_board/specs/*.json`, 259 scenes: Wickwater 75, Tidesend 94, Tendwell 70, Lowmere 20), the game sidecars and DECISIONS. No scene is painted yet, so every size below is a guess from the scene's prompt text, as a share of the frame. Reference for what Flow can do: `docs/recipes/motion-overlay.md` (PR 163). Shader tricks that already exist: `docs/recipes/screens-shader-motion.md` (rivers, pond ripples, sway, hang, glints), `scripts/fountain_water.gd` (no-Flow fountain).

**Not in any spec:** waterfalls, mill wheels, windmills, glow-worms. The nearest things are the Tidesend sluice outflow and the Lowmere smoke.

## The short answer
- **Flow overlay clips: 5 likely, up to 14, plan on about 8.** A clip belongs to one painting, so a repeat in another scene is a new clip.
- **3D animated models: 2 new.** The Bog Organ (breathing) and The Clog (swells with the tide).
- **Everything else is Godot** (about 10 kinds of effect, covering well over 100 scenes).

## Flow overlay: likely yes
Needs turbulent or volumetric motion that a distortion shader makes look like wobbly glass.

| # | Region / district / scene | What moves | Size on screen | Priority |
|---|---|---|---|---|
| F1 | Wickwater / Lantern Market / Market Square (wide) | fountain jet and rings | small, 3 to 5% | Medium. The prototype already does this for Pond Square; reuse it first, `fountain_water.gd` is the fallback |
| F2 | Tidesend / Sluice Works / Sluice Yard (wide) | water rushing through the row of gates | large, 20 to 30% | High: the district's signature, and the boss area |
| F3 | Tidesend / The Divide / The Jammed Gate (wide) | brown water piled high, spilling past the half-open gate | large, 20 to 30% | High: story beat (the murk jams it) |
| F4 | Tidesend / Sluice Works / Outflow Gate (mid) | clear water running through the gate, the payoff after the boss | medium, 25 to 35% | Medium |
| F5 | Wickwater / Steam Baths / Great Bath (wide) | steam rising off a vast pool, bathers half lost in it | large, 40% | Medium: the baths are a quest district |

## Flow overlay: maybe (try Godot first, Flow only if it falls short)
| # | Scene | What moves | Size | Why Godot may be enough |
|---|---|---|---|---|
| M1 to M4 | Lowmere / Smoke Basin: Rim Square, Bridge of Wisps, Arena Floor (Arena), Rim Ledge | the lake of slow purple smoke, wisps drifting over it | huge, 30 to 60% | A masked two-layer scrolling-noise smoke, tinted and lit, may read well at this slow speed. This is the region's whole look, so judge it early. The other 14 smoke scenes use the same Godot smoke |
| M5 | Tidesend / Sluice Works / Outflow Causeway (mid) | clear running water under the causeway | medium, 25% | River shader with flow map |
| M6 | Tidesend / The Divide / Drain Walk (mid) | water churning in a long drain | medium, 20% | River shader, faster, with foam glints |
| M7 | Tidesend / Sluice Works / Chain Gallery (mid) | churning drop below the catwalk | small, 15% | Same |
| M8 | Wickwater / Steam Baths / Bathhouse Forecourt (wide) | steam pouring from the roofs | small, 15% (top of frame) | Soft steam particles |
| M9 | Tendwell / The Wilt / Fungus Heart (wide) | huge pale mound pulses, thick spore clouds, the finale | medium, 20% | Cut-out mound with a scale pulse plus spore particles; only worth Flow for the finale's wow |

## 3D animated model (recommended over Flow)
- **The Bog Organ**, Wickwater: a moss-backed giant asleep in the pond, chest rising, pipes, a bubble at one nostril. It appears from several angles (Organ Courtyard wide at 30 to 40% of the frame, Under the Snout close up, Belly Shallows, Listening Horn, and in the distance from the Bathhouse Balcony), and a clip can't be reused across angles. Its snore is also the game's clock for the lantern pulse. One model, one breathing loop, built through the creature kit.
- **The Clog**, Tidesend / Sluice Works / Main Sluice: a purple-black blob that swells and shrinks with the tide; the spec says high-water and low-water variants only. A boss, so a creature-kit model with two states. The water churning at its sides is the F2 kind of effect (fold it into F2's family if wanted).

## Godot effect (no Flow, no model)
Counted by scenes whose prompt mentions them.
- **Lantern pulse and flicker** (Wickwater's signature): a glow layer masked to the painted lanterns, brightness driven by the Organ's clock. About 40 Wickwater scenes plus the Tidesend lantern boats and Tendwell's amber jars. One effect, zero clips. It needs a lantern mask per scene, which the occlusion and mask tool already makes.
- **Candles, fires, boiler grates** (Hedgehog Hollow, Cellar Shelter, Honey Stall, Smithy, Boiler Room, Keeper's Lodge lamps): a flicker on a small light. Tiny on screen.
- **Smoke and the Lowmere wisps**: the smoke is the M1 to M4 note above. The five wisp shapes (frog, heron, otter, newt, rabbit) sit in rows or drift slowly: reuse creature-kit models or sprites under a ghost shader, nothing new to animate.
- **Steam from food and chimneys** (dumpling stand, kitchen, pies, foot bath, canal, compost heaps, cottage chimneys): steam particles.
- **Banners, flags, bunting, washing lines, nets, towels** (about 25 scenes: bridges, Gala Pier, Fête Floor, Reach Terrace flags, Drying Frames, Washing Lines): the existing `hang` and `sway` shaders.
- **Calm water, tide marks, ponds, canals** (Organ pond, Reed Row, most of Tidesend): the existing river and pond water shader. The tide itself is a state, not constant motion: painted low and high variants with a cross-fade.
- **Spores, bees, fireflies, glow mushrooms, drips** (Wilt, Sunflower Square, Shellingham's Shade, Drain Culvert, Tendwell fog glass): particles. Firefly is already lit by Godot lighting (DECISIONS).
- **Turning machinery** (crank wheel in Winch House, flywheels in Winch Hall, the Arena sluice wheel): rotate a cut-out layer, and only while it is being used.
- **Boats, ferry, swaying bridges** (Floating Market, Rope Ferry, Net Bridge): bob or slide a cut-out layer.
- **Tide bell**: rings at every turn of the tide, so it is an event, not constant motion: a swing on the cut-out bell on cue.
- **Fountains in Tendwell** (Sunflower Square bird bath): `fountain_water.gd`, trickle only.
- **The creeping wilt**: story-driven, already a 3D Godot job (DECISIONS), not a clip.

## How many unique clips
| Group | Clips |
|---|---|
| Likely (F1 to F5) | 5 |
| Maybe (M1 to M9) | up to 9 |
| **Total** | **5 to 14, plan about 8** |
| 3D models | 2 (Organ, Clog) |

That is roughly 3 to 5% of 259 scenes. Repeats collapse: all lanterns, flags, steam and candles are zero clips each, and the 14 other smoke scenes in Lowmere share the Godot smoke.

## Things to know before spending
- A clip needs its painting finished first, and sits over that painting only.
- Dusk and night variants (the Wickwater festival, the finale) come from lighting. Whether an overlay tints correctly with the painting under it is not tested.
- Only a made-up clip has been through the overlay route so far. The first real Flow clip (F1 is the cheapest to try) settles whether this plan holds. The overlay's json is not yet in the export include filter (see the recipe's gotchas).
- Order I would take: the Godot smoke test for Lowmere (decides M1 to M4), then F1 as the first real Flow clip, then F2 and F3 together (same water look).
