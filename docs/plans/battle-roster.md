# The battle roster: foes, farts, Firefly's moves and the numbers behind them

Foe roster thread of 2026-12-17 (THE-150), a proposal for the user to correct. On paper only: no game code. Nothing here is decided until it has a line in `docs/DECISIONS.md`. It fills in sections 3, 4 and 8 of `docs/plans/battle-design.md` and answers to the battle core's data format (`docs/recipes/battle-data.md`, THE-148). Names of farts, moves and new foes are placeholders: the user names them in the Story Room (return file below).

## What's in the PR
All under `data/battle/`, in the shape the battle core reads (one JSON file per foe and per group, `farts.json`, `firefly_moves.json`, `items.json`) plus files the core doesn't read yet:

| File | What it is |
|---|---|
| `scaling.json` | Every constant of the scaling formula, in one place: the level curve, EXP, speed, difficulty, par anchors, targets. **Change numbers here.** |
| `archetypes.json` | Each foe as a type: look, moves with relative numbers (health in Pip-turns, damage in "normal hits"), drops, and its roster facts (weak to, teaches, art, open questions). |
| `encounters.json` | Every fight as authored: which archetypes, where (the game sidecars' scenes), at which story waypoint, optional or not. |
| `foes/*_p<par>.json`, `groups/*.json`, `zones.json`, `par.json` | **Generated** from the three above by `tools/battle_roster_build.py`: each foe at the par level of the fight it's in, the groups, the overworld zones, the par table. Don't hand-edit; the build's `--check` fails on drift. The battle lab's five hand-made foes (no `_p`) are untouched. |
| `farts.json`, `firefly_moves.json`, `items.json` | The battle core's files, extended (`items.json` is generated from `scaling.json`): three new farts, two new Firefly moves, the treat list (`items.json`, generated); each with `learned` and an `unlock` block (region, story flag, how). Effects the code doesn't know yet play as the nearest known one and say what they want in `new_effect` and `wants`. |
| `limit.json`, `set_pieces.json` | Pip's Limit levels and the four set pieces' special rules. Not loaded yet. |
| `tools/battle_scale.py`, `battle_roster_build.py`, `battle_sim.py` | The formula, the generator and checker, and the simulator. |
| `docs/story/returns/…-battle-roster.json` | Story Room return: working names for the user to keep or rename, notes on the Clog, general and fungus, four open questions. |

Run `python3 tools/battle_roster_build.py` after any change to the three source files, then `python3 tools/battle_sim.py`.

## How the numbers work (section 8's proposal, built)
- **Par level.** The level a player who only follows the story has on arriving at each waypoint, found by playing the story path (every non-optional tail and set piece, villagers freed) through the EXP curve until it settles. Par: marsh 1, wickwater tail 3, wickwater horde 4, tidesend tail 8, tidesend clog 8, tendwell glass 11, tendwell wilt 11, tendwell fungus 12, lowmere general 14. The general lands on 14, as the plan says; the story path ends at level 15 of a cap of 30.
- **One formula.** A foe's health is the party's damage in one of Pip's turns at the par level, times the foe's "turns to kill" (`hp_k`). Its hits are Pip's health at par divided by 7, times its `dmg_k` and each move's k. Its speed rises 2 percent a level above 3. EXP is its `hp_k` times a per-turn amount that grows 6 percent a par level. `tools/battle_scale.py` is all of it; the core ports `foe_stats` and `exp_for` so the difficulty setting can apply at fight time.
- **Targets.** Normal fights end in 2 to 3 of Pip's turns (the generated groups total 2.0 to 3.2) and Pip survives about 7 normal hits. A set piece runs 20 to 33 Pip-turns, which is 3 to 5 minutes at about 9 seconds a turn including the fart show and the tap. The simulator checks both.
- **Level bonus.** A level adds a 6 percent damage bonus to Pip's and Firefly's damage and healing, as well as health and FP. **This differs from the plan's "a level adds health and FP, nothing else"**: without it foe health can't grow with par, so fights would stay the length of a blobling's all game. `dmg_per_level_pct` in `scaling.json` is the knob; 0 shows the flat alternative.
- **Grinding (the user's pick).** Normal foes never scale up. From 12 levels above their par they flee and the fight ends at once (EXP at the floor, no drops). Bosses and set pieces are built at par plus half the gap between Pip's level and their par, so overlevelling makes them easier but not trivial. EXP fades 4 percent a level above a foe's par and never below 5 percent.
- **Difficulty.** Story: foes 0.7 health and 0.6 damage. Normal: 1 and 1. Hard: 1.15 and 1.1. Applied on top of the par stats at fight time.
- **Two things that are guesses:** the party's damage per turn (30 at level 1 with Firefly, 23 alone) and the seconds a turn really takes. Both are in `scaling.json`; the lab should measure them.

## Foes
Stats are at the par level of the first fight listed; health is tier-neutral (set pieces are scaled by their group). Art: only the murk blob, stilt-licker, wraith, brute, frog, wraith choir, the Clog and the general have models; everything else borrows one (see "Art needed").

| Foe (archetype id) | Kind | Where | Par range | Health at par | Speed (s) | Weak to | Resists | Moves (damage at its first par) | EXP | Teaches |
|---|---|---|---|---|---|---|---|---|---|---|
| Murk blobling (`murk_blob_small`) | murk | marsh, wickwater (horde), tidesend, overworld A and B | 1 to 14 | 15 to 34 | 3.33 | fresh, light | – | Nibble 4-6, Splash 3-4 | 11 to 20 | Groups: Glow hits all of them at once, which is what Firefly is for. |
| Murk blob (`murk_blob`) | murk | marsh, wickwater, tidesend, overworld A and B, lowmere | 1 to 14 | 37 to 85 | 4.78 | fresh, light | – | Sludge slam 8-10, Murk spit 5-6, Swell, Murk burst 19-25 | 28 to 50 | Toot hurts murk. Squeaker pops a swell before it bursts. |
| Drooping shroom (`drooping_shroom`) | shroom | wickwater, overworld B | 3 to 10 | 32 to 44 | 5.0 | stink | – | Droop slump 10-13, Spore sniffle (sleepy), Sulk | 19 to 26 | Shrooms can't abide a bad smell: Stink cloud does most of the work (canon, 'the fart'). |
| Hypnotised frog (`hypno_frog`) | villager (freed) | marsh, wickwater (horde), tidesend, overworld | 1 to 13 | 37 to 83 | 3.43 | – | – | Tongue whip 6-8, Dazed flop 9-11, Blank stare | 31 to 53 | Villagers are freed, not beaten: any fart may snap them out, Stink cloud always does, Flash too. |
| Stilt-licker (`stilt_licker`) | murk | tidesend, overworld A | 8 | 31 | 2.07 | physical | – | Nibble 8-10, Long lick 5-6, Sucker hop 13-17 | 18 | Guard the FP: Long lick takes it. Kill them first. |
| Murk wraith (`murk_wraith`) | murk | wickwater (horde), tidesend, overworld, lowmere | 6 to 14 | 62 to 85 | 3.76 | light, fresh | sleep | Wisp lash 11-14, Lantern lullaby (sleepy), Swirl stare (hypno) | 36 to 50 | Sleepy and swirled: Flash wakes Pip, Bubble guff keeps the spells off. |
| Murk brute (`murk_brute`) | murk | overworld B, tendwell (lair), overworld C, lowmere | 10 to 14 | 111 to 128 | 5.33 | stink | – | Rock fist 24-31, Boat bash 38-49, Bog belch 8-10 | 65 to 75 | Slow and huge: Snoozer and Bubble guff pay off. |
| Spore puff (`spore_puff`) | fungus | tendwell, overworld B | 11 to 13 | 19 to 21 | 3.02 | light, wash | – | Puff 5-6, Drift bump 9-11 | 11 to 12 | Sleepy again: Bubble guff, and keep the dust off. |
| Fungus thing (`fungus_thing`) | fungus | tendwell, overworld B | 11 | 84 | 4.54 | light | stink, sleep | Mycelium lash 21-27, Creeping rot 13-17, Regrow | 49 | Light is the weapon: Glow hurts it twice as much, and a dim Firefly lets it regrow. Feed her. |
| Overgrown vine (`overgrown_vine_thing`) | plant | tendwell | 11 | 77 | 4.37 | physical, stink | sleep | Lash 15-20, Tangle 7-9, Choke 10-13 | 45 | Pip's farts help things grow, so this one eats Toots and heals. Bonk it, or Stink it (prune and rot, growth in reverse). |
| Hypnotised mole (`hypno_mole`) | villager (freed) | tendwell, overworld B and C | 11 to 13 | 77 to 83 | 3.19 | – | – | Dig-in 19-25, Dirt flick 9-12, Blank stare | 49 to 53 | The same freeing rules as the frog. |
| Reed brute (`reed_brute`) | murk | overworld C, lowmere | 14 to 16 | 128 to 137 | 4.52 | sound | – | Reed slam 33-43, Reed whip 23-30, Marsh grip 13-17 | 75 to 80 | Reeds are instruments: the rhythm fart rings it like a bell and does extra. |
| Murk wraith choir (`murk_wraith_choir`) | murk | overworld C, lowmere | 13 to 16 | 124 to 137 | 3.52 | light, sound | – | Chorus 17-22, Hymn of sleep (sleepy), Swirl chant (hypno), Rising note 31-41 | 72 to 80 | Break the song: Flash for the dazzle, the rhythm fart for the damage, Bubble guff for the spells. |
| Wickwater wisp (`villager_wisp_wickwater`) | wisp (freed) | lowmere | 14 | 85 | 3.74 | light, fresh | – | Sorrowful drift (FP), Swirl tug 8-10, Wail 11-14 | 50 | Light lets go: Glow and Flash free it; Pip never hurts it. |
| Tidesend wisp (`villager_wisp_tidesend`) | wisp (freed) | lowmere | 14 | 85 | 3.74 | light, fresh | – | Sorrowful drift (FP), Swirl tug 8-10, Wail 11-14 | 50 | Light lets go: Glow and Flash free it; Pip never hurts it. |
| Tendwell wisp (`villager_wisp_tendwell`) | wisp (freed) | lowmere | 14 | 85 | 3.74 | light, fresh | – | Sorrowful drift (FP), Swirl tug 8-10, Wail 11-14 | 50 | Light lets go: Glow and Flash free it; Pip never hurts it. |

Set pieces (health scales with par, damage and moves are in `archetypes.json`): **the Clog** (tides), **the fungus** (growth and light), **the general** in three phases. Their rules are in `data/battle/set_pieces.json`; the loader plays them as plain fights until the core adds the rules.

## Fights by region
Scenes are the game sidecars' (`tools/map_board/specs/game`), so the fights sit where the board says. Region fights keep their painted backdrops (the sidecars' `battle_*` ids are in `backdrop_painted`; the code's `backdrop` is the area folder). Tails end in the sidecars' quest item; set pieces can't be run from.

**Marsh**

| Group (id) | Foes | Scenes | Kind | Par | EXP | Notes |
|---|---|---|---|---|---|---|
| `marsh_blob` | Murk blob | no scene yet | tutorial, proposed | 1 | 28 | |
| `marsh_blobling_pair` | Murk blobling + Murk blobling + Murk blobling | no scene yet | tutorial, proposed | 1 | 33 | |
| `marsh_frog_drummer` | Hypnotised frog | no scene yet | tutorial, proposed | 1 | 46 | |

**Wickwater**

| Group (id) | Foes | Scenes | Kind | Par | EXP | Notes |
|---|---|---|---|---|---|---|
| `wickwater_steam_a1` | Murk blob | Steam Baths:a1 | monster_tail | 3 | 31 | |
| `wickwater_steam_a2` | Drooping shroom + Murk blobling | Steam Baths:a2 | monster_tail | 3 | 32 | |
| `wickwater_steam_a3` | Drooping shroom + Murk blobling + Murk blobling | Steam Baths:a3 | monster_tail | 3 | 45 | Ends the tail with `boiler_valve`. Sets `boiler_cleared`. |
| `wickwater_horde_w1` | Murk blobling + Murk blobling + Murk blobling | Organ Courtyard:c | set_piece, no Run | 4 | 99 | Health x2.5. |
| `wickwater_horde_w2` | Hypnotised frog + Murk blob + Murk blobling | Organ Courtyard:c | set_piece, no Run | 4 | 252 | Health x2.5. |
| `wickwater_horde_w3` | Murk wraith + Murk blob + Murk blobling | Organ Courtyard:c | set_piece, no Run | 4 | 199 | Sets `wickwater_done`. Health x2.5. |

**Tidesend**

| Group (id) | Foes | Scenes | Kind | Par | EXP | Notes |
|---|---|---|---|---|---|---|
| `tidesend_quay_b1` | Thick stilt-licker + Thick stilt-licker + Thick stilt-licker | Bell Tower Quay:b1 | monster_tail | 8 | 54 | |
| `tidesend_quay_b2` | Thick stilt-licker + Thick stilt-licker + Thick murk blobling | Bell Tower Quay:b2 | monster_tail | 8 | 52 | Ends the tail with `bell_clapper_rope`. Sets `lickers_cleared`. |
| `tidesend_sunken_b1` | Thick murk blob + Thick murk blobling | Sunken Quarter:b1 | monster_tail, optional | 8 | 56 | |
| `tidesend_sunken_c1` | Thick murk blob + Thick stilt-licker | Sunken Quarter:c1 | monster_tail, optional | 8 | 58 | Ends the tail with `relic_vault_relics`. |
| `tidesend_clog` | The Clog | Sluice Works:d1 | set_piece, no Run | 8 | 465 | Sets `tidesend_done`. |

**Tendwell**

| Group (id) | Foes | Scenes | Kind | Par | EXP | Notes |
|---|---|---|---|---|---|---|
| `tendwell_glass_a1` | Gnarled overgrown vine | Glasshouse Row:a1 | monster_tail | 11 | 45 | |
| `tendwell_glass_a2` | Gnarled overgrown vine + Gnarled spore puff | Glasshouse Row:a2 | monster_tail | 11 | 56 | |
| `tendwell_glass_a3` | Gnarled overgrown vine + Gnarled spore puff + Gnarled spore puff | Glasshouse Row:a3 | monster_tail | 11 | 67 | Ends the tail with `lolly_cap`. |
| `tendwell_wilt_a1` | Gnarled fungus thing | The Wilt:a1 | monster_tail | 11 | 49 | |
| `tendwell_wilt_a2` | Gnarled fungus thing + Gnarled spore puff | The Wilt:a2 | monster_tail | 11 | 60 | |
| `tendwell_wilt_a3` | Gnarled fungus thing + Gnarled spore puff + Gnarled spore puff | The Wilt:a3 | monster_tail | 11 | 71 | Sets `wilt_path_cleared`. |
| `tendwell_fungus` | The fungus + Gnarled spore puff + Gnarled spore puff | The Wilt:a4 | set_piece, no Run | 12 | 589 | Sets `tendwell_done`. |

**Lowmere**

| Group (id) | Foes | Scenes | Kind | Par | EXP | Notes |
|---|---|---|---|---|---|---|
| `lowmere_general_p1` | The general (stage) + Ancient murk wraith | The Arena:c, The Arena:b1 | set_piece, no Run | 14 | 91 | Sets `phase1_done`. |
| `lowmere_general_p2` | The general (flooded basin) + Ancient murk blob | The Arena:c, The Arena:c1 | set_piece, no Run | 14 | 98 | Sets `phase2_done`. |
| `lowmere_general_p3` | The general (vines) + Ancient murk brute | The Arena:c, The Arena:d2 | set_piece, no Run | 14 | 130 | Sets `phase3_done`, `general_escaped`. |
| `lowmere_wisp_bayou` | Tidesend wisp | Smoke Basin:c1 | optional_wisp, optional, proposed | 14 | 75 | |
| `lowmere_wisp_frog` | Wickwater wisp | Smoke Basin:b1, Smoke Basin:b2 | optional_wisp, optional, proposed | 14 | 75 | |
| `lowmere_wisp_garden` | Tendwell wisp | Smoke Basin:c2 | optional_wisp, optional, proposed | 14 | 75 | |

Marsh fights are a proposal: the opening isn't on the board and the plan says Pip fights alone there. Wickwater has one tail (Steam Baths) and Tidesend two, one of them optional, so the story-only path through Wickwater has no spare fight; the user may want a second Wickwater tail.

### Overworld encounters by biome
Random, off the road only (THE-145, THE-151). The biome ids are proposed here for THE-145's zones to reuse; the par of a biome is the mean of its neighbouring waypoints'. Three optional lairs (`lair_a`, `lair_b`, `lair_c`, one per stretch) are for THE-147's side spots, two levels above their biome.
| Biome | Stretch | Par | Danger | Encounters (weight) |
|---|---|---|---|---|
| `wickwater_meadow` | around Wickwater | 3 | 1 | Blobling trio (4); Lone blob (3); Frog and two bloblings (2) |
| `reed_marsh` | A, early | 6 | 1 | Blob and blobling (3); Lone wraith (2); Swirled frog pair (2) |
| `tide_flats` | A, late | 8 | 2 | Licker trio (3); Blob and licker (3); Lone wraith (2) |
| `cypress_water` | around Tidesend | 8 | 2 | Blob and blobling (3); Wraith and licker (2); Swirled frog and two lickers (2) |
| `mud_grass` | B, early | 10 | 2 | Blob and blobling (3); Lone brute (2); Shroom and blobling (2) |
| `terraces` | B, late | 11 | 3 | Lone brute (3); Mole pair and puff (2); Wraith and blobling (2) |
| `hedgerow_orchard` | around Tendwell | 11 | 3 | Vine and puff (3); Fungus thing and puffs (3); Lone brute (2) |
| `swirl_meadow` | C, early | 13 | 3 | Swirled crowd (3); Choir (3); Wraith and blobling (2) |
| `dead_reed_slate` | C, late | 14 | 4 | Reed brute (3); Wraith and blobling (2); Lone brute (2); Choir (2) |

## Pip's farts, Firefly's moves, Limit levels
Plan section 3's table, with a story flag for each (an existing sidecar flag wherever one fits; one new flag, marked). Which scene teaches each is open.
| Move | Cost (FP) | Effect | Learned | Story flag | How (proposal) |
|---|---|---|---|---|---|
| Toot (`toot`) | 3 | A sharp little blast. Murk hates fresh air. | marsh | – | Known from the start: the fart is Pip's one trick (canon). |
| Stink cloud (`stink`) | 7 | Leaves it Stinky: it loses health as time passes. Strong enough to break a spell. | wickwater | `visitors_quest_given` (new) | Mistle sends Pip to wake the swirl-eyed visitors at the Steam Baths; a strong smell breaks a spell, so Stink cloud comes with the quest. Flag is a proposal. Built 2026-12-28: The Divide teaches it too (Tolliver's soup, flag `fart_stink`). |
| Squeaker (`squeak`) | 5 | A startling squeak. Knocks its time gauge back, and pops a swell. | marsh | `drummer_woken` | After the swirl-eyed frog drummer is woken, Pip's first good deed; the fairy's thanks. Which scene teaches it is open. |
| Bubble guff (`bubble`) | 6 | A bubble of gas around Pip. Halves the damage he takes for a while. | tidesend | `huts_saved` | The drowned huts (drain the water, wade in): a bubble of gas to keep the damp and the murk off him. |
| Snoozer (`snooze`) | 6 | A warm, drowsy waft. May send it to sleep. A Bonk wakes it with a bump. | tendwell | `greenhouse_done` | The overgrown greenhouse (the first Tendwell fight): put the wild things to sleep and prune. |
| Oompah (`rhythm`) | 6 | A rhythm fart. Press the button on the beat for a much bigger blast (x1.7). Rings reeds and wraith choirs like a bell. | wickwater | `band_tuned` | After the band is tuned: the band's beat teaches him to time it. Name is the roster's placeholder. |
| Tide-turner (`tide_turner`) | 9 | A low-tide fart. Washes every foe: strips swells, shields and Stinky, and exposes clingers. Hurts washy foes most. | tidesend | `lodgemoor_woken` | After Lodgemoor wakes and gives the sluice key: he teaches the tide's knack. Name is a placeholder. |
| Compost cloud (`compost`) | 10 | A rich, warm cloud. Leaves every foe Stinky. Plants and fungus love it: it heals the plant ones. | tendwell | `marrow_done` | The prize marrow (pacing growth): the garden village shows him the compost's worth. Name is a placeholder. |

| Move | Cost (Light) | Effect | Learned | Story flag | How (proposal) |
|---|---|---|---|---|---|
| Glow (`glow`) | 5 | Her light on every foe. Murk hates it; the rest barely notice. | wickwater | `firefly_with_pip` | She fights beside Pip from the festival village on; these three come with her. |
| Flash (`flash`) | 4 | A dazzle. Knocks its time gauge back, breaks a spell, wakes Pip. | wickwater | `firefly_with_pip` | She fights beside Pip from the festival village on; these three come with her. |
| Soothe (`soothe`) | 6 | A warm glow that mends Pip a little. | wickwater | `firefly_with_pip` | She fights beside Pip from the festival village on; these three come with her. |
| Lantern buoy (`lantern_buoy`) | 9 | She hangs a lantern over the fight. For a while every foe misses more (about 25%). | tidesend | `lickers_cleared` | After the stilt-lickers: the Bell Tower Quay's dark corners and her lanterns. Name from the battle plan. |
| Sunbeam (`sunbeam`) | 11 | A slow, warm shine that mends Pip over time (about 8 health every 2.5 seconds for 15 seconds). Hurts the fungus. | tendwell | `shade_done` | Shellingham's shade garden is where she learns to shine slowly (canon). Name from the battle plan. |

Limit levels and the Firefly two-hander are in `limit.json` (levels at Wickwater start, after the Clog, and on arriving in Lowmere; the sparkler needs 40 Light). Feed is a Pip command: 6 FP gives 12 Light; Firefly has about 45 Light when she joins and gains 3 a level. One new thing the plan didn't list: `foe weaknesses` as damage kinds (physical, fresh, stink, light, sound, wash, growth), with murk weak to fresh air and light, shrooms to stink, the fungus to light, reeds to sound.

## Treats (items)
The user's frozen-treat list from section 3 of `docs/plans/battle-design.md` (PR 219), with numbers. `items.json` is **generated** from the `items` list in `scaling.json`: a percent becomes the number the loader reads at the par of the waypoint the treat arrives, and the price is the treat's `price_fights` times the pebbles of a normal fight there (so a lolly costs about two fights). The data uses the loader's own keys (`fp`, `relight`, `revive`, `everything`, `cure`, `buff`, `throw`); the build script turns the percent values into them, and `lab_count` is how many the battle lab starts with. Marsh berry and Fizzy water stay as cheap early finds. Names are placeholders. Sniff is a command, not a treat. **Game over is the whole party out**: Pip down and Firefly dim (Light 0), no Pong salts to use. The simulator plays it that way.

| Treat (`id`) | Effect (numbers at the par it arrives) | Arrives | Price (pebbles) |
|---|---|---|---|
| Marsh berry (`berry`) | HP +30 | marsh | found only |
| Fizzy water (`fizz`) | FP +15 | marsh | found only |
| Pond mint (`pond_mint`) | cures Stinky, Sleepy, Hypnotised, Murky | marsh | 14 |
| Ice lolly (`ice_lolly`) | HP +40 (45%) | wickwater_tail | 31 |
| Twin lolly (`twin_lolly`) | HP +109 (85%) | tidesend_tail | 99 |
| Ice cream (`ice_cream`) | FP +14 (40%) | wickwater_tail | 31 |
| Triple scoop (`triple_scoop`) | FP +43 (85%) | tidesend_tail | 99 |
| Pong salts (`pong_salts`) | revives Pip at 25% HP | wickwater_tail | 94 |
| Sherbet spark (`sherbet_spark`) | Light +21 (50%) | wickwater_tail | 47 |
| Sherbet fountain (`sherbet_fountain`) | Light +57 (100%) | tidesend_tail | 139 |
| Knickerbocker glory (`knickerbocker_glory`) | everything back, Pip revived | tendwell_fungus | found only |
| Fizzy pop (`fizzy_pop`) | buff haste 1.4, seconds 20 | wickwater_horde | 50 |
| Wafer shield (`wafer_shield`) | buff damage_taken 0.5, seconds 20 | wickwater_horde | 50 |
| Hundreds and thousands (`hundreds_and_thousands`) | buff regen_pct 0.03, every 2.5, seconds 15 | tidesend_tail | 60 |
| Hot sauce drop (`hot_sauce_drop`) | buff next_fart 2.0 | tidesend_clog | 60 |
| Brain freeze (`brain_freeze`) | thrown: foe_speed 0.5, seconds 15 | tidesend_tail | 70 |
| Toffee (`toffee`) | thrown: stop_turns 1 | tendwell_glass | 90 |

What the simulator gives Pip to carry is the `bag` list in `scaling.json` (a plain player who bought a sensible amount). It uses lollies, ice cream, Sherbet and Pong salts; buffs and thrown treats are left out, so they are free extra margin.

## The simulator
`python3 tools/battle_sim.py` plays each fight many times (Good taps, Feed when she's dim, Soothe when Pip is hurt, treats, Pong-salts revives) at the par level and at Pip 10 and 20 levels above it. Options: `--difficulty story|normal|hard`, `--tap good|perfect|miss`, `--runs`, `--only`, `--overworld`. Normal fights start from full health and FP; a set piece is its chained groups with a mend between. Results with 400 runs, normal difficulty, Good taps (hits is hits Pip takes, min is real minutes at 9 seconds a turn):
```
400 runs per fight, difficulty normal, taps good. Targets: normal win 99%, 2.0 to 3.2 Pip turns; set piece win 70% to 85%, 3 to 5 minutes.
Grinder columns: Pip 10 and 20 levels above par (normal foes flee from 12 levels up; set pieces are built at par + 0.5 x the gap).
fight                    par |   win turns  hits  min |  +10 win turns  hits |  +20 win turns  hits
wickwater_steam_a1         3 |  100%   2.0   0.7  0.3 |     100%   1.0   0.4 |    flees            
wickwater_steam_a2         3 |  100%   2.9   1.5  0.4 |     100%   2.3   1.4 |    flees            
wickwater_steam_a3         3 |  100%   3.9   3.0  0.6 |     100%   3.2   3.0 |    flees            
murk_horde                 4 |   86%  23.0  22.4  3.5 |     100%  16.4  17.8 |     100%  14.3  17.3
tidesend_quay_b1           8 |  100%   2.8   5.1  0.4 |     100%   2.0   5.3 |    flees            
tidesend_quay_b2           8 |  100%   2.8   5.2  0.4 |     100%   2.0   5.3 |    flees            
tidesend_sunken_b1         8 |  100%   2.2   1.9  0.3 |     100%   2.0   1.4 |    flees            
tidesend_sunken_c1         8 |  100%   2.2   1.9  0.3 |     100%   2.0   1.3 |    flees            
the_clog                   8 |   75%  24.2   9.4  3.6 |      98%  18.7   7.8 |     100%  16.5   7.8
tendwell_glass_a1         11 |  100%   3.3   1.9  0.5 |     100%   2.6   1.4 |    flees            
tendwell_glass_a2         11 |  100%   3.9   3.0  0.6 |     100%   3.4   2.7 |    flees            
tendwell_glass_a3         11 |  100%   3.4   3.5  0.5 |     100%   2.7   2.9 |    flees            
tendwell_wilt_a1          11 |  100%   2.0   0.7  0.3 |     100%   1.0   0.5 |    flees            
tendwell_wilt_a2          11 |  100%   1.8   1.8  0.3 |     100%   1.7   1.4 |    flees            
tendwell_wilt_a3          11 |  100%   1.8   2.3  0.3 |     100%   1.6   2.2 |    flees            
the_fungus                12 |   83%  31.0  22.2  4.7 |      96%  24.0  19.6 |     100%  19.3  16.1
the_general               14 |   86%  33.9  21.3  5.1 |      92%  27.6  19.4 |      98%  23.1  15.8
lowmere_wisp_bayou        14 |  100%   1.0   0.2  0.1 |     100%   1.0   0.2 |    flees            
lowmere_wisp_frog         14 |  100%   1.0   0.3  0.1 |     100%   1.0   0.3 |    flees            
lowmere_wisp_garden       14 |  100%   1.0   0.2  0.1 |     100%   1.0   0.2 |    flees            
lair_a                    10 |  100%   4.5   3.6  0.7 |     100%   3.6   2.6 |    flees            
lair_b                    13 |  100%   4.7   4.3  0.7 |     100%   3.3   3.3 |    flees            
lair_c                    16 |   98%   5.5   4.5  0.8 |     100%   4.0   3.2 |    flees            
marsh_blob                 1 |  100%   2.0   0.8  0.3 |     100%   1.0   0.3 |    flees            
marsh_blobling_pair        1 |  100%   3.0   4.3  0.5 |     100%   3.0   4.3 |    flees            
marsh_frog_drummer         1 |  100%   2.4   1.3  0.4 |     100%   2.2   1.1 |    flees            
```
Read it with care: the **set pieces' special rules (instruments, tides, bulk, lamps) are not modelled**, so their win rates are the skeleton's and sit near the top of the 70 to 85 percent target, for the rules to take the rest. Normal fights are all 99 to 100 percent. On hard (foes 1.15 health, 1.1 damage) the Clog is about 24 percent and the general 68; on story, set pieces are 100. Perfect taps raise the Clog from 75 to 97 percent; misses drop it to 0. The Clog's skeleton is the one the treats move most: it was 90 percent before they were counted. The sim also leaves out foe status effects on Firefly, Run, the Limit bar and the two-hander, and plays foes' effects roughly. Numbers to tune in the lab, not facts.

## What the battle core needs (the effects the loader doesn't know)
Each plays as the nearest known effect until built (tell Code, THE-148):
- Farts: **rhythm** (Oompah: timing window, x1.7 on the beat), **wash** (Tide-turner: ends swells, Stinky and buffs on every foe), **spread_stink** (Compost cloud: Stinky on all foes; heals plant and fungus foes).
- Firefly: **field_light** (Lantern buoy: foes miss 25 percent more for 20 seconds), **regen** (Sunbeam: heal over time; double damage to fungus).
- Foes: Sulk (skip a turn and mend), Pop (a dying spore puff may sleep Pip), Regrow (heals; more while Firefly's Light is 0), fungus tag taking double from light, Tangle (slows Pip), plant foes healed by Pip's farts, a sound weakness, Chorus draining Firefly's Light.
- Set pieces: see `set_pieces.json` (instrument meters, the sluice command and Bloat meter, Bulk meter, lamps, water steps, vines and Bind, phase chaining with a mend, the scripted escape).
- The difficulty setting, the flee rule, boss scaling and EXP fade, from `scaling.json` and `battle_scale.py`.
- Group files carry extra fields the loader ignores (`par`, `kind`, `scenes`, `waypoint`, `next_group`, `set_piece`, `optional`). A group's `next_group` chains waves and phases.

## Art needed
Borrowed models to replace if the user wants these foes to look right: drooping shroom (green grunt, static), spore puff, fungus thing, overgrown vine, the fungus (all the murk blob), murk blobling (the blob, small), reed brute (the murk brute kit), hypnotised mole (Old Mole's kit), the villager wisps (the wraith). No paid generation done here: a Meshy pass would be a cost decision for the user.

## Open questions (for the user)
1. **Level bonus**: allow a small damage gain per level (needed for the formula), or keep levels to health and FP and let foe health stay flat? (Recommended: the 6 percent.)
2. **Marsh fights**: three tutorial fights before the village (none are on the board). Keep, trim or none?
3. **Smoke Basin wisps**: three optional let-them-go fights proposed; the sidecar has none. Keep, or walk-past only?
4. **Drooping shroom**: a Mouldworks shroom or a marsh one the murk took? (Story Room question in the return.)
5. **One Wickwater tail only**: add a second so the story path has a spare fight there?
6. **Names**: every move and new foe above is a placeholder, in the Story Room return as brainstorm entries.
7. **Hard mode** is steep on the Clog (24 percent) in the skeleton even after softening to 1.15 and 1.1; soften more, or leave it for the set pieces' rules to ease?
8. **Treats**: the numbers are percent of Pip's health, FP or Light at the par they arrive; prices are two fights for a lolly or ice cream, five for a twin lolly or triple scoop, six for Pong salts. Right? Names are placeholders.
9. **Flee gap and cap**: normal foes flee from 12 levels above par and the level cap is 30 (the user's picks were 'normals never scale' and 'cap about 30'; the 12 is mine). Keep?
10. **Which scene teaches each fart** and who teaches it (the return has the question).
11. **Overworld biome ids** and lairs: THE-145 and THE-147 may rename or move them.
12. **Foe EXP is generous at set pieces** (the Clog about 465, the fungus 590): the story path jumps three levels at each. Smaller prizes and more tail fights smooth it.
