# Battle backdrops: prompts per area (2026-12-09)

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

Turn-based fights fade from the screen into a backdrop of the same area, FF7-style: similar to the surroundings but not the same place, with open ground for the fight. Mike asked for about three remixes per area (different props and layout, same palette) so fights don't repeat. Painted with `tools/screens/bulk_paint.py --md docs/story/battle-backdrops.md` (style suffix and depth ramp as for playable screens).

Framing comes from `scripts/combat/turn_fight.gd`: 1920×1080, Pip stands lower left (500, 770), the foe middle right (1390, 470), and the text panel covers the bottom 300 px. So the open ground runs from the lower left to the middle right, the edges carry the area's character, and nothing important sits in the bottom strip.

## Parked queue: battle backdrops

### 1. `battle_marsh_a` — Marsh, reed clearing
`playable` · time: day · place: Monarch's Wallow
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a broad clearing of firm trampled mud and short grass in a marsh, open and flat, running from the lower left of the picture to the middle right. Tall reeds and cattails crowd the edges of the clearing on all sides. A still pool on the far right reflects the sky. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 2. `battle_marsh_b` — Marsh, among the pools
`playable` · time: day · place: Monarch's Wallow
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a wide island of mossy firm ground among small still pools in a marsh, open and flat, running from the lower left to the middle right. A leaning dead tree on the far left, lily pads on the pools, low mist on the water at the back. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 3. `battle_marsh_c` — Marsh, old boardwalk
`playable` · time: day · place: Monarch's Wallow
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a wide square platform of weathered wooden planks on posts over shallow marsh water, open and flat, running from the lower left to the middle right. Reeds and a few willow branches at the edges, a broken plank and a coil of rope on one corner, an upturned plastic tub floating in the water. Nothing tall stands on the platform. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 4. `battle_village_a` — Hub 1 village, back lane
`playable` · time: day · place: Monarch's Wallow village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: an open patch of packed earth and flat stones behind round thatched huts in a marsh village, open and flat, running from the lower left to the middle right. Hut walls and a washing line with cloths at the back edge, festival bunting strung overhead at the top, reeds at the sides. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 5. `battle_village_b` — Hub 1 village, pond edge
`playable` · time: day · place: Monarch's Wallow village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a flat grassy bank at the edge of a shallow village pond, open, running from the lower left to the middle right. Pale bones and bone pipes half sunk at the far edge of the pond, seed-pod lanterns on poles at the sides, a thatched roof corner at the top left. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 6. `battle_village_c` — Hub 1 village, market square
`playable` · time: day · place: Monarch's Wallow village
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: an open square of flat stones between market stalls in a marsh village, open and flat, running from the lower left to the middle right. Stalls with striped awnings and baskets at the back and sides, a toppled crate at one edge, bunting overhead. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 7. `battle_road12_a` — Road to hub 2, causeway
`playable` · time: day · place: road from hub 1 to hub 2
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a wide raised causeway of packed earth and stones across open water, flat, running from the lower left to the middle right. Bright water on both sides with lily flats, a few marker posts along the edges, distant low wooded islands. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 8. `battle_road12_b` — Road to hub 2, wood
`playable` · time: day · place: road from hub 1 to hub 2
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a flat mossy clearing in a damp wood of twisted trees with roots spreading over the ground, open, running from the lower left to the middle right. Tree trunks and ferns at the edges, shafts of light through the canopy at the top. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 9. `battle_road12_c` — Road to hub 2, tidal flats
`playable` · time: day · place: road from hub 1 to hub 2
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: wide flat tidal sand with ripples and shallow puddles reflecting the sky, open, running from the lower left to the middle right. Old wooden posts with tide marks and a beached rowing boat at the edges, sea grass at the sides. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 10. `battle_hub2_a` — Hub 2, under the stilts
`playable` · time: day · place: hub 2 (stilt village)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: an open stretch of firm wet mud beneath tall narrow huts on long wooden stilts, flat, running from the lower left to the middle right. Stilts and ladders at the edges, nets hanging to dry, a little purple-black sludge in a puddle at one corner. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 11. `battle_hub2_b` — Hub 2, raft deck
`playable` · time: day · place: hub 2 (stilt village)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a broad deck of lashed-together rafts floating on calm water, flat, running from the lower left to the middle right. Barrels, coiled rope and a folded sail at the edges, stilt huts standing in the water at the back. Nothing tall stands on the deck. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 12. `battle_hub2_c` — Hub 2, the sluice
`playable` · time: day · place: hub 2 (stilt village)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a wide wooden walkway beside a channel with a heavy sluice gate at the far end, flat, running from the lower left to the middle right. Water piled high on one side, mud on the other, purple-black sludge in the gate runners, stilt huts beyond. Nothing tall stands on the walkway. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 13. `battle_road23_a` — Road to hub 3, vine wall
`playable` · time: day · place: road from hub 2 to hub 3
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: an open meadow of short grass at the foot of a long old stone wall covered in flowering vines, flat, running from the lower left to the middle right. The wall along the back edge, wildflowers and bushes at the sides. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 14. `battle_road23_b` — Road to hub 3, terraces
`playable` · time: day · place: road from hub 2 to hub 3
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: one wide flat terrace of grass on a hillside of stepped fields, open, running from the lower left to the middle right. A dry-stone terrace wall along the back edge with the next terrace above, stone steps at one side, bean poles at the edges. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 15. `battle_road23_c` — Road to hub 3, wilted corner
`playable` · time: day · place: road from hub 2 to hub 3
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: an open patch of bare earth in a garden where the plants have wilted grey and drooping, flat, running from the lower left to the middle right. Healthy green plants at the far edges, a creeping stain of purple-black murk across one corner of the ground. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 16. `battle_hub3_a` — Hub 3, garden square
`playable` · time: day · place: hub 3 (garden village)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: an open square of soft lawn edged with flower beds in a garden village, flat, running from the lower left to the middle right. Cottages with flower-covered roofs at the back, giant bean stalks and sunflowers at the edges. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 17. `battle_hub3_b` — Hub 3, vegetable plots
`playable` · time: day · place: hub 3 (garden village)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a wide flat path of packed earth between vegetable plots, open, running from the lower left to the middle right. Huge cabbages, pumpkins and bean canes at the edges, a wheelbarrow and a watering can at one corner, a garden shed at the back. Nothing tall stands on the open ground. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```

### 18. `battle_hub3_c` — Hub 3, living bridge
`playable` · time: day · place: hub 3 (garden village)
```
Seen from a raised viewpoint about as high as a two-storey house, looking down at the ground at about 45 degrees, with only a thin band of distant horizon and sky along the top. A battle arena backdrop: a broad flat bridge woven from living vines and roots over a stream, open, running from the lower left to the middle right. Leafy railings and flowers growing along the edges, the stream glinting below at the sides, garden cottages beyond. Nothing tall stands on the bridge. Lighting: bright daylight, blue sky with white clouds. Mood: tense but bright. Avoid: no people, no animals, no characters, no lettering.
```
