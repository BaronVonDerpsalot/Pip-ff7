# Faction visual bible: every faction, region and place in the lore

Brainstorm of 2026-12-19 (THE-198), for the user to correct. The lore is not canon yet (it becomes canon after this game), so this file fills gaps freely. Nothing here is decided until it has a line in `docs/DECISIONS.md`.

What this file is for: one place that says what each group of people *looks like* (shapes, colours, marks, ornaments, banners, house dressing, costume bits), so every prop, house, NPC and painting made later agrees with every other one. Story facts stay in the Story Room (`docs/story/data.json`, ids in `backticks` below are its entry ids); region light, sky and painting words stay in `docs/plans/region-looks.md`. Prop lists and image prompts for Wickwater are in `docs/art/wickwater-props.md`.

How to read a faction entry:
- **Signal colour**: the one colour that says "this faction" at a glance. Two factions that share a district never share a signal colour.
- **Material**: what their things are made of. Materials follow the region (see "Drift between regions"); the signal colour and the mark do not.
- **Mark**: the sigil. Always a simple shape that reads at 64 px and can be painted, carved, stamped or stitched. No letters (FLUX paints fake lettering) and no real-world symbols (rule: no real-world references until London).
- **Body marks** stand in for tattoos: these are animals, so marks are painted skin, dyed fur bands, carved shell, ringed ankles, notched tails.
- **Prompt words**: nouns and materials to paste into an image prompt. Style words never go here (the style lives in the prompt shells in `wickwater-props.md`).

---

## 1. The grammar under everything

### 1.1 Three roots of ornament (from `the_three_makings`)
Every decorative motif in the lands descends from one of the three Makings. This is the rule that keeps a hundred factions looking like one world: when inventing an ornament, first decide which root it comes from.

| Root | Shapes | Colours | Materials | Where it shows |
|---|---|---|---|---|
| **Clay** (First Making) | round, pinched, thumb-pressed, spiral whorls, rims and lips | terracotta, ochre, kiln black, cream slip | fired clay, glaze, baked brick, roof tiles | roof tiles, pots, lamps, shrines, anything old and humble. Wickwater's tiled roofs are Clay. |
| **Flesh** (Second Making) | arches, ribs, knuckles, curved tusks, paired symmetric shapes, a heartbeat zig-zag | ivory, bone white, faded rose, dried-blood brown | bone, horn, leather, reed (reeds count as "the marsh's ribs"), hide | drum skins, ribbed reed huts, rib-vaulted halls, marrow lanterns. The Bog Organ (reeds and hollow bones) is Flesh. |
| **Brass** (Third Making) | gears, rivets, spirals of wound wire, dials, keyholes, concentric rings | brass yellow, verdigris green, rust orange, oil black | brass, iron, copper, clockwork | sluice gears, listening horns, the Spool, winding keys, Gallowmount. |

Most marsh things mix Clay and Flesh (mud, tile, reed, bone). Brass is rarer and a little holy or a little ominous wherever it appears.

### 1.2 Motifs every region knows
These recur across factions; each faction bends them to its own use.
- **The footprint**: from the Treaty of Wetfoot. A single webbed or padded footprint. Wet faiths draw it filled in, dry faiths draw it as an outline. It is the most common mark in the marsh.
- **The water line**: a wavy horizontal line. A tide mark, a flood mark, the "damp" of the Church. Painted round doorposts at the height of the last famous flood.
- **The bubble rings**: three nested circles rising. Imperial, from the Drowned Emperor's decrees by bubble.
- **The spool spiral**: a tight spiral wound round a bar, like thread on a bobbin. Mothrag and everything dated "from the Third Unspooling".
- **The lantern pod**: the teardrop seed-pod lantern of lanternwort (`lantern_pods`). Marsh-wide sign of "the tune is here".
- **The ruled line through a circle**: the Worshipful Company of the Straight Line (`wallow_causeway`).
- **The nervous squiggle**: the Brotherhood of the True Shape.
- **The beat dots**: a row of dots, one big, three small (one snore, three breaths). Wickwater musical and timekeeping mark (`wallow_reckoning`).

### 1.3 Colour discipline
- Each faction owns one signal colour; each region owns a base palette (region-looks). A prop is base palette plus one signal colour as an accent, never more than one signal colour on one prop.
- Murk purple (`#6B3FA0` family) and swirl lilac belong only to the murk. No friendly faction uses purple, so a purple thing anywhere means danger. (The shrooms are the one exception: they had purple caps in Pip 1, and they are villains.)
- Recolour safety: on houses, roof and trim hues stay apart (the `HouseModel` shader's hue windows, `recipes/house-models.md`). Faction banners and curtains never go on roofs.

### 1.4 Shape language by mood
- Friendly folk: round tops, soft corners, things that sag a little from use, slightly off-true (hand-made).
- Officials and committees: stacks, tiers, tidy rows, things in threes (three stamps, three chairs, three ribbons).
- Faiths: tall thin verticals (a candle, a post, a pipe), with one heavy round element at the base.
- Murk and villains: drips, hooks, too-long thin spikes, asymmetry, holes where there should be faces. Never round and soft.

---

## 2. The land of Monarch's Wallow (Pip 2) and its regions

The whole land is a marsh of reeds, pools and boardwalks with dry islands of town. Shared across all four regions: reeds, lily pads, boardwalks, lantern pods, the footprint and the water line. Each region's light, palette and painting words: `docs/plans/region-looks.md`. Below is only what each region adds as a culture.

### 2.1 Wickwater (region 1, the festival lantern town; Story Room `monarchs_wallow_village`)
- **Culture in one line:** a town built round a sleeping giant, where everything is quiet, polite and timed to the snore.
- **Signature ornaments:** lantern pods on strings; organ-pipe finials on roof ridges (short clay pipes, upward, in fives); the beat dots carved on lintels; small round-bellied stone guardians (frog-shaped, eyes shut, hands over ears: "don't wake him") either side of important doors.
- **House dressing:** jade-green clay tile roofs with upturned eaves, vermilion posts and trim, cream plaster (DECISIONS 2026-12-17). Noren-style split curtains in doorways in festival colours. Every door faces the Organ (`the_turning_year`); a house "done in a hurry" has its door slightly round the side. A brass listening bell under the eaves of older houses. Wiping mats at every door (Wetfoot clause), soaking wet in Reformed homes, missing in Unwrung ones.
- **Festival dress (the festival is on):** cloth bunting in vermilion, gold and cream; paper streamers; every stall has a short split curtain.
- **Sub-areas:** Reed Row is lower and older, reed-thatched and round (Flesh), less lacquer; Committee Hall is the most formal (tiers, rows, gold leaf); the Steam Baths are the tallest and reddest (the bathhouse); Bandstand Green is canvas and lawn; the Organ Courtyard is boardwalk and stone round the pond.
- **No-go:** purple anywhere friendly; glowing words in day prompts (region-looks); real Japanese lettering (a hint of Japan in buildings and festival, never in names or text).

### 2.2 Tidesend (region 2, the bayou stilt town; Story Room `stilt_village`)
- **Culture in one line:** a town on stilts over breathing mud, split down the middle by a stuck tide and two feuding frog cousins.
- **Signature ornaments:** stilts carved with family history (`stilt_raising`): every length a band of carving, the newest pale, the oldest black with tar; painted tide marks up posts; cork floats and net-weights hung like charms; jar lanterns (never paper: paper is Wickwater's).
- **House dressing:** weathered grey planks, rusted tin roofs, faded turquoise, mustard and coral shutters (region-looks). Two ladders at every door (one to the mud, one to the water). Boats tied to windows.
- **The split town:** Croaksworth's beached side leans **gilt and gold paint on crooked planks**; Spawnbury's flooded side leans **pastel and lace**. Each side flies its cousin's banner (section 3.5).
- **Region mark:** the double ladder.

### 2.3 Tendwell (region 3, the garden show village; Story Room `garden_village`)
- **Culture in one line:** an English show village where everything is judged.
- **Signature ornaments:** rosettes (on doors, gates, hedges, pots, people), climbing plants on the honours wall (`the_garden_wall`), clipped topiary in shapes of past winners (a turnip, a marrow, a bean), white-painted iron.
- **House dressing:** honey stone, thatch or old tile, cream and green shutters, white glasshouse frames, terracotta pots (region-looks). A boot-scraper and two mats at every gate (wipe both ways, `garden_folk`).
- **Region mark:** the rosette with two tails.
- **The wilt:** the same shapes drained grey-lilac with pale caps on walls; done in Godot, not as separate props.

### 2.4 Lowmere (region 4, the drowned basin; Story Room `lowmere`)
- **Culture in one line:** nobody lives here any more.
- **Signature ornaments:** what is left of older marks: half-eroded footprints and water lines on every wall, a rusted lock gate, toppled stage of an old arena, a drowned bell. Wisps take the shapes of the villagers Pip woke, so Lowmere borrows each region's silhouettes, washed pale.
- **House dressing:** none; broken slate and stone, high-water stains. The only strong colour is the purple smoke.
- **Region mark:** a footprint with a crack through it (found carved on the arena gate).

### 2.5 The roads between (overworld stretches)
- **The Straight Line Causeway** (`wallow_causeway`): a raised stone causeway, a short square post every chain's length, each with a notch on top and the ruled-line-through-a-circle mark. The causeway is almost straight; its posts lean.
- **The Dry Tower** (`the_dry_tower`): a roofless round stone tower, a doormat-shaped stone slab on its step, a candle niche by the door with a stub that never burns down (Reformed shrine, section 3.2). Dry-land stone: pale grey limestone, out of place in the marsh.
- **The Outer Gardens** (`the_outer_gardens`, road to Tendwell): overgrown terraces, a wild orchard, a cider press house; old show rosettes faded white on gateposts.

---

## 3. Factions of the marsh (Pip 2)

### 3.1 Marsh folk of Wickwater (`marsh_folk_of_monarchs_wallow`): frogs, toads, squirrels, fairies, herons, kingfishers, newts, otters, moths
- **Signal colour:** festival vermilion `#D9412B` with gold `#E0A93B`.
- **Material:** lacquered timber, paper, cloth, clay tile.
- **Mark:** the beat dots (one big, three small) inside a lantern-pod outline.
- **Silhouette:** soft, rounded, slightly hunched (tiptoeing is a habit). Clothes are short jackets and wraps, never long robes (robes are for faiths).
- **Costume bits:** a festival sash in vermilion and gold; frogs wear small round hats with a turned-up brim; squirrels wear neckerchiefs; fairies wear nothing but a leaf-cap.
- **Body marks:** frogs paint a single gold dot on the forehead on festival day; squirrels tie a ribbon round the tail; fairies glow (that is the mark).
- **Banners:** long narrow vertical cloth strips hung from poles, vermilion with the beat-dot mark in gold, bottom edge cut in a wave.
- **Ornaments in homes:** a small brass bell on a string under the eaves that rings when the snore changes key; a lantern pod by the door.
- **Prompt words:** "vermilion and gold festival sash, small round brimmed hat, paper lantern pods, long narrow vertical cloth banner with a wave-cut hem".

### 3.2 The Reformed Church of the Damp (`reformed_church_of_the_damp`)
- **Belief in one line:** damp is holy in moderation; wiping your feet is a sacrament.
- **Signal colour:** sea-glass teal `#5FA8A0`.
- **Material:** soaked felt and wool, glazed clay, polished river stone.
- **Mark:** a filled footprint over a single water line (a foot that has wiped, standing in a little damp).
- **Silhouette:** tidy, upright, robes that end exactly at the ankle (never trailing in the wet), a short shoulder cape.
- **Costume bits:** a damp shawl in teal (Fennel Thrupp), a folded felt mat carried over one arm like a vestment, a small ceramic dropper flask on a cord (to anoint the floor).
- **Body marks:** the soles of the feet dyed teal; the devout keep one damp patch of fur behind the ear.
- **Banners:** square teal cloth with the mark, hung from a crossbar, always slightly damp so the colour runs a little at the bottom edge.
- **House and shrine dressing:** the holiest thing is a **wiping mat**: woven reed mats kept soaking in a shallow stone tray at every door (Deaconess Mopp keeps the village's). Shrines are small niches with a candle stub and a glazed teal water dish. Doorposts carry the Clause Two wording on a teal board.
- **Saint Ondril the Overflowing** (`saint_ondril_the_overflowing`), their favourite (unratified) saint: shown as a little round figure carrying a gutter like a shepherd's crook, water spilling over its lip; shrine at the Dry Tower. His icon is a gutter spout with three drops.
- **Prompt words:** "woven reed doormat soaking in a shallow stone tray, sea-glass teal cloth, glazed teal water dish, candle stub in a stone niche, footprint mark over a wavy line".

### 3.3 The Unwrung (`the_unwrung`), the unreformed Church of the Damp
- **Belief in one line:** never wipe; a bath is half-hearted; wiping is the original sin.
- **Signal colour:** pond-weed olive `#6E7A3A`, with mud brown.
- **Material:** sodden sacking, rain barrels, raw clay, river weed.
- **Mark:** a footprint dripping (three drops below it). Their banners show the mark the wrong way up on purpose (a footprint walking *out of* the water).
- **Silhouette:** droopy and heavy; everything they wear hangs low and drags (the opposite of the Reformed robes).
- **Costume bits:** a hooded cloak of wet sacking, a ring of pondweed worn as a stole, a wooden ladle (for re-wetting the self).
- **Body marks:** none, and proud of it: they let algae grow where it likes. A green-tinged back is a sign of seniority.
- **House and shrine dressing:** a **rain barrel pulpit** (Brother Mulch lives and preaches from one); downpipes deliberately cut short to splash the step; no doormat, ever, and a bare patch of floor where one ought to be.
- **Ornaments:** a towel nailed to a board and left to rot as a warning (the Single Towel, `the_schism_of_the_single_towel`).
- **Prompt words:** "a wooden rain barrel brimming with water, a hooded cloak of wet sacking, a stole of pond weed, a wooden ladle, a short cut-off downpipe".

### 3.4 The Frogmatists (`the_frogmatists`)
- **Belief in one line:** the Drowned Emperor was a frog, so every frog is minor royalty.
- **Signal colour:** royal lily-pad green `#4E9A4A` with gilt edging.
- **Material:** lily pads (fresh or lacquered), gilt paint, velvet that has been rained on.
- **Mark:** a crown made of three lily-pad points over the bubble rings.
- **Silhouette:** puffed chests, high collars, tiny crowns perched on top of a frog's head (always too small).
- **Costume bits:** lily-pad ruffs and capes; paper crowns for children, tin crowns for adults, a real gilt crown for the very grand (the Dowager Plimsoll Greeb, Her Moistness Bulratha).
- **Body marks:** a gold line painted along the frog's lip ("the royal smile").
- **Banners:** swallow-tailed pennants, green with gilt crown, hung from every post the family owns.
- **House dressing:** lily-pad thrones (a dried, lacquered lily pad on a short carved stand, Bulratha's parlour); framed portraits of ancestor frogs, each seated on a lily pad mid-way through eating a fly (copying the one imperial portrait, `the_drowned_emperor`); ribbons on garden gates.
- **Prompt words:** "a small gilt crown, a ruff made of lily pads, a lacquered lily-pad throne on a carved stand, swallow-tailed green pennant with a gold crown".

### 3.5 The Court of Bubble-Readers (`court_of_bubble_readers`), mostly in Tidesend
- **Belief in one line:** they read the Emperor's bubbles, and later the mud's, and are never wrong.
- **Signal colour:** deep pond blue `#2F5D7C`.
- **Material:** robes kept permanently damp, glass, pewter.
- **Mark:** the bubble rings (three nested circles rising) inside an eye shape.
- **Silhouette:** tall and narrow, a high cylindrical hat with a glass bead on top (the "bubble"), long sleeves that dip in water as they walk.
- **Costume bits:** a reading bowl (a shallow pewter dish carried in both hands), a hand lens on a chain, damp robes in pond blue with a darker wet hem. Young members (Bellweather Ploop) carry a teacup instead.
- **Body marks:** concentric rings painted round one eye.
- **Ornaments and dressing:** the tide-time board on the ladder post (`the_tide_bell`: "TIDE TIMES: NOBODY KNOWS", text in-engine); a reading bench where three walkways meet; glass floats strung like prayer beads.
- **Prompt words:** "a tall cylindrical hat topped with a clear glass bead, a shallow pewter reading bowl, a hand lens on a chain, deep blue damp robes with a darker wet hem, strings of glass fishing floats".

### 3.6 The Keepers of the Sluice (`keepers_of_the_sluice`): beavers of Tidesend
- **Signal colour:** brass yellow `#C79A2E` with tar black.
- **Material:** iron-banded oak, brass, tarred rope (Brass root: they are the marsh's engineers).
- **Mark:** a sluice wheel (a spoked wheel with a bar through it) over a water line with a gap in it (the gate).
- **Silhouette:** broad and square, leather aprons, heavy boots.
- **Costume bits:** the Keeper's key on a chain of office (big, iron, wards shaped like a wave); a waterproof ledger (the Sluice Log) tucked in the apron; a brass gauge-stick.
- **Body marks:** a notch cut in the tail for each generation of Keepers in the family (an honour, not a wound).
- **Dressing:** winch houses with tide gauges painted on the side; the Keeper's Oath on a board over the main wheel (text in-engine).
- **Prompt words:** "a big iron sluice key with wave-shaped wards on a brass chain, a thick waterproof leather ledger, a spoked iron sluice wheel, a brass tide gauge, tarred rope".

### 3.7 The stilt folk (`stilt_folk`): frogs, toads, voles, beavers and otters of Tidesend
- **Signal colour:** faded turquoise `#3FA7A3` (shutters) with coral `#E27D60`.
- **Material:** weathered plank, tar, rope, cork, tin.
- **Mark:** the double ladder.
- **Silhouette:** lean and leggy; waders, rolled trousers, everything strapped down for wind.
- **Costume bits:** cork-float necklaces, rope belts, wide flat straw hats against the heat.
- **Body marks:** a family's stilt-carving pattern repeated as a band of dots round the wrist or ankle.
- **Banners:** none of their own; they fly washing. On Raising Day (`stilt_raising`) each stilt gets a coral ribbon.
- **Prompt words:** "carved wooden stilts with bands of family carvings, cork float necklace, wide flat straw hat, rope belt, coral ribbon tied round a post".

### 3.8 The house of Croaksworth and the house of Spawnbury (Tidesend's feuding frog cousins, both Frogmatists)
Both use the Frogmatist mark, and each has added something the other calls an insult.
- **Archduke Croaksworth (beached side):** gilt and mustard `#D4A72C`; mark = Frogmatist crown with a **single tall reed** behind it (precedence: "first up the reed"). Gilt paint on crooked planks, formal pier gardens in tubs because the mud is dry.
- **Grand Duchess Spawnbury (flooded side):** pastel rose `#E8A6B4` with lace white; mark = Frogmatist crown with **a ring of spawn** (dots) round it (precedence: "most heirs"). Lace curtains, bunting in rose and white, a grand barge stranded on the sand.
- Rule: neither side's colours ever appear on the other bank, except as graffiti.

### 3.9 The garden folk (`garden_folk`): rabbits, voles, hedgehogs, moles, beetles, snails of Tendwell
- **Signal colour:** show-rosette red `#C8323C` and first-prize blue `#2E5FA8`, on cream.
- **Material:** wicker, white-painted iron, canvas, clay pots, twine.
- **Mark:** the two-tailed rosette.
- **Silhouette:** neat, aproned, sleeves rolled; the show officials in waistcoats and armbands.
- **Costume bits:** gardening aprons with many pockets; straw boaters with a ribbon (a boater already exists: `assets/creatures/props/boater_hat.glb`); entrants wear a numbered card on a string.
- **Body marks:** none; a garden folk's pride is the rosette pinned on, not anything on the body.
- **Banners:** red-and-cream striped show marquees, bunting in rosette colours.
- **Show officials** (`the_garden_show`): Judge Fitchwell carries a thousand-page rulebook on a strap and a magnifying glass; Steward Larkspur carries a clipboard of categories and a basket of rosettes. The "Participant" rosette (Pip's) is beige.
- **Prompt words:** "a red two-tailed show rosette, a striped red and cream show marquee, a wicker trug, white-painted iron, clay pots stacked in towers".

### 3.10 The festival committee of Wickwater (three squirrels: Nutley, Pellicott, Twitch)
A sub-faction of the marsh folk with its own regalia, because the Committee Hall district is built round it.
- **Signal colour:** each officer has one, and every committee object comes in a set of three: chair = acorn brown `#8A5A2B`, treasurer = gold, secretary = ink blue `#28406B`.
- **Mark:** three acorns in a row (one tipped over: "the compromise nobody wanted").
- **Costume bits:** chains of office made of acorn cups (one exists: `acorn_chain.glb`), armbands, a gavel (chair), a cash tin and a key (treasurer), a quill and a box of minutes (secretary).
- **Dressing:** everything in threes: three chairs, three stamps, three inkpots, three ribbons on every notice. Straight rows of lanterns (the only straight rows in town).
- **Prompt words:** "a set of three rubber stamps on a stand, three tall high-backed chairs, a chain of office made of acorn cups, a squirrel-sized gavel, a tin cash box".

### 3.11 The Lamplighters' Rota (fairies; `lamplighters_rota`, `lantern_pods`)
- **Signal colour:** their own pale gold glow `#F4D98A`; their things are reed-green and white.
- **Material:** reed, seed pods, spider silk, dew.
- **Mark:** a lantern pod with a single dot inside (a fairy on duty).
- **Silhouette:** tiny (Mistle is the size of one of Pip's ears), damp crumpled wings, a leaf cap.
- **Costume bits:** a rota badge (a tiny painted seed); a filling-stick for lantern pods.
- **Dressing:** the fairy reed wall (a wall of reed bundles full of nooks, the oldest at the top: Old Glimmerwick); duty hooks along boardwalks where a fairy hangs.
- **Prompt words:** "dried teardrop seed-pod lanterns, a wall of tied reed bundles full of tiny round nooks, a tiny leaf cap".

### 3.12 The village band and the Bandstand Courtesies (`bandstand_courtesies`)
- **Signal colour:** lacquer black with vermilion.
- **Mark:** a rest symbol shape (a little hooked zig-zag, the "don't play over him" sign), invented, not a real musical glyph.
- **Costume bits:** soft felt slippers (for quiet), padded drumsticks, mutes on every horn.
- **Dressing:** the courtesies board inside the bandstand roof (three lines, text in-engine); instruments wrapped in cloth; reed-tea urn backstage.
- **Prompt words:** "padded drumsticks wrapped in cloth, a brass horn with a felt mute, soft felt slippers, a black and vermilion lacquered music stand".

### 3.13 Murk forces (`murk_forces`), the stilt-lickers (`stilt_lickers`) and swirl-eyed creatures
- **Signal colour:** murk purple `#6B3FA0` to swirl lilac `#B48ED8`; black-purple at the core.
- **Material:** none they make; they are spilt murk shaped by the general's magic.
- **Mark:** the swirl (a spiral in the eye). Anything hypnotised gets it in both eyes.
- **Silhouette:** drips, hooks, too-long limbs, hollow faces, no clean edges. Baddies must look properly menacing, Korean-horror menacing (`docs/planning.md`, "Creature mood").
- **What they leave behind:** purple-black muck in sluice gates (`the_stuck_tide`), thin purple smoke threads from cracks (the Boiler Room), lights hanging upside down or sitting on the ground (`lamplighters_rota`), gnawed stilts.
- **Prompt words:** "dripping purple-black muck, a thin curl of purple smoke, gaunt, hollow dark eyes, a glowing lilac swirl in the eyes".

### 3.14 The Bog Organ (`the_bog_organ_whose_snoring_is_the_music`)
Not a faction, but every Wickwater ornament points at it.
- **Look:** huge, moss-backed, all reeds and hollow bones (Flesh root), a row of tall organ pipes rising from its back, lying in shallow water. Models exist (`assets/creatures/bog_organ_asleep`, `bog_organ_swirl`).
- **Echoes in the town:** organ-pipe finials on roofs, bone-white reed bundles, the beat dots, guardians with hands over their ears.

---

## 4. Faiths and orders of the wider lands (series)

### 4.1 The Kilnfolk (`the_kilnfolk`), faithful of Clay
- **Signal colour:** kiln terracotta `#B5562F` with soot black.
- **Material:** unglazed fired clay only. They refuse brass.
- **Mark:** a thumbprint whorl (`the_thumbprint`): which thumb is the argument; they draw it symmetrical to avoid the question.
- **Silhouette:** squat, round, pot-shaped; clothes the colour of clay, often with handprints pressed into them.
- **Costume bits:** a clay bead rosary with a thumbprint on each bead; aprons stiff with dried slip.
- **Body marks:** a clay thumbprint pressed on the forehead each morning and allowed to dry and flake off.
- **House dressing:** buildings that look thrown on a wheel: round, ridged, smoke-blackened at the top; kilns as shrines.
- **Prompt words:** "unglazed terracotta, thumbprint whorls pressed into clay, round wheel-thrown shapes, soot-blackened rims".

### 4.2 The Marrow (`the_marrow`), faithful of Flesh
- **Signal colour:** bone ivory `#E9DFC7` with faded rose `#C98C8C`.
- **Material:** bone, horn, soft leather, wool, all undyed. Nothing that clanks.
- **Mark:** an arch of three ribs.
- **Silhouette:** hushed, hunched, padded; felt boots, wrapped heads (so as not to wake the Flesh).
- **Costume bits:** felt over-shoes, a finger to the lips is their greeting; bone-bead necklaces that are knotted so they can't click.
- **Body marks:** a faint rose line down the spine.
- **House dressing:** villages inside giant ribs (`the_spine_of_the_world`): homes slung between ribs on leather straps; the sea-tooth lighthouse.
- **Prompt words:** "giant ivory ribs arching overhead, felt and undyed wool, bone beads knotted on a cord, a lighthouse made from a huge tooth".

### 4.3 The Brass Faithful (`the_brass_faithful`) and the Order of the Spool (`the_order_of_the_spool`)
- **Signal colour:** brass `#C79A2E` and verdigris `#4F9C8A`. The Order adds thread red `#A8322D` (string).
- **Material:** brass, oil, string, clock parts.
- **Mark:** Brass Faithful = a cog with an empty centre; Order of the Spool = the spool spiral with a winding key through it.
- **Silhouette:** upright, tool belts over vestments, sleeves rolled to the elbow (part clergy, part maintenance crew).
- **Costume bits:** oil cans worn like censers; skeins of string over the shoulder; brass-rimmed goggles; the Order's winders carry long cranks.
- **Body marks:** oil stains worn with pride; the Order winds a red thread round the left wrist, one turn a year.
- **Dressing:** prayer is maintenance, so shrines are machines: a brass housing with a crank, a ticking box, a sign "BY ORDER OF THE KING" (text in-engine).
- **Artifacts** (findables, `winding_key`, `moth_scale`, `spool_shard`, `mothrag_coin`): huge rusted winding key; a dinner-plate moth scale with gears showing through; a curved slab of cobbled street with a house number; coins each with a different face.
- **Prompt words:** "polished brass and verdigris, oil can, skein of red string, a huge rusted winding key, gears showing through a cracked cover".

### 4.4 The Most Damp Convocation (`the_most_damp_convocation`), the marsh pantheon
- **Look of the gods in art:** always drawn sitting round a table, in committee, half underwater; never one god alone except Ondril (unratified). Icons are carved in soft green soapstone, worn smooth by damp hands.
- **The Old Wellfellow** (`the_old_wellfellow`): never shown, only implied. Every well has a small iron grille and a coin slot; coins collect at the bottom. His sign is a closed hand.
- **Prompt words:** "soft green soapstone icon worn smooth, a stone well with a little iron grille and a coin slot".

### 4.5 The Drowned Emperor and the Imperial remnants (`the_drowned_emperor`)
- **Signal colour:** deep imperial green-black `#1F3B2E` with tarnished gold.
- **Mark:** the bubble rings rising from a crown.
- **Regalia (findable or museum props):** the only imperial portrait (a frog on a lily pad mid-way through eating a fly, in a heavy gilt frame gone green with damp); the Imperial Pond's railings; sealed bubble-glass decrees (glass globes with a scroll inside).
- **Prompt words:** "a heavy gilt frame tarnished green with damp, a clear glass globe with a rolled scroll sealed inside".

### 4.6 The Sovereign House of Fennimore-Slough (`house_of_fennimore_slough`) and the Heron Kings (`the_heron_kings`)
The lore flags these as near-duplicates. Visual proposal that keeps both: **Fennimore-Slough are the toads and frogs who stand in a puddle; the Heron Kings are the herons who stand on one leg.** Different body, same idea.
- **Fennimore-Slough:** mire-brown and royal crimson `#8E2A35`; mark = a single foot in a puddle (a circle with a footprint inside); regalia = the sacred puddle's stone rim, a crown with a drip-shaped jewel, wading boots worn as ceremonial dress.
- **Heron Kings:** slate grey and pale gold; mark = one heron leg, the other tucked (a vertical line with a small hook); regalia = the Vigil Throne (a stone stand in a shallow pool with a single foot-rest), ankle rings, a crown shaped like a heron's crest.
- Surveyor-Sergeant Plumb (a heron) stands on both legs and wears the Straight Line mark, not the Heron King one.

### 4.7 The cartographers: the Worshipful Company of the Straight Line and the Brotherhood of the True Shape
- **Straight Line** (`worshipful_company_of_the_straight_line`): signal colour survey white with ink black and a red rule line; mark = a ruled line through a circle; kit = measuring rods with notched ends, chains, brass protractors, sharp hats with flat brims, coats with many straight pockets. Their marker posts are square, notched, carved with the mark.
- **True Shape** (`brotherhood_of_the_true_shape`): signal colour ink wash blue-grey and watercolour wash; mark = the nervous squiggle; kit = easels, sketchbooks, smudged charcoal, floppy hats, scarves. Their maps exaggerate whatever frightened them; their signposts point roughly.
- **The Omitted** (`the_omission`): a blank white flag on a pole (proudly). Nothing else on it, ever.

### 4.8 Other peoples (`other_peoples`): dwarves, giants and giant squirrels
Only the names exist. Proposal: dwarves are Clay folk (squat, terracotta and soot, Kilnfolk-friendly); giants are Brass-age remnants (rust and verdigris, slow); giant squirrels look like ordinary squirrels and wear the same neckerchiefs, just bigger, and object to the word "giant".

---

## 5. Pip 1 places and factions (shipped, for flashbacks and consistency)

### 5.1 Gloomcap Hollow, the Mouldworks and the shrooms (`gloomcap_hollow`, `the_mouldworks`, `the_shrooms`)
- **Now:** grey-brown gloom, purple murk, iron and rust, quota boards (text in-engine), no colour but the murk.
- **Before the rot (flashbacks and the rebuilt ice-cream works):** candy-coloured: strawberry pink, mint, vanilla cream, glowing mushroom caps; the **Lantern Lollies** brand (`lantern_lollies`): a lolly with a glowing cap-shaped top.
- **The shrooms:** caps in drab green, purple, pink with purple spots (the foreman), brown and scarred (the general); rusty armour, clubs, clipboards. No faction mark: they stamp a plain bar (a quota tally) on everything they own. Villains, so menacing.
- **The five friends:** each carries one of the gate's catches as their emblem: chain (Badger), plate (Snail), lamp (Firefly, amber), rope (Owl), lever (Old Mole).

### 5.2 Dartwold, Kensal Falls, Sturrymead and Chevenholt (`dartwold`, `kensal_falls`, `sturrymead`, `chevenholt`)
- **Dartwold:** soft green moor, ponies, bogs, hand-painted wooden signs (text in-engine), the Bards' Clearing. Ornament: carved wooden posts, no paint.
- **Kensal Falls:** pines, boulders, snow near the top, snowmen.
- **Sturrymead:** a nice place for a sit-down: low cottages, benches everywhere, geese. Ornament: a goose on every weather vane.

---

## 6. Places of the wider world (series; for later games, set up now)

| Place | Root | Look in one line | Palette | Signature props |
|---|---|---|---|---|
| **Gallowmount** (`gallowmount`) | Brass | a city in the skull of a buried brass giant: streets through the eye sockets, cathedral in the brain-case, bells in the ears | brass, verdigris, soot, candle gold | ear-bells, brass mining carts, a church-tower finger in a field |
| **The Spool** (`the_spool`) | Brass + Flesh | a colossal half-unwound spool-city, streets wound in layers, a moth asleep in the core | thread red, brass, dusty cream | cobbled street ribbons, winding cranks, "layer" plaques ("Inner Wind") |
| **The Spine of the World** (`the_spine_of_the_world`) | Flesh | a mountain range that is a backbone; villages in a ribcage; a tooth lighthouse | ivory, rose, moss | rib-slung homes, felt everything |
| **The Thumbprint** (`the_thumbprint`) | Clay | a valley pressed with whorls, fields ploughed along the lines, a warm volcano-kiln | terracotta, ochre, kiln black | whorl-furrowed fields, round kiln shrines |
| **The Omission** (`the_omission`) | none | a smug province that is on no map | blank white flags, unpainted everything | surveyors' tents on its border |
| **Old Glumbury** (seat of `house_of_fennimore_slough`) | Clay + Flesh | a sunken royal town of puddles, the sacred puddle at its heart | mire brown, crimson | the puddle's stone rim, wading boots on hooks |

---

## 7. Drift between regions (why finished assets carry a region)

Small history details drift: the same faction looks a little different in each region, the way a church looks different in two countries. So:
- **What stays the same everywhere:** the mark, the signal colour, the silhouette rule.
- **What follows the region:** materials, roof and wall colours, and the local twist on the costume.
- **Every finished asset is linked to one region** (its file path and id start with the region; `wickwater-props.md` sets the scheme). A Reformed Church wiping-mat tray made for Wickwater is glazed jade clay with a vermilion frame; the Tidesend one is a tarred plank tray with cork trim; the Tendwell one is a terracotta trough with a boot-scraper. Same faction, same mark, three assets.
- If a region's version is reused elsewhere, that is a deliberate pick, recorded where it is placed, not a default.

| Faction | Wickwater | Tidesend | Tendwell |
|---|---|---|---|
| Reformed Church | jade-glazed mat tray, red-lacquer niche | tarred plank tray, cork trim | terracotta trough, boot-scraper |
| Unwrung | rain barrel under a jade eave | a leaking rowboat used as a pulpit | an overflowing water butt by the compost |
| Frogmatists | lily-pad throne, gilt and vermilion | gilt on crooked planks (Croaksworth), lace (Spawnbury) | rare: one frog family, very proud |
| Festival committee / officials | three squirrels, acorn regalia | Court of Bubble-Readers instead | Garden Show judge and steward |
| Lanterns | paper pods | jars | glass cloches with candles |

---

## 8. Open questions for the user
1. **Three roots of ornament:** happy for every ornament in the lands to trace back to Clay, Flesh or Brass (section 1.1)?
2. **Fennimore-Slough and the Heron Kings:** keep both, split as toads-in-a-puddle and herons-on-one-leg (section 4.6), or merge?
3. **Murk purple is reserved for the murk** (and the shrooms): no friendly faction uses purple anywhere. Yes?
4. **Wickwater's stone guardians** (round frogs with eyes shut and hands over their ears, "don't wake him"): right for the town's mascot ornament?
5. **Body marks instead of tattoos** (painted dots, dyed soles, tail notches, wrist bands): the right level, or more striking?
