# Wickwater props: list, image prompts and the trial set

Brainstorm of 2026-12-19 (THE-198), for the user to correct. Everything a Wickwater district could need outdoors, as single-object image prompts to paint on RunPod (FLUX + the Ghibli LoRA stack) and then turn into 3D with Meshy. Who wears or owns what, and why it looks the way it does: `docs/art/faction-bible.md`. Scenes and districts come from the map board spec `tools/map_board/specs/wickwater.json`.

Nothing here has been generated. Running anything costs money and waits for the user's yes (CLAUDE.md, "Money").

## How a prop gets made
1. **Concept image on RunPod.** `python3 tools/art/prop_concepts.py --set trial --dry-run` prints the full prompts from this file; without `--dry-run` and with `--pod <podId>` it paints them (FLUX.1 dev fp8, 1024x1024, euler/simple, 28 steps, FluxGuidance 3.5, no negative prompt). Pod how-to: `docs/recipes/comfyui.md`. Seeds 101, 202, 303; seed luck beats LoRA choice (`recipes/painting-from-blockout.md`).
2. **LoRA stack:** Ghibli-Art 0.6 plus Ghibsky 0.6 with "Ghibli Art, GHIBSKY style painting," at the start (`recipes/runpod-models.md`). Ghibsky was trained on landscapes and skies, so on a lone object it may add ground or sky; the trial paints each prompt with the stack and with Ghibli-Art 1.0 alone (the house concepts' setting) to find out.
3. **Pick** the cleanest silhouette by eye on a contact sheet. Then strip the ground patch, signature and background: `python3 -I tools/art/clean_concept.py <in.png> <out.png>` (rembg; needs `pip install "rembg[cpu]"`).
4. **Meshy image-to-3D** from the picked image (the user's rule: every Meshy job starts from a RunPod image, `recipes/house-models.md`): small props t2.5 geometry with n1 texture (about 15 credits); hero props 7.5 with n1 (about 30 credits, as for the quest props, DECISIONS 2026-12-18). Cut any baked ground slab in code.
5. **Shrink and place:** `tools/the177/shrink_glb.py`, `tools/town3d/decimate_glb.py` (`recipes/house-models.md`, section 5).

### Painterly, but Meshy-safe
Meshy bakes whatever light and shading the picture has into the texture (`recipes/npc-repaint-bake.md`). So the prompts ask for painterly *brushwork and colour* but **even, soft front light and no cast shadow**, one object, on plain white. If the painterly brushwork bakes badly, the fallback is the flat cel wording the creatures used. The trial tests this on three Meshy picks.

### Prompt gotchas this file follows
- Name the object and its parts; style words do not carry a region, nouns and materials do (`plans/region-looks.md`).
- No negatives: FLUX has none, and "no trees" adds trees (`recipes/house-models.md`). Say what is there ("alone on an empty plain white background").
- No lettering: signs, notices and boards are painted **blank**; words go on in-engine.
- No glow words in day props (`plans/region-looks.md`); lanterns are painted unlit, Godot lights them.
- Keep cloth off roofs on anything that will be recoloured (`recipes/house-models.md`).

### The prompt shell
A full prompt is: **prefix + subject + region palette + suffix**. The script builds it; the blocks below are its source, so edit them here.

```prompt-prefix
a single game prop concept painting, hand-painted with soft visible brush strokes and rich warm colours, sparse dark red-brown ink lines along the edges, even soft front lighting, one object only, the whole object visible and centred, three-quarter view from slightly above, alone on an empty plain white background,
```

```prompt-suffix
clean simple readable silhouette, nothing else in the picture
```

Region palettes (chosen by the id's first letters):

```prompt-regions
ww: in the Wickwater festival-town style, vermilion-red lacquered wood, jade-green glazed clay, cream plaster, dark stained timber and brass fittings,
ts: in the Tidesend bayou style, weathered silver-grey planks, tarred rope, rusted tin, faded turquoise and coral paint,
tw: in the Tendwell garden-village style, honey stone, white-painted iron, wicker, terracotta and striped red and cream canvas,
ov: weathered pale grey stone and old grey timber,
lw: broken wet slate, silt and rusted iron, stained by old high water,
sr: old and worn, a findable relic,
```

LoRA lead-ins (the script swaps these in front of the prefix):

```prompt-loras
stack: Ghibli Art, GHIBSKY style painting,
art: Ghibli Art,
```

## Ids, regions and files
Every finished prop is linked to its region, because small history details drift between regions (`faction-bible.md`, section 7).
- Id: `<region>_<district>_<name>`. Regions: `ww` Wickwater, `ts` Tidesend, `tw` Tendwell, `lw` Lowmere; overworld stretches `ov`; series findables that can turn up anywhere `sr`.
- Wickwater districts: `all` (region-wide kit), `oc` Organ Courtyard, `lm` Lantern Market, `rr` Reed Row, `bg` Bandstand Green, `ch` Committee Hall (with the Kitchen Yard and the Nutkeep), `sb` Steam Baths (with the Foot Bath Garden and the Visitors' Landing).
- Concept images: project files `art-concepts/<region>/<id>_<lora>_s<seed>.png`. Models: `assets/props/<region>/<district>/<id>.glb`.
- **Route:** `M` Meshy image-to-3D; `T` TRELLIS.2 (plain boxy shapes only, `recipes/house-models.md`); `C` a flat card cut out of the concept (`tools/look3d/cutout.py`) for cloth, paper and thin things; `H` have already (path given); `K` a Kenney kit piece in `assets/fancy_world/` already does it.
- **Tier:** 1 = a Wickwater square already places one (the board's prop words: lamp 52, crate 24, fence 19, bench 13, barrel 10, stall 9 and so on) or a quest needs it; 2 = makes a square feel lived-in; 3 = dressing for later.

---

## Region-wide kit (`ww_all_`)

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ww_all_lantern_pod | M | 1 | lamplighters | one dried teardrop-shaped seed-pod lantern of lanternwort, papery ribbed husk the colour of old gold, a small round opening near the top, hanging from a short twisted reed cord, unlit |
| ww_all_lantern_post | M | 1 | marsh folk | a tall dark timber lantern post with a short vermilion crossarm and an iron hook, one seed-pod lantern hanging from the hook, a small jade clay cap on top, a squared stone foot |
| ww_all_lantern_post_low | M | 1 | marsh folk | a knee-high timber boardwalk lantern post with a tiny jade clay roof, one small seed-pod lantern hanging under it |
| ww_all_stone_lantern | M | 1 | marsh folk | a squat mossy grey stone garden lantern with a wide round cap, a niche in the middle holding a seed-pod lantern, a stubby round base |
| ww_all_stone_guardian | M | 1 | marsh folk | a small round-bellied frog statue carved from grey stone, the whole statue plain weathered grey stone with no paint, sitting on a low stone plinth, eyes shut tight as two closed curved lines, both hands pressed over its ears, a patch of moss on its head, a little vermilion cloth bib tied round its neck |
| ww_all_barrel | M | 1 | none | a dark timber barrel with two brass hoops and one painted vermilion band, a round wooden lid |
| ww_all_crate | T | 1 | none | a plain timber crate with rope handles on the sides and a slatted lid |
| ww_all_bench | M | 1 | none | a slatted dark timber bench with curved vermilion-lacquered arms and short sturdy legs |
| ww_all_reed_fence | M | 1 | marsh folk | a fence panel of tied upright reed bundles bound with dark cord between two short vermilion posts |
| ww_all_rail_fence | M | 1 | marsh folk | a section of vermilion-lacquered timber railing with round posts and a single top rail, brass caps on the posts |
| ww_all_humpback_bridge | M | 1 | marsh folk | a small humpback footbridge of dark planks with vermilion-lacquered railings and brass post caps, a gentle high arch |
| ww_all_stilt_platform | T | 1 | marsh folk | a square plank platform standing on four tall timber stilts, a short ladder up one side |
| ww_all_signboard | M | 1 | marsh folk | a blank hanging wooden signboard on a curled iron bracket, the board edged in vermilion with a small jade tile hood above it |
| ww_all_noren_curtain | C | 1 | marsh folk | a short split doorway curtain of vermilion cloth in three panels hanging from a dark wooden rod, a gold beat-dot pattern near the hem |
| ww_all_banner | C | 2 | marsh folk | a long narrow vertical cloth banner on a dark pole with a crossbar, vermilion cloth with a gold row of one large and three small dots, the bottom edge cut in a wave |
| ww_all_bunting | H | 1 | festival | `assets/creatures/props/bunting_strip.glb` (quest strip); long runs are built in-engine from it |
| ww_all_wiping_mat | C | 1 | treaty | one plain woven reed doormat lying flat on the ground, rectangular, seen from above at an angle, just the mat alone with no door, no wall and no plants |
| ww_all_ridge_pipes | M | 2 | marsh folk | a roof-ridge ornament of five short upright clay organ pipes of different heights on a curved jade tile base |
| ww_all_eave_bell | M | 3 | marsh folk | a small brass bell hanging from a short carved timber bracket by a red cord |
| ww_all_wind_chime | M | 3 | marsh folk | a wind chime of short hollow reed tubes and one small brass bell hanging from a round wooden disc |
| ww_all_water_butt | M | 2 | none | a squat round wooden water tub with brass hoops under a short length of clay downpipe |
| ww_all_steam_vent | M | 2 | none | a short round clay vent chimney rising from the ground with an iron grille on top and a jade glazed collar |
| ww_all_planter | M | 2 | none | a round jade-glazed clay planter holding a tidy clump of green reeds |
| ww_all_sack_pile | M | 2 | none | a small heap of three plump tied hessian sacks |
| ww_all_mooring_post | M | 2 | none | a stout tarred mooring post with a loop of thick rope round it |
| ww_all_rowboat | M | 2 | none | a small round-ended wooden rowboat with two oars resting inside |
| ww_all_notice_post | M | 2 | committee | a short square timber post with three blank paper notices pinned on it, each notice with three small ribbons at the corner |
| ww_all_clause_doorpost | M | 2 | treaty | a single timber doorpost with a small blank teal-painted board fixed at eye height and a wavy carved water line round its foot |
| ww_all_tub_prodded | M | 2 | tubfall | a round lidded ice cream tub frosted white lying in a little clump of reeds, a long thin stick leaning against it |
| ww_all_ice_cream_tub | H | 1 | tubfall | `assets/creatures/props/ice_cream_tub.glb` |
| ww_all_handcart | H | 1 | none | `assets/creatures/props/hand_cart.glb`; wheelbarrow `assets/creatures/wheelbarrow` |
| ww_all_stepping_stone | K | 2 | none | `assets/fancy_world/models/path_stone.glb` |
| ww_all_log_pile | K | 2 | none | `assets/fancy_world/models/log_stack.glb` |

Trees, bushes, reeds and grass are cut-out cards from the foliage work (THE-182), not props here. Long runs of lantern strings and bunting are built in-engine from the single pieces.

## Organ Courtyard (`ww_oc_`)
The pond, the Organ and the boardwalks. The Organ itself is a creature model (`assets/creatures/bog_organ_asleep`).

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ww_oc_lantern_gate | M | 1 | marsh folk | a tall timber gateway arch with two thick vermilion posts, a curved jade-green tiled roof with upturned eaves across the top, three seed-pod lanterns hanging under the beam, stone feet |
| ww_oc_listening_horn | M | 1 | marsh folk | a huge brass listening horn with a wide flared bell mounted on a dark timber stand with a turning wheel, a little stool beside it |
| ww_oc_first_shrine | M | 1 | marsh folk | a tiny timber shrine on a stone base with a curved jade-green tiled roof and vermilion posts, one old seed-pod lantern inside, a shallow clay offering dish in front |
| ww_oc_pond_post | M | 2 | treaty | a mossy timber pond post with three painted wavy water-line marks at different heights, a small brass ring near the top |
| ww_oc_pot_rail | M | 2 | committee | a length of boardwalk rail with a row of copper pots hanging from it on hooks, close together |
| ww_oc_hush_board | M | 2 | marsh folk | a low blank timber board on two short legs, a painted gold row of one large and three small dots along its top edge |
| ww_oc_offering_dish | M | 3 | marsh folk | a shallow round clay offering dish on three stubby feet holding a few small reed whistles |

## Lantern Market (`ww_lm_`)

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ww_lm_stall_a | M | 1 | marsh folk | a small timber market stall with a counter, a sloping cloth awning in vermilion and cream stripes on two poles, a short split curtain at the back |
| ww_lm_stall_b | M | 1 | marsh folk | a small timber market stall with a counter, a flat cream cloth awning on four poles, a row of hooks along the front edge |
| ww_lm_lantern_stall | M | 1 | marsh folk | a lantern maker's stall with a counter piled with bamboo lantern frames and paste pots, many unlit paper lanterns of different colours hanging from the awning frame |
| ww_lm_lantern_rack | M | 1 | marsh folk | a tall wooden rack hung with unlit round paper lanterns in red, white and gold |
| ww_lm_ice_cream_counter | M | 1 | tubfall | an ice cream counter with red and cream stripes, a glass-fronted case of round tubs, a wide ledger and pencil on the counter top |
| ww_lm_tally_board | M | 2 | tubfall | a blank dark chalkboard on a wooden easel with a short row of chalk tally marks drawn along the bottom and a little stub of chalk on the ledge |
| ww_lm_dumpling_cart | M | 1 | marsh folk | a dumpling stand on two wheels with a tall stack of round bamboo steamers on a small stove, a vermilion cloth hood over it |
| ww_lm_steamer_stack | M | 2 | marsh folk | a stack of four round bamboo steamer baskets with a woven lid |
| ww_lm_stool | M | 2 | none | a low round wooden stool with three legs |
| ww_lm_sweet_jars | M | 2 | marsh folk | a small wooden shelf rack holding rows of glass jars filled with bright round lollies |
| ww_lm_fountain | M | 1 | marsh folk | a small round stone market fountain basin with a stone frog on a pillar in the middle spouting water from its mouth, moss in the joints |
| ww_lm_mistle_lamp | M | 1 | lamplighters | an old tall iron lamp post with a square glass lamp head, a tiny round fairy door and a minute window tucked into the lamp head, ivy curling up the post, a mossy bench at its foot |
| ww_lm_notice_board | M | 1 | committee | a big timber notice board under a small jade-tiled roof, covered in blank pinned paper notices, each with three tiny ribbons |
| ww_lm_rain_barrel_pulpit | M | 1 | unwrung | a big old wooden rain barrel brimming with water, a short cut-off downpipe pouring into it, a ring of pond weed hung over its rim and a wooden ladle hooked on the side, a little step in front |
| ww_lm_awning_cloth | C | 2 | marsh folk | a sagging striped vermilion and cream cloth awning seen from slightly above |
| ww_lm_fruit_stack | H | 1 | none | `assets/creatures/props/fruit_stack.glb`, `apple_basket.glb` |
| ww_lm_ledger | H | 1 | tubfall | `assets/creatures/props/ledger_pencil.glb` |

## Reed Row (`ww_rr_`)
Lower and older than the rest of town: reed thatch, round shapes, fewer lacquered posts (`faction-bible.md`, 2.1).

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ww_rr_washing_posts | M | 1 | none | two leaning timber posts with a sagging washing line between them, wooden pegs on the line |
| ww_rr_frog_washing | C | 2 | none | a row of tiny frog clothes pegged on a line, small striped shirts, a little round hat and a pair of socks |
| ww_rr_ribbon_gate | M | 1 | frogmatists | a small round-topped garden gate of woven reeds tied with green and gold ribbons, a tiny gilt crown ornament on each gatepost |
| ww_rr_toad_gate | M | 1 | none | a firmly shut garden gate set in a short section of tall clipped hedge, rags stuffed in every gap, a blank wooden board hung crooked on it by one nail |
| ww_rr_lily_throne | M | 1 | frogmatists | a garden throne made from a huge dried lily pad lacquered green and edged in gilt, set on a short carved timber stand, a small damp velvet cushion on the seat |
| ww_rr_wiping_tray | M | 1 | reformed church | a woven reed doormat soaking in a shallow rectangular stone tray of water, a small glazed teal water dish beside it, the tray carved with a footprint above a wavy line |
| ww_rr_punt | M | 2 | none | a long flat-bottomed canal punt of dark planks with a long pole lying along it |
| ww_rr_store_bundles | M | 2 | none | a stack of small glass jars and bundles of string tied with twine on an upturned crate |
| ww_rr_stove | M | 2 | none | a small round iron pot-belly stove on short legs with a kettle on top and a stubby chimney pipe |
| ww_rr_lily_doorstep | M | 2 | frogmatists | a doorstep made of three stacked flat lily pads on a stone, a tiny green and gold pennant on a stick beside it |
| ww_rr_reed | H | 1 | band quest | `assets/creatures/props/reed_clump.glb` |

## Bandstand Green (`ww_bg_`)

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ww_bg_music_stand | M | 1 | band | a black and vermilion lacquered music stand holding one loose sheet of paper, a pair of cloth-padded drumsticks hanging from its side |
| ww_bg_muted_horn | M | 2 | band | a small curled brass horn with a soft felt mute pushed into its bell |
| ww_bg_race_arch | M | 1 | festival | a simple timber arch of two tall poles and a crossbar wound with vermilion, gold and cream cloth bunting |
| ww_bg_hay_bale | T | 1 | none | a rectangular golden hay bale tied with two strings |
| ww_bg_game_stall | M | 1 | festival | a festival game stall with bright cloth curtains on both sides and three stepped shelves of small wooden prize toys at the back |
| ww_bg_ring_toss | M | 1 | festival | a ring toss stand of stepped wooden shelves holding rows of green glass bottles, wooden rings hanging from a peg on the side |
| ww_bg_drying_frame | M | 1 | band quest | a tall rectangular timber drying frame with a round drum skin stretched on cords in the middle, a bucket of pegs at its foot |
| ww_bg_paint_pots | M | 3 | festival | a row of four small paint pots in red, gold, green and cream with brushes resting across them |
| ww_bg_tea_urn | M | 2 | band | a big brass tea urn with a little tap on a small trestle table with a stack of cups |
| ww_bg_float_lantern | M | 2 | marsh folk | a paper lantern sitting on a small floating raft of folded leaves, unlit |
| ww_bg_picnic_blanket | C | 2 | none | a checked picnic blanket spread flat, seen from above at an angle |
| ww_bg_drum_skin | H | 1 | band quest | `assets/creatures/props/drum_skin.glb`; drum `log_drum.glb`; barrow `assets/creatures/wheelbarrow` |

## Committee Hall, Kitchen Yard and the Nutkeep (`ww_ch_`)

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ww_ch_treaty_stone | M | 1 | treaty | a tall unpainted grey standing stone with a webbed footprint carved into each face, the left half darker grey stone wet and covered in moss, the right half pale dry grey stone, plain natural stone colours only |
| ww_ch_registration_desk | M | 1 | committee | a small timber trestle desk with no banner, three rubber stamps on a little stand, three inkpots in a row, a tin cash box and a pile of paper forms tied with ribbon |
| ww_ch_ballot_box | M | 2 | committee | a wooden box with three slots in its lid, each slot edged in a different colour, brown, gold and blue, a tiny padlock on the front |
| ww_ch_pillar_notices | M | 2 | committee | a round vermilion timber pillar with three blank paper notices nailed to it, each with three ribbons, on a stone base |
| ww_ch_nutkeep_trunk | M | 1 | squirrels | a section of a giant old tree trunk with a small round wooden door at the bottom, a tiny window higher up and a rope ladder hanging down its side, thick roots spreading at the base |
| ww_ch_squirrel_nest | M | 1 | squirrels | a big messy squirrel nest of twigs and leaves woven with coloured ribbons, a coiled string poking out of it, sitting in the fork of a thick branch |
| ww_ch_nutkeep_platform | T | 2 | squirrels | a small square plank platform with a low rope rail, made to sit high in a tree |
| ww_ch_acorn_lantern | M | 2 | squirrels | a hanging lantern made from a huge acorn cup with a seed-pod lantern sitting inside it |
| ww_ch_festival_stove | M | 1 | committee | a big outdoor brick stove with two fire mouths, stacked high with copper pots and pans, a stubby chimney |
| ww_ch_pot_stack | M | 1 | committee | a tall wobbly stack of copper pots, pans and lids |
| ww_ch_kitchen_table | M | 2 | none | a long scrubbed kitchen table with bowls, a chopping board and a heap of round vegetables |
| ww_ch_acorn_chain | H | 1 | committee | `assets/creatures/props/acorn_chain.glb`, `acorn_trinket.glb`, `band_string.glb` |

## Steam Baths, Foot Bath Garden and the Visitors' Landing (`ww_sb_`)

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ww_sb_foot_bath | M | 1 | reprieve | a round stone foot bath basin full of warm water, a rim of flat stones to sit on, mossy rocks round one side |
| ww_sb_towel_rail | M | 1 | none | a vermilion lacquered timber rail with three folded white towels and one striped towel hung over it |
| ww_sb_luggage | M | 1 | visitors | a stack of travellers' luggage, two small trunks with brass corners and a cloth bundle tied to a stick |
| ww_sb_wash_bucket | M | 2 | none | a round wooden bath bucket with a long-handled wooden ladle resting across it |
| ww_sb_shoe_rack | M | 2 | none | a low wooden shoe rack with pairs of small slippers in cubbies |
| ww_sb_steam_pipe | M | 2 | none | a short run of iron pipe with a brass wheel valve and a curl of pipe going into the ground |
| ww_sb_visitor_boat | M | 2 | visitors | a small timber passenger boat with a curved cloth canopy and a bench inside, a lantern pole at the bow |
| ww_sb_waiting_shelter | M | 2 | visitors | a small open waiting shelter of four vermilion posts and a curved jade-tiled roof, two benches under it |

## Houses and big structures (house route, not the prop shell)
These use the house concept script, `tools/houses/houses.py` (its `STYLE` and `RULE`: one flat roof colour, trim a clearly different hue), then Meshy (`recipes/house-models.md`). Already made: `assets/houses/wickwater/` (single, row, shop, stilt, inn). Still needed for the board's scenes, as `TYPES` lines to add:
- **reed hut** (Reed Row, `hut` x7): "a small round frog house with plaster walls and a domed reed-thatch roof, a round door and two round windows". Thatch is not jade tile, so the roof hue window needs its own preset.
- **lily house** (Bulratha's): "a grand round frog house with a tall domed reed-thatch roof, a lily-pad terrace round the door and a tiny pond beside it".
- **toad's cottage**: "a squat single-storey cottage with its shutters nailed shut and a low sagging roof".
- **committee hall**: "a tall timber hall with three stacked curved-eave roofs, broad steps up to wide doors, round pillars along the front".
- **bathhouse**: "a tall many-storey bathhouse with red balconies on every floor and stacked curved-eave roofs, steam vents on the ridges". The biggest model in town; may need TRELLIS-free Meshy at 7.5 and a higher face budget.
- **bandstand**: "a raised round open bandstand with eight thin posts and a curved lacquered roof, a low rail round the boards".
- **barrow shed**: "an open-fronted timber shed with a single sloping roof".
- **corner store and sweet shop**: the existing shop with its recolour presets.

## Painted interiors (no props needed)
Interiors are painted scenes made with FLUX and no control models (DECISIONS 2026-12-19), so they need dressing words, not 3D props. Words to carry into each painting so it matches the factions:
- **Lantern Workshop:** half-made paper lanterns, bamboo ribs, paste pots, finished pods hanging from rafters.
- **Fortune Teller's Nook:** low round table, single lantern, beaded curtain of glass floats (a Court of Bubble-Readers cousin), a pewter bowl of water.
- **Bulratha's Parlour:** lily-pad throne on a dais, damp velvet cushions, gilt-framed portraits of frogs on lily pads eating flies, green and gold pennants.
- **Backstage Tent:** instruments wrapped in cloth, felt slippers in a row, padded drumsticks, the reed-tea urn.
- **Committee Chamber / Minutes Room / Counting House:** everything in threes (chairs, inkpots, stamps), acorn-cup chains of office on hooks, ledgers, an abacus, coin jars.
- **Front Hall / Great Bath / Guest Corridor / Visitor's Room:** dark timber, vermilion lacquer, noren curtains, steam, towels, slippers by sliding doors.
- **Boiler Room:** iron boiler, glowing grates, coal sacks, one thin thread of purple smoke from a crack (the only purple in town).

---

## The trial set (15 prompts, several factions, ready to run)
Ten Wickwater props and five from other regions, so the bible's drift rule can be seen side by side. The script reads this block.

```trial-set
ww_all_stone_guardian
ww_all_lantern_pod
ww_rr_wiping_tray
ww_lm_rain_barrel_pulpit
ww_rr_lily_throne
ww_ch_registration_desk
ww_bg_music_stand
ww_ch_treaty_stone
ww_oc_listening_horn
ww_lm_mistle_lamp
ov_causeway_post
ov_true_shape_easel
ts_bubble_reading_bowl
ts_sluice_wheel
tw_judging_table
```

The five from outside Wickwater, linked to their own regions:

| id | route | tier | faction | subject |
|---|---|---|---|---|
| ov_causeway_post | M | 2 | straight line | a short square stone marker post leaning slightly, a notch cut in its flat top, a carved mark of a straight line through a circle on its face, moss at its foot |
| ov_true_shape_easel | M | 2 | true shape | a wooden painter's easel holding a map drawn as a thin nervous wobbly path in blue-grey watercolour wash, a floppy hat hung on one leg and a stick of charcoal on the ledge |
| ts_bubble_reading_bowl | M | 2 | bubble readers | a shallow pewter reading bowl of water on a short wooden stand, a tall deep-blue cylindrical hat with a clear glass bead on top resting beside it, a hand lens on a chain |
| ts_sluice_wheel | M | 2 | sluice keepers | a heavy spoked iron sluice wheel on an iron-banded oak post, a big iron key with wave-shaped wards hanging from it on a brass chain, a thick leather ledger on a little shelf |
| tw_judging_table | M | 2 | garden show | a flower and vegetable show judging trestle table with a red and cream striped cloth, a red two-tailed rosette, a beige rosette, a magnifying glass and a very thick rulebook on a strap |

### How the trial runs (needs the user's yes)
- **Concepts:** 15 prompts x 2 LoRA settings (stack, Ghibli-Art alone) x 2 seeds = 60 images at about 30 s each on a 4090, about 35 minutes with model loading: roughly **0.50 to 0.60 USD** of pod time, under the watchdog (`recipes/runpod-killswitch.md`). Command: `python3 tools/art/prop_concepts.py --set trial --loras stack,art --seeds 101,202 --pod <podId> --out <dir>`.
- **Sheet:** one contact sheet per prompt, stack against Ghibli-Art, for the user to judge by eye.
- **Meshy check:** three picks (the guardian, the wiping tray and the listening horn) through Meshy image-to-3D to see whether the painterly brushwork bakes well: about 15 to 30 credits each, **45 to 90 credits**. The coordinator runs Meshy (`recipes/house-models.md`, section 3).

## What the trial showed (2026-12-20, THE-219)
Sheets: project files `art-concepts/trial-2026-12-20/trial-sheet-1.jpg` to `-3.jpg`, full images in `full/`. 60 images, one 4090 pod, about 35 minutes.
- **The stack (Ghibli-Art 0.6 + Ghibsky 0.6) wins narrowly**: the same look as Ghibli-Art alone, but with less baked grass and ground under objects and fewer extras. Ghibsky did not add sky. Use the stack, three seeds.
- Every image keeps a small dirt or grass patch under the object and a faint "Ghibli Art" signature in a corner: crop both before Meshy.
- **The region palette pulls stone towards vermilion**: the treaty stone came out red and cream and the guardian a living green frog. Stone props now say "unpainted grey stone" in their subject (reworded above).
- Fake lettering appeared once, on a banner over the registration desk; "show" alone painted a dog show. Both reworded above.
- Seed luck still matters: one wiping-tray seed painted a door instead.

## Questions for the user
1. **LoRA:** the trial paints the stack (Ghibli-Art 0.6 + Ghibsky 0.6) against Ghibli-Art 1.0 alone, because Ghibsky may add ground and sky to lone objects. Run both, or only the stack?
2. **Painterly versus Meshy:** painterly brushwork but even light (this file's shell), with the flat cel wording as fallback if it bakes badly. Happy with that order?
3. **Picked (2026-12-20):** run the trial.
4. **Tier 1 first after the trial:** the 48 tier-1 props, batched in one pod session and one Meshy batch?
