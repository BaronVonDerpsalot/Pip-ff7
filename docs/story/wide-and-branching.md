# Wide, tall and branching screens: a shortlist (proposal)

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

A proposal for Mike, 2026-12-09. Nothing here is decided: which screens go wide is "decided screen by screen" (DECISIONS, 2026-11-28), and any change to layout or branching is his call. If he says yes to any of it, it gets a DECISIONS line and the Story Room is updated, and this file is then out of date. None of it touches the slice.

## What already exists

- **The engine side is done.** `scripts/screen.gd` gives any painting bigger than the view a `Camera2D` that follows Pip with a dead zone and stops at the painting's edges. It limits both axes, so a tall painting scrolls vertically with no new code. `marsh_wide.tscn` is a working 3840×1080 (3.6:1) example, outpainted with `tools/wide/comfy_outpaint.js`.
- **Scripted pans** (camera moves on its own, Pip not following) exist in the title screen test (PR 39).
- **The world is less linear than the prompt file makes it look.** `screen-prompts.md` is a paint queue in game order, so it reads A > B > C. The Story Room itself has: hub courtyards with exits on all four edges, side streets and side-quest screens, two three-route roads (hub 1 to 2, hub 2 to 3) that split at a fork and rejoin, and optional diversions. The real linear stretch is the opening marsh, and hub 3, which is one drafted screen so far.

## Art approaches

| Code | Shape | How | Risk |
| --- | --- | --- | --- |
| **W1** | Wide, up to about 2.5:1 | One FLUX pass with the generic ground ramp stretched sideways (the ramp only changes top to bottom, so widening it is free). Likely painted smaller (e.g. 1792×768) and upscaled, because FLUX-dev starts repeating things above about 2 MP. | Untested at this ratio with the Ghibli LoRA. Repeated huts or trees are the usual failure. One test screen first. |
| **W2** | Very wide, 3:1 and up | Paint the middle 16:9, then outpaint in overlapping tiles over one continuous ramp (`comfy_outpaint.js`, as `marsh_wide`). | Seams and drifting horizon. Each needs a look by eye. |
| **T1** | Tall (vertical pan) | Only where the thing rises *towards* the camera: a hillside, a tree, a tower, terraces. Its face stays at one distance, so Pip stays the same size as he climbs. Needs its own depth map (a tilted plane or a rough Blender block-out), not the ground ramp, and a portrait-ish canvas like 1080 wide by 1600 to 2000 tall. | Hardest of the three. A tall painting of flat ground at 45° doesn't work: the top recedes and shrinks, and Pip would have to shrink with it. |
| **S** | Scripted pan | A wide or tall still the camera sweeps across once, for a reveal, then settles (FF7's "first look at the town"). Same painting rules as above. | Low. Not gameplay, so no occlusion work. |

A wide screen also changes its route: a pan earns its place when Pip walks **across** it (left to right). Most queue screens enter at the bottom and leave at the top, so going wide means turning the route, and the neighbouring screens' exits move with it.

## Shortlist: wide (W1 unless marked)

Strongest first. Variants (dusk, night, states) go wide with their base.

1. **`h1_courtyard_day_01`** (+ dusk, night, festival 58 to 60, hypnotised 74): the hub of hub 1, and the screen the player sees most. FF7's sector squares are exactly this. Proposal: one wide courtyard with the pond and sleeping Organ in the middle, which also **absorbs `h1_courtyard_north_day_01` and `h1_courtyard_south_afternoon_01`** as its two ends (one big screen instead of three small ones). W2 if it absorbs both.
2. **`h2_split_afternoon_01`** (+ dusk): the divide. Flooded half on the left, beached half on the right, jammed gate in the middle, the two dukes glaring across it. The whole hub's problem in one pan. Its route already runs left and right.
3. **`r23_wall_approach_morning_01`** (+ wilt): a long vine-covered wall where all three routes meet, entering from left, bottom and right. A pan along the wall sells "long" and lets each route arrive at its own end. W2 is worth it here.
4. **`m1_reed_bridge_day_01` and `_02`**, **`m1_low_branches_day_01`**: the chase. A chase wants the camera moving; FF7 did its chases on scrolling screens. Turn the reed walkway to run across the pool.
5. **`r12_flats_low_morning_01`** (+ `r12_flats_rush_midday_01`): the tidal flats where the three routes rejoin. Big and empty is the point, and the tide rushing across a wide screen is a good moment.
6. **`h1_approach_afternoon_01`** (+ dusk): the boardwalk into hub 1. A long approach with the village growing on the horizon.
7. **`h1_market_day_01`**: market lanes are wide in every FF7 town; stalls both sides, walked along. Turn its route to run across.
8. **`h2_drowned_market_day_01`**: the raft market, a row of rafts walked across.
9. **`r12_fork_morning_01`** and **`r23_fork_morning_01`**: three exits on three edges already. Wide gives each route room and makes the choice feel like a choice.
10. **`r12_a_causeway_morning_01`** and **`r12_c_lily_flats_morning_01`**: long straight stretches, the first screen of their route. Lower priority: nice, not needed.
11. **`m1_scattered_tubs_day_01`**: "wider marsh" is in its brief already.

Reveal pans (S, wide): `h1_gate_dusk_01` (first glimpse of the Organ), `r12_flats_first_sight_dusk_01` (first sight of hub 2).

## Shortlist: tall (T1)

1. **`h1_squirrel_tree_day_01`** (+ dusk, `h1_sq_bunting_tree_day_01`): an enormous tree with doors and balconies. Pip climbing it is the best vertical screen in the game. Today its route is a dead end at the foot; going tall means letting him go up.
2. **`m1_hill_path_dawn_01`**: a zigzag path up a hillside, already climbing. Firefly's entrance down it works as a scripted downward pan (S).
3. **`r23_c_terraces_morning_01`**: stepped fields up a hillside, climbed by stone steps. Each wall is a natural stop.
4. **`h2_rope_walkways_day_01`**, **`h2_tide_bell_dusk_01`**, **`h2_tallest_hut_night_01`**: hub 2 is huts on tall stilts. A tall walkways screen is how you'd show the high route. The bell tower works as a reveal (S).
5. **`m1_treetop_post_day_01`**: the squirrels' treetop route, an oddity. Lowest priority.

Reveal pan (S, tall): `h1_organ_low_dusk_01`, the sleeping giant "close to its scale". A slow tilt up the Organ's body is the moment hub 1 is built round. Likewise `r23_first_sight_dusk_01`, looking up at hub 3's gate.

## Where the chain could branch more

1. **The opening marsh** (29 screens) is the one truly linear stretch, with a single fork (`m1_deeper_bog_day_02`, to the slippery gulch). Proposal: make the fork a small marsh crossroads. The gulch and the scattered tubs become a side loop that comes back, and the toad's house a side branch off it, rather than stops on the way. Lets the player wander in the first area, which is where it matters most that the world feels big.
2. **Hub 1's side streets** each hang off the courtyard on their own. Proposal: join two or three of them into a loop round the back of the huts (back lane to washing lane to fairy nooks), so the village has a "round the back" like FF7's Sector 7 slums.
3. **Hub 2's high route.** The rope walkways (above) become a second way across the divide, over the jammed gate, so the hub has a ground level and a high level. Fits the stilts, and gives the tall screens a job.
4. **The two three-route roads** already branch. One cheap addition: a single crossing point between two routes (e.g. route B's root walkways looking down on route A's causeway, with a way down), so they feel like one landscape rather than three corridors.
5. **Hub 3** has one screen. Designing it as a hub from the start (centre plus three or four branches) costs nothing now and much more later.
6. **The world map test** (PR 57) is another way to break the chain: hubs joined by a walkable map, FF7's own answer. Mentioned only, as it's a bigger direction change.

## If Mike says yes

Cheapest proof first: one W1 screen (`h2_split_afternoon_01` or the hub 1 courtyard) painted at about 2.3:1 with the stretched ramp, dropped into the game, and walked. If that holds, the rest of the wide list follows the same route, and T1 gets one trial on the squirrel tree with its own depth map.
