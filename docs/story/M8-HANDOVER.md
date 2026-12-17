# M8 story handover (for the game side)

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

Start here for M8 story wiring. Facts come from `docs/DECISIONS.md` (2026-12-11 lines), `docs/story/returns/` and Linear. The plan behind it: https://claude.ai/artifact/6P73ixtYQHNJtTMKqWPBw1

> **Refreshed 17 Dec 2026 (THE-89).** `docs/story/data.json` and `story-all.md` now match the live Story Room (latest edit 11 Dec), so "The Lid" and the seven Lowmere beats have B-numbers (table in section 5). What changed is in `README.md`, "What the 17 Dec refresh changed". The return files below are still not imported (THE-94), so the beats they add have no B-number.

## 1. Where the story lives right now
The return files in `docs/story/returns/` are the working story record for M8. The Story Room import is parked (THE-94), so nothing here is canon-flipped in the Story Room yet, and the Story Room does not match these files until the import. Read beats and lines straight from the files. Later files build on earlier ones, in this order:

1. `story-return-ho-20261208-1352-d3bcf0-overworld-route.json`
2. `...-hub-split.json`
3. `...-placeholder-lines.json`
4. `...-pre-game-fakeout.json`

Each entry is `create` or `update` with an `id`; beats carry `order`, `place` and (for hub quests) "Plays on:" screen ids. Placeholder scenes (`ph_*`) carry `beat`, `screen` or `spot`, `trigger`, `lines`, `copy` and `repeat`. (The `world-filler` returns from 8 Dec hold barks, signs and lore books.)

## 2. Structure (decided 11 Dec)
- Hubs are painted, pre-rendered screens. The roads between them are a 3D FF7-style overworld. Hubs get simple exits onto the map; side quests are dotted around it.
- Story points trigger at chokepoints on the overworld: `ow_a1` to `ow_a4` (hub 1 to 2), `ow_b1` to `ow_b4` (hub 2 to 3), `ow_c2` (hub 3 to 4). C1 is `hub_4_the_road_down` and C3 is `hub_4_hes_waiting`, both existing beats.
- Route is locked (THE-69, DECISIONS 2026-12-11): hubs, Lowmere, and the eleven chokepoints.
- The opening marsh up to hub 1 stays painted screens. This is still only a suggestion in DECISIONS (the map opens after hub 1's finale); ow_a1 ("The map reveal") is written that way.

## 3. Beat list for M8
Beat id, then where it plays (screen id, or overworld spot). Order follows play.

**Opening (marsh, painted):** `pip_2_prelude_the_wrong_door` is the pre-game fakeout (THE-88), merged into the canon prelude beat (order 5, retitled "Pre-game fakeout (the wrong door)"), with scenes `ph_prefakeout_title_boast`, `ph_prefakeout_comedy_bit` and `ph_prefakeout_blow_reboot`. The blow is the physical blow through the companion app; the on-screen button mash is the backup if the app is missing or not paired. About 90 seconds. Then the marsh beats, each with one placeholder scene: `pip_2_opens_on_the_game_show_door_and_a_last_time_on_pip_rec` (fb_door_day_01), first land (m1_arrival_morning_01), `the_first_puddle` (m1_first_puddle_morning_01), `the_first_tub` (m1_first_tub_day_01), `the_fairy_and_the_frog` (m1_frog_log_afternoon_01), `firefly_comes_down_the_hill` (m1_camp_dawn_01), `spread_the_light` (m1_hill_path_dawn_02), `squirrels_run` (m1_reed_bridge_day_01), `the_toad_who_wont` (m1_toad_house_afternoon_01).

**Hub 1 (THE-91):** `the_festival_village` (h1_courtyard_day_01), `ice_cream_rain` (h1_market_day_01), `the_festival_where_the_dread_starts` (h1_festival_dusk_01); quests `h1_q1_the_lost_tadpoles` (h1_frog_homes_day_01), `h1_q2_the_festival_bunting` (h1_sq_bunting_tree_day_01), `h1_q3_tiptoe_past_the_organ` (h1_sq_tiptoe_route_day_01), `h1_q4_tune_the_band` (h1_bandstand_day_01), `h1_q5_waking_the_swirl_eyed_visitors` (h1_festival_dusk_02); finale `the_murk_push_pip_2_climax` (h1_hyp_courtyard_night_02).

**Overworld A (THE-92):** `ow_a1_the_map_reveal` (last lantern post out of hub 1), `ow_a2_the_turning_signpost` (fork island signpost), `ow_a3_the_wrong_lights` (wrong-lights clearing), `ow_a4_first_sight_of_the_stilts` (tide flats by the jammed sluice).

**Hub 2 (THE-91):** `hub_2_the_stilt_village` (h2_entrance_morning_01); `h2_q1_the_beached_barge` (h2_barge_stuck_day_01), `h2_q2_the_drowned_huts` (h2_drowned_lane_morning_01), `h2_q3_the_halfway_path` (h2_halfway_path_afternoon_01), `h2_q4_the_stilt_lickers` (h2_listing_houses_day_01), `h2_q5_the_swirl_eyed_sluice_keeper` (h2_sluice_house_day_01); finale `h2_finale_the_clog` (h2_sluice_gate_main_afternoon_01).

**Overworld B:** `ow_b1_the_far_sluice` (the flats' far sluice), `ow_b2_mud_to_grass` (region border), `ow_b3_the_sliding_terraces` (collapsed terraces), `ow_b4_the_grey_tunnel` (blocked tunnel to the garden wall).

**Hub 3:** `hub_3_the_garden_village` (h3_garden_village_day_01); `h3_q1_the_vine_bridge` (h3_vine_ditch_day_01), `h3_q2_the_overgrown_greenhouse` (h3_greenhouse_overgrown_day_01), `h3_q3_the_prize_marrow` (h3_marrow_patch_afternoon_01), `h3_q4_the_shade_garden` (h3_shade_garden_day_01), `h3_q5_the_sunflower_relay` (h3_sunflower_square_afternoon_01); finale `hub_3_finale_the_lid` (h3_lid_crown_01).

**Overworld C and Lowmere:** `hub_4_the_road_down` (C1, r34_leave_day_01), `ow_c2_the_swirl_meadow` (r34_swirl_meadow_dusk_01), `hub_4_hes_waiting` (C3, r34_rim_night_01), then `hub_4_the_general` (h4_lowmere_overhead_night_01), `hub_4_alone_and_losing` (h4_lowmere_fog_night_01), `hub_4_help_comes_back`, `hub_4_all_three_at_once`, `hub_4_the_twitch` and `hub_4_he_gets_away` (all h4_lowmere_battle_night_01). After the escape there is a to-be-continued card (`ph_to_be_continued`).

Linear issues: THE-88 fakeout, THE-90 rough overworld (flat placeholder map; the full 3D map stays THE-28), THE-91 hub-split beats, THE-92 chokepoints, THE-93 placeholder lines, THE-71 every beat in the game as placeholder lines (the build issue that uses this file), THE-89 refresh of this docs/story snapshot (done 17 Dec, see the note at the top), THE-94 Story Room import (parked). Left out of M8: catch the squirrel, the barrow race, master chef (brainstorm).

## 4. Caveats
- The Lid and Lowmere's beats were written from titles and screen specs only (the Story Room text is not in the repo). The user still needs to check them.
- Q14 (how the story ends after the escape) is open. Don't write an ending.
- The placeholder scenes are brainstorm status, rough wording, for following the story start to end. Final wording comes later.
- Whether the fakeout replaces or sits beside the older `the_wrong_door` draft is the user's call at import.
- The Story Room is not updated until the import.

## 5. Rule
Every build issue names the beat it implements, by beat id (e.g. `h2_q3_the_halfway_path`) and its B-number where it has one (e.g. B39). Beats that only exist in the return files (everything with an `ow_`, `h1_q`, `h2_q`, `h3_q` or `ph_` id, plus the region quests) have no B-number yet, so the id is the name. B-numbers shift when a beat is inserted, so always name the id too.

B-numbers as of the 17 Dec refresh (Pip 2; Pip 1 is B2 to B24 and the series-wide knapsack beat is B1):

| B | Beat id | Title | Status |
|---|---|---|---|
| B25 | `pip_2_prelude_the_wrong_door` | Prelude: the wrong door | canon |
| B26 | `pip_2_opens_on_the_game_show_door_and_a_last_time_on_pip_rec` | Pip 2 opens on the game-show door and a "last time on PIP" recap | canon |
| B27 | `pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe` | Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." | canon |
| B28 | `the_first_puddle` | The first puddle | canon |
| B29 | `the_first_tub` | The first tub | canon |
| B30 | `the_fairy_and_the_frog` | The fairy and the frog | canon |
| B31 | `firefly_comes_down_the_hill` | Firefly comes down the hill | canon |
| B32 | `spread_the_light` | Spread the light | maybe |
| B33 | `squirrels_run` | "Squirrels! Run!" | canon |
| B34 | `catch_the_squirrel` | Catch the squirrel | brainstorm |
| B35 | `the_toad_who_wont` | The toad who won't | canon |
| B36 | `the_festival_village` | The festival village | canon |
| B37 | `festival_barrow_race` | Festival barrow race | brainstorm |
| B38 | `ice_cream_rain` | Ice cream rain | maybe |
| B39 | `the_festival_where_the_dread_starts` | The festival, where the dread starts | canon |
| B40 | `win_the_village_over` | Win the village over | canon |
| B41 | `the_murk_push_pip_2_climax` | The murk push (hub 1 finale) | canon |
| B42 | `walking_on_he_cant_not_help` | Walking on: he can't not help | canon |
| B43 | `hub_2_the_stilt_village` | Hub 2: the stilt village | canon |
| B44 | `hub_3_the_garden_village` | Hub 3: the garden village | canon |
| B45 | `hub_3_finale_the_lid` | Hub 3 finale: The Lid | canon |
| B46 | `hub_4_the_general` | Hub 4: the general | canon |
| B47 | `hub_4_the_road_down` | The road down | brainstorm |
| B48 | `hub_4_hes_waiting` | He's waiting | brainstorm |
| B49 | `hub_4_alone_and_losing` | Alone, and losing | brainstorm |
| B50 | `hub_4_help_comes_back` | Help comes back | brainstorm |
| B51 | `hub_4_all_three_at_once` | All three at once | brainstorm |
| B52 | `hub_4_the_twitch` | The twitch | brainstorm |
| B53 | `hub_4_he_gets_away` | He gets away | brainstorm |
| B54 | `master_chef_surgeon_dj` | Master chef, surgeon, DJ | brainstorm |
