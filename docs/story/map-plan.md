# Map plan (board export, 2026-12-14)

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

> **Proposal, not canon.** This is a verbatim export of the user's map planning board, dated 2026-12-14, filed here so it lives in the repo. The export itself says nothing in it is canon until the user says yes, and that still holds. It adds no scenes and changes no scope (`docs/BRIEF.md`). Status for the work it implies lives on the Linear board, not here.
>
> Open gaps the export itself shows: scenes flagged as dead ends (one exit only), scenes with no exits, the Market square district being placeholders (centre plus spokes 2 to 6 unnamed), and the unsettled "Reed-Basket Dump" and "Stilt Boardwalk Play Deck" ideas.
>
> Everything below the line is the export, unedited.

---

# Pip FF7 map plan

Exported 2026-12-14 from the planning board. Naming: REGION (big area linked by the 3D overworld) > DISTRICT (cluster around a central square) > SCENE (one painted screen).
Seed labels: [repo] came from docs or tools/screens/links.txt, [call] was agreed with the user, [placeholder] is a stand-in. Nothing here is canon until the user says yes.

## Region: Marsh

Region from the call: the marsh, Monarch's Wallow, reached through the 3D overworld. Seeded with the opening marsh trail and Hub 1 village from the repo. Roads (r12_, r23_), Hub 2 and Hub 3 are not seeded, and variants (dusk/night/hypnotised) are left out.

Links to other regions: Hub 2 area

### District: Opening marsh trail [repo]

From tools/screens/links.txt (m1_ screens). Exits are read from the repo, ones marked guess are dashed. Not a hub: it is the chain of screens before Hub 1.

Links to other districts: Hub 1 village

Art run order:
1. Dark stretch 2 [in game]
2. Dark stretch [in game]
3. Cornered stump [in game]
4. Low branches [in game]
5. Reed bridge 2 [in game]
6. Treetop post [in game]
7. Reed bridge [in game]
8. Hill path (dawn) [in game]
9. Camp (dawn) [in game]
10. First tub [in game]
11. Frog log [in game]
12. Tub loop [in game]
13. Slippery gulch [in game]
14. Deeper bog 2 [in game]
15. Deeper bog 3 [in game]
16. Deeper bog [in game]
17. Light in mist 2 [in game]
18. Light in mist [in game]
19. Lilypad pool [in game]
20. Sign [in game]
21. Arrival [in game]

#### Scene: Arrival
- Status: in game | Source: repo | Repo screen: `m1_arrival_morning_01`
- Purpose: The very first screen, where Pip lands.
- Pip: Rough run: leaves by the top exit. Plays ph_last_time_on_pip, ph_first_land.
- Exits: Sign
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Camp (dawn)
- Status: in game | Source: repo | Repo screen: `m1_camp_dawn_01`
- Purpose: Same camp at dawn, the morning Firefly arrives.
- Pip: Rough run: leaves by the top exit. Plays ph_firefly_arrives.
- Exits: Frog log; Hill path (dawn)
- Prototype image: none

#### Scene: Cornered stump
- Status: in game | Source: repo | Repo screen: `m1_cornered_stump_day_01`
- Purpose: Dead end where the squirrel is cornered and reads the letter.
- Exits: Low branches
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Dark stretch
- Status: in game | Source: repo | Repo screen: `m1_dark_stretch_day_01`
- Purpose: A dark stretch Firefly has to light.
- Pip: Rough run: leaves by the top exit.
- Exits: Reed bridge 2; Dark stretch 2
- Prototype image: none

#### Scene: Dark stretch 2
- Status: in game | Source: repo | Repo screen: `m1_dark_stretch_day_02`
- Purpose: Dark stretch variant with roots.
- Pip: Rough run: leaves by the top exit.
- Exits: Dark stretch; Approach (Hub 1 village)
- Prototype image: none

#### Scene: Deeper bog
- Status: in game | Source: repo | Repo screen: `m1_deeper_bog_day_01`
- Purpose: Path filler deeper in.
- Pip: Rough run: leaves by the top exit.
- Exits: Light in mist 2; Deeper bog 2
- Prototype image: none

#### Scene: Deeper bog 2
- Status: in game | Source: repo | Repo screen: `m1_deeper_bog_day_02`
- Purpose: Path filler, fork.
- Pip: Rough run: leaves by the right exit.
- Exits: Deeper bog; Slippery gulch; Deeper bog 3
- Prototype image: none

#### Scene: Deeper bog 3
- Status: in game | Source: repo | Repo screen: `m1_deeper_bog_day_03`
- Purpose: Path filler with an oddity.
- Pip: Rough run: leaves by the top exit.
- Exits: Deeper bog 2; First tub
- Prototype image: none

#### Scene: First tub
- Status: in game | Source: repo | Repo screen: `m1_first_tub_day_01`
- Purpose: B3, the first tub.
- Pip: Rough run: leaves by the right exit. Plays ph_first_tub.
- Exits: Deeper bog 3; Frog log; Tub loop (one way in)
- Prototype image: none

#### Scene: Frog log
- Status: in game | Source: repo | Repo screen: `m1_frog_log_afternoon_01`
- Purpose: The frog's drumming spot, normal state.
- Pip: Rough run: leaves by the top exit. Plays ph_fairy_and_frog.
- Exits: First tub; Camp (dawn); Tub loop (one way in)
- Prototype image: none

#### Scene: Hill path (dawn)
- Status: in game | Source: repo | Repo screen: `m1_hill_path_dawn_01`
- Purpose: The hill Firefly comes down.
- Pip: Rough run: leaves by the top exit. Plays ph_spread_the_light.
- Exits: Camp (dawn); Reed bridge
- Prototype image: none

#### Scene: Light in mist
- Status: in game | Source: repo | Repo screen: `m1_light_in_mist_morning_01`
- Purpose: The pale light showing the way.
- Pip: Rough run: leaves by the top exit.
- Exits: Lilypad pool; Light in mist 2
- Prototype image: none

#### Scene: Light in mist 2
- Status: in game | Source: repo | Repo screen: `m1_light_in_mist_morning_02`
- Purpose: The light moves on.
- Pip: Rough run: leaves by the top exit.
- Exits: Light in mist; Deeper bog
- Prototype image: none

#### Scene: Lilypad pool
- Status: in game | Source: repo | Repo screen: `m1_lilypad_pool_morning_01`
- Purpose: The frog's lily pad.
- Pip: Rough run: leaves by the top 85 exit.
- Exits: Sign; Light in mist
- Prototype image: none

#### Scene: Low branches
- Status: in game | Source: repo | Repo screen: `m1_low_branches_day_01`
- Purpose: Chase along low branches.
- Exits: Reed bridge 2; Cornered stump; Treetop post (one way in)
- Prototype image: none

#### Scene: Reed bridge
- Status: in game | Source: repo | Repo screen: `m1_reed_bridge_day_01`
- Purpose: Run and chase screen, straight.
- Pip: Rough run: leaves by the top exit. Plays ph_squirrels_run.
- Exits: Hill path (dawn); Reed bridge 2
- Prototype image: none

#### Scene: Reed bridge 2
- Status: in game | Source: repo | Repo screen: `m1_reed_bridge_day_02`
- Purpose: Chase screen, forked bridge.
- Pip: Rough run: leaves by the top exit. Plays ph_toad_who_wont.
- Exits: Reed bridge; Low branches; Dark stretch
- Prototype image: none

#### Scene: Sign
- Status: in game | Source: repo | Repo screen: `m1_sign_morning_01`
- Purpose: The sign screen.
- Pip: Rough run: leaves by the top exit. Plays ph_first_puddle.
- Exits: Arrival; Lilypad pool
- Prototype image: none

#### Scene: Slippery gulch
- Status: in game | Source: repo | Repo screen: `m1_slippery_gulch_day_01`
- Purpose: The "slippery gulch" from the sign.
- Exits: Deeper bog 2
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Treetop post
- Status: in game | Source: repo | Repo screen: `m1_treetop_post_day_01`
- Purpose: Oddity: the squirrels' treetop post route.
- Exits: Low branches (one way out)
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Tub loop
- Status: in game | Source: repo | Repo screen: `m1_tub_loop_day_01`
- Purpose: m1 tub loop.
- Exits: First tub (one way out); Frog log (one way out)
- Prototype image: none

### District: Hub 1 village [repo]

Courtyard-centred cluster, from the h1_ screens and their links. Side-quest screens (h1_sq_) are not seeded. Market lane lives in the Market square district.

Links to other districts: Opening marsh trail, Market square

Art run order:
1. Courtyard (central square) [in game]
2. Courtyard north [in game]
3. Courtyard south [in game]
4. Exit boardwalk (dawn) [in game]
5. Fairy nooks (dusk) [in game]
6. Frog homes [in game]
7. Marsh edge boardwalk [in game]
8. Quiet signs [in game]
9. Festival gate (dusk) [in game]
10. Behind huts [in game]
11. Festival games (dusk) [in game]
12. Squirrel tree [in game]
13. Barrow start [idea]
14. Organ rears (night) [idea]
15. Barrow finish win [idea]
16. Organ low (dusk) [prompted]
17. Barrow finish loss [idea]
18. Organ close [prompted]
19. Barrow course [prompted]
20. Organ back in time (night) [idea]
21. Approach [in game]
22. Back jetty (dusk) [in game]
23. Gate (dusk) [prompted]
24. Squirrel tree (dusk) [prompted]
25. Organ wrong tune (night) [idea]
26. Courtyard overhead [prompted]
27. After smoke horizon (dawn) [prompted]
28. Bandstand [in game]
29. Hut interior (night) [in game]
30. Hut interior [in game]
31. Lane barrels [in game]
32. Lane washing [in game]

#### Scene: Approach
- Status: in game | Source: repo | Repo screen: `h1_approach_afternoon_01`
- Purpose: The boardwalk approach.
- Pip: Rough run: leaves by the top exit.
- Exits: Dark stretch 2 (Opening marsh trail); Courtyard
- Prototype image: none

#### Scene: Bandstand
- Status: in game | Source: repo | Repo screen: `h1_bandstand_day_01`
- Purpose: The band's spot, before tuning (B14 quest 1).
- Exits: Lane barrels
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Behind huts
- Status: in game | Source: repo | Repo screen: `h1_behind_huts_day_01`
- Purpose: h1 behind huts.
- Exits: Lane barrels (one way out); Fairy nooks (dusk) (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Courtyard (central)
- Status: in game | Source: repo | Repo screen: `h1_courtyard_day_01`
- Purpose: Village centre, main screen.
- Pip: Rough run: leaves by the top exit. Plays ph_festival_village.
- Exits: Approach; Courtyard north; Lane washing; Quiet signs
- Prototype image: none

#### Scene: Courtyard north
- Status: in game | Source: repo | Repo screen: `h1_courtyard_north_day_01`
- Purpose: Courtyard, north side.
- Pip: Rough run: leaves by the left exit.
- Exits: Courtyard; Market lane (Market square); Courtyard south
- Prototype image: none

#### Scene: Courtyard south
- Status: in game | Source: repo | Repo screen: `h1_courtyard_south_afternoon_01`
- Purpose: Courtyard, south side.
- Exits: Courtyard north; Squirrel tree
- Prototype image: none

#### Scene: Exit boardwalk (dawn)
- Status: in game | Source: repo | Repo screen: `h1_exit_boardwalk_dawn_01`
- Purpose: Leaving hub 1, the road out.
- Exits: Marsh edge boardwalk; Festival gate (dusk) (one way in)
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Fairy nooks (dusk)
- Status: in game | Source: repo | Repo screen: `h1_fairy_nooks_dusk_01`
- Purpose: Side street, fairy homes.
- Exits: Frog homes; Marsh edge boardwalk; Behind huts (one way in)
- Prototype image: none

#### Scene: Festival games (dusk)
- Status: in game | Source: repo | Repo screen: `h1_festival_games_dusk_01`
- Purpose: A game stall area.
- Exits: Festival gate (dusk)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Festival gate (dusk)
- Status: in game | Source: repo | Repo screen: `h1_festival_gate_dusk_01`
- Purpose: Where the affected visitors arrive (the dread starts).
- Exits: Festival games (dusk); Exit boardwalk (dawn) (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Frog homes
- Status: in game | Source: repo | Repo screen: `h1_frog_homes_day_01`
- Purpose: Side street at the clearing's edge.
- Exits: Quiet signs; Fairy nooks (dusk)
- Prototype image: none

#### Scene: Hut interior
- Status: in game | Source: repo | Repo screen: `h1_hut_interior_day_01`
- Purpose: A marsh folk home interior.
- Exits: Lane washing (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Hut interior (night)
- Status: in game | Source: repo | Repo screen: `h1_hut_interior_night_01`
- Purpose: Interior variant at night.
- Exits: Lane washing (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Lane barrels
- Status: in game | Source: repo | Repo screen: `h1_lane_barrels_day_01`
- Purpose: Back lane, crooked and cluttered.
- Exits: Lane washing; Bandstand; Behind huts (one way in)
- Prototype image: none

#### Scene: Lane washing
- Status: in game | Source: repo | Repo screen: `h1_lane_washing_day_01`
- Purpose: Side street.
- Exits: Courtyard; Lane barrels; Hut interior (one way in); Hut interior (night) (one way in)
- Prototype image: none

#### Scene: Marsh edge boardwalk
- Status: in game | Source: repo | Repo screen: `h1_marsh_edge_boardwalk_day_01`
- Purpose: Where the dry clearing ends and the marsh begins.
- Exits: Fairy nooks (dusk); Exit boardwalk (dawn)
- Prototype image: none

#### Scene: Quiet signs
- Status: in game | Source: repo | Repo screen: `h1_quiet_signs_day_01`
- Purpose: Pond edge with signs.
- Exits: Courtyard; Frog homes
- Prototype image: none

#### Scene: Squirrel tree
- Status: in game | Source: repo | Repo screen: `h1_squirrel_tree_day_01`
- Purpose: Side area, the squirrels' tree.
- Exits: Courtyard south
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: After smoke horizon (dawn)
- Status: prompted | Source: repo | Repo screen: `h1_after_smoke_horizon_dawn_01`
- Purpose: Hint 2 payoff, smoke trails heading off.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Back jetty (dusk)
- Status: in game | Source: repo | Repo screen: `h1_back_jetty_dusk_01`
- Purpose: Village edge, where the Organ's protection ends.
- Exits: Market lane (Market square)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Barrow course
- Status: prompted | Source: repo | Repo screen: `h1_barrow_course_afternoon_01`
- Purpose: Barrow race course layout.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Barrow finish loss
- Status: idea | Source: repo | Repo screen: `h1_barrow_finish_loss_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Barrow finish win
- Status: idea | Source: repo | Repo screen: `h1_barrow_finish_win_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Barrow start
- Status: idea | Source: repo | Repo screen: `h1_barrow_start_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Courtyard overhead
- Status: prompted | Source: repo | Repo screen: `h1_courtyard_overhead_day_01`
- Purpose: Layout or map shot of the whole hub.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Gate (dusk)
- Status: prompted | Source: repo | Repo screen: `h1_gate_dusk_01`
- Purpose: Through the arch, a first glimpse of the Organ.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Organ back in time (night)
- Status: idea | Source: repo | Repo screen: `h1_organ_back_in_time_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Organ close
- Status: prompted | Source: repo | Repo screen: `h1_organ_close_day_01`
- Purpose: Close on the sleeping face, for the tiptoe quest or an intro beat.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Organ low (dusk)
- Status: prompted | Source: repo | Repo screen: `h1_organ_low_dusk_01`
- Purpose: The sleeping giant, close to its scale.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Organ rears (night)
- Status: idea | Source: repo | Repo screen: `h1_organ_rears_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Organ wrong tune (night)
- Status: idea | Source: repo | Repo screen: `h1_organ_wrong_tune_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Squirrel tree (dusk)
- Status: prompted | Source: repo | Repo screen: `h1_squirrel_tree_dusk_01`
- Purpose: Looking up the squirrel tree at dusk.
- Exits: none yet
- Gap: no exits
- Prototype image: none

### District: Market square [call]

District from the call: one central square with about six exits fanning out to six spoke scenes. The centre and five spokes are placeholders to fill in; Market lane is a real repo screen.

Links to other districts: Hub 1 village

Art run order:
1. Market square (central square) [idea]
2. Market lane [in game]
3. The Reed-Basket Dump [idea]
4. Stilt Boardwalk Play Deck [idea]
5. Spoke 2 (unnamed) [idea]
6. Spoke 3 (unnamed) [idea]
7. Spoke 4 (unnamed) [idea]
8. Spoke 5 (unnamed) [idea]
9. Spoke 6 (unnamed) [idea]

#### Scene: Market square (central)
- Status: idea | Source: call | New, not in the repo yet
- Purpose: The busy central square of the market district. About six exits fan out from it to spoke scenes.
- Exits: Market lane; Spoke 2 (unnamed); Spoke 3 (unnamed); Spoke 4 (unnamed); Spoke 5 (unnamed); Spoke 6 (unnamed)
- Prototype image: none
- Notes: Not a repo screen yet. Nearest existing things: h1_market_day_01 (the market lane) and the battle_village_c backdrop ("Hub 1 village, market square", docs/story/battle-backdrops.md).

#### Scene: Market lane
- Status: in game | Source: repo | Repo screen: `h1_market_day_01`
- Purpose: Village market lane. A wide lane off the courtyard, stalls both sides.
- Pip: Rough run: leaves by the top exit. Plays ph_ice_cream_counted.
- Exits: Courtyard north (Hub 1 village); Market square; Back jetty (dusk) (Hub 1 village); The Reed-Basket Dump; Stilt Boardwalk Play Deck
- Prototype image: none
- Notes: Moved here as a spoke of the market square. Repo has it as a lane off Hub 1 courtyard north (guessed link).

#### Scene: Spoke 2 (unnamed)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: Placeholder exit from the market square. Needs a name and a purpose.
- Exits: Market square
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Spoke 3 (unnamed)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: Placeholder exit from the market square. Needs a name and a purpose.
- Exits: Market square
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Spoke 4 (unnamed)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: Placeholder exit from the market square. Needs a name and a purpose.
- Exits: Market square
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Spoke 5 (unnamed)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: Placeholder exit from the market square. Needs a name and a purpose.
- Exits: Market square
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Spoke 6 (unnamed)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: Placeholder exit from the market square. Needs a name and a purpose.
- Exits: Market square
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: The Reed-Basket Dump
- Status: idea | New, not in the repo yet
- Purpose: A comic dead-end spoke off the Market square where a sagging heap of broken baskets, fish crates and cabbage husks hides small rewards. Proposal only; whether it stays a dead end is not yet settled.
- Pip: Pip creeps along the heap's shadowed side to find a glinting trinket behind a fish crate, or farts at the heap's base to scatter the flies and reveal a different hidden item. Running makes the flies buzz up and keeps the trinket hidden.
- Art prompt idea: Modern Ghibli hand-painted game screen, fixed camera with raised 45 degree viewpoint, bright daylight. A sagging mound of broken reed baskets, fish crates and cabbage husks in the upper middle of a marsh village scene, a boggy puddle to one side, dragonflies in sunlit air, wide walkable muddy-green ground around the heap, exit path at the bottom edge, soft painterly detail.
- Exits: Market lane
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Stilt Boardwalk Play Deck
- Status: idea | New, not in the repo yet
- Purpose: A kids' playground built as a raised wooden deck over shallow marsh water, reached from Market lane. It is a lively, low-stakes spot in the Market square district with a small toy-rescue goal (proposed, not confirmed).
- Pip: Pip runs the rope bridges, creeps along the narrow rail gap, and farts to make the lily pads wobble. Pip talks to two or three kids, including one worried about a toy floating below, and can retrieve it via the lily-pad stepping path.
- Art prompt idea: Hand-painted modern Ghibli style, fixed camera at a raised 45-degree downward angle, bright daylight. A raised wooden play deck over shallow marsh water, with a rope bridge leading to a small tower with a tube slide, a curving lily-pad stepping path, reeds around the edges, dragonflies, warm weathered wood and soft shadows. Wide walkable plank foreground suited to a chibi character, with an entrance at the bottom edge.
- Exits: Market lane
- Gap: dead end, only one exit
- Prototype image: none

### District: Hub 1 side quests [repo]

Side-quest screens of Hub 1 (h1_sq_), from the repo. Where they hang off the village is not settled.

Art run order:
1. Sq bunting tree [prompted]
2. Sq bunting reeds [in game]
3. Sq squirrel nest [in game]
4. Sq drying frames [in game]
5. Sq reed bed [in game]
6. Sq tadpole reeds 2 [in game]
7. Sq tadpole reeds [in game]
8. Sq tadpole reeds 3 [in game]
9. Sq tiptoe route [prompted]
10. Sq tiptoe route 2 [prompted]

#### Scene: Sq bunting reeds
- Status: in game | Source: repo | Repo screen: `h1_sq_bunting_reeds_day_01`
- Purpose: Quest 3, bunting scattered in the reeds.
- Exits: Sq tadpole reeds; Sq bunting tree
- Prototype image: none

#### Scene: Sq bunting tree
- Status: prompted | Source: repo | Repo screen: `h1_sq_bunting_tree_day_01`
- Purpose: Quest 3, the bunting stuck up a tree.
- Exits: Sq bunting reeds
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Sq drying frames
- Status: in game | Source: repo | Repo screen: `h1_sq_drying_frames_day_01`
- Purpose: Quest 1, the new drum skin.
- Exits: Sq reed bed; Sq squirrel nest
- Prototype image: none

#### Scene: Sq reed bed
- Status: in game | Source: repo | Repo screen: `h1_sq_reed_bed_day_01`
- Purpose: Quest 1, cutting a fresh reed.
- Exits: Sq drying frames
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Sq squirrel nest
- Status: in game | Source: repo | Repo screen: `h1_sq_squirrel_nest_day_01`
- Purpose: Quest 1, the nest with the pinched string.
- Exits: Sq drying frames
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Sq tadpole reeds
- Status: in game | Source: repo | Repo screen: `h1_sq_tadpole_reeds_day_01`
- Purpose: Quest 2, hide-and-seek area A.
- Exits: Sq tadpole reeds 2; Sq tadpole reeds 3; Sq bunting reeds
- Prototype image: none

#### Scene: Sq tadpole reeds 2
- Status: in game | Source: repo | Repo screen: `h1_sq_tadpole_reeds_day_02`
- Purpose: Quest 2, hide-and-seek area B.
- Exits: Sq tadpole reeds
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Sq tadpole reeds 3
- Status: in game | Source: repo | Repo screen: `h1_sq_tadpole_reeds_day_03`
- Purpose: Quest 2, hide-and-seek area C.
- Exits: Sq tadpole reeds
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Sq tiptoe route
- Status: prompted | Source: repo | Repo screen: `h1_sq_tiptoe_route_day_01`
- Purpose: Quest 5, the stealth route past the Organ.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Sq tiptoe route 2
- Status: prompted | Source: repo | Repo screen: `h1_sq_tiptoe_route_day_02`
- Purpose: Quest 5, the tense close pass.
- Exits: none yet
- Gap: no exits
- Prototype image: none

## Region: Hub 2 area

Hub 2: a stilt village on a breathing marsh. Mechanic: tides (docs/story/story-all.md, pip_2_four_hubs). Region grouping is a guess for the board.

Links to other regions: Marsh, Hub 3 area

### District: Stilt village (Hub 2) [repo]

Hub 2: a stilt village on a breathing marsh. Mechanic: tides (docs/story/story-all.md, pip_2_four_hubs).

Art run order:
1. Split (central square) [in game]
2. Sluice house [in game]
3. Sluice interior [in game]
4. Beached boots [in game]
5. Beached channel door [in game]
6. Beached underside [in game]
7. Drowned square (night) [in game]
8. Beached lane [in game]
9. Pair2 low [in game]
10. Pair1 low [in game]
11. Boatyard [in game]
12. Tallest hut (night) [in game]
13. Breathing mud [in game]
14. Lookout (dusk) [in game]
15. Floating hut [in game]
16. Gate crossing [in game]
17. Beached interior [in game]
18. Sluice gate main [prompted]
19. Entrance [prompted]
20. Restored (dusk) [in game]
21. Overview high [prompted]
22. Listing houses [idea]
23. Halfway path [idea]
24. Sluice gauge [prompted]
25. Barge stuck [idea]
26. Drowned interior [in game]
27. Rope walkways [in game]
28. Sluice gate (night) [in game]
29. Sluice gate side [in game]
30. Drowned lane [in game]
31. Tide bell (dusk) [in game]
32. Drowned rooftops [prompted]
33. Drowned market [prompted]

#### Scene: Barge stuck
- Status: idea | Source: repo | Repo screen: `h2_barge_stuck_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Beached boots
- Status: in game | Source: repo | Repo screen: `h2_beached_boots_afternoon_01`
- Purpose: Mystery, the row of boots.
- Exits: Beached channel door
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Beached channel door
- Status: in game | Source: repo | Repo screen: `h2_beached_channel_door_day_01`
- Purpose: Mystery, the door in the channel floor.
- Exits: Beached underside; Beached boots
- Prototype image: none

#### Scene: Beached interior
- Status: in game | Source: repo | Repo screen: `h2_beached_interior_day_01`
- Purpose: Inside a stranded hut that has tilted.
- Exits: Beached lane (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Beached lane
- Status: in game | Source: repo | Repo screen: `h2_beached_lane_morning_01`
- Purpose: A stranded street.
- Exits: Split; Beached underside; Gate crossing (one way in); Beached interior (one way in)
- Prototype image: none

#### Scene: Beached underside
- Status: in game | Source: repo | Repo screen: `h2_beached_underside_day_01`
- Purpose: Beneath the stranded huts.
- Exits: Beached lane; Beached channel door
- Prototype image: none

#### Scene: Boatyard
- Status: in game | Source: repo | Repo screen: `h2_boatyard_day_01`
- Purpose: Side area, boat-building platform.
- Exits: Breathing mud; Lookout (dusk) (one way in); Pair1 low
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Breathing mud
- Status: in game | Source: repo | Repo screen: `h2_breathing_mud_morning_01`
- Purpose: The breathing marsh, oddity.
- Exits: Floating hut; Boatyard
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Drowned interior
- Status: in game | Source: repo | Repo screen: `h2_drowned_interior_day_01`
- Purpose: Inside a flooded hut.
- Exits: Drowned lane (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Drowned lane
- Status: in game | Source: repo | Repo screen: `h2_drowned_lane_morning_01`
- Purpose: A flooded street.
- Exits: Split; Drowned rooftops; Drowned interior (one way in)
- Prototype image: none

#### Scene: Drowned market
- Status: prompted | Source: repo | Repo screen: `h2_drowned_market_day_01`
- Purpose: The raft market.
- Exits: Drowned rooftops; Drowned square (night)
- Prototype image: none

#### Scene: Drowned rooftops
- Status: prompted | Source: repo | Repo screen: `h2_drowned_rooftops_day_01`
- Purpose: The rooftop walkways, the only dry route.
- Exits: Drowned lane; Drowned market
- Prototype image: none

#### Scene: Drowned square (night)
- Status: in game | Source: repo | Repo screen: `h2_drowned_square_night_01`
- Purpose: What used to be the village square.
- Exits: Drowned market
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Entrance
- Status: prompted | Source: repo | Repo screen: `h2_entrance_morning_01`
- Purpose: Entering hub 2 from the flats.
- Exits: Split
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Floating hut
- Status: in game | Source: repo | Repo screen: `h2_floating_hut_day_01`
- Purpose: Oddity, a hut that came off its stilts.
- Exits: Rope walkways; Breathing mud; Tallest hut (night) (one way in)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Gate crossing
- Status: in game | Source: repo | Repo screen: `h2_gate_crossing_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Pip: Rough run: leaves by the left exit. Plays ph_h2_arrival.
- Exits: Rope walkways (one way out); Beached lane (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Halfway path
- Status: idea | Source: repo | Repo screen: `h2_halfway_path_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Listing houses
- Status: idea | Source: repo | Repo screen: `h2_listing_houses_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Lookout (dusk)
- Status: in game | Source: repo | Repo screen: `h2_lookout_dusk_01`
- Purpose: Lookout platform, smoke on the horizon.
- Exits: Boatyard (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Overview high
- Status: prompted | Source: repo | Repo screen: `h2_overview_high_day_01`
- Purpose: Map shot of the whole hub.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Pair1 low
- Status: in game | Source: repo | Repo screen: `h2_pair1_low_day_01`
- Purpose: Pair 1, low water.
- Exits: Boatyard; Pair2 low
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Pair2 low
- Status: in game | Source: repo | Repo screen: `h2_pair2_low_day_01`
- Purpose: Pair 2, low water.
- Exits: Pair1 low
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Restored (dusk)
- Status: in game | Source: repo | Repo screen: `h2_restored_dusk_01`
- Purpose: Restored village at dusk, leaving for hub 3.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Rope walkways
- Status: in game | Source: repo | Repo screen: `h2_rope_walkways_day_01`
- Purpose: Walkways between huts high up.
- Pip: Rough run: leaves by the left exit. Plays ph_h2q3_halfway.
- Exits: Tide bell (dusk); Floating hut; Sluice gate (night); Gate crossing (one way in)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Sluice gate main
- Status: prompted | Source: repo | Repo screen: `h2_sluice_gate_main_afternoon_01`
- Purpose: The main jammed gate.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Sluice gate (night)
- Status: in game | Source: repo | Repo screen: `h2_sluice_gate_night_01`
- Purpose: Jammed gate at night.
- Pip: Rough run: leaves by the left exit.
- Exits: Sluice gate side; Rope walkways
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Sluice gate side
- Status: in game | Source: repo | Repo screen: `h2_sluice_gate_side_morning_01`
- Purpose: A small side sluice, puzzle piece.
- Exits: Sluice gate (night)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Sluice gauge
- Status: prompted | Source: repo | Repo screen: `h2_sluice_gauge_day_01`
- Purpose: The water-level gauge board.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Sluice house
- Status: in game | Source: repo | Repo screen: `h2_sluice_house_day_01`
- Purpose: The sluice house, likely the hub's fix point.
- Exits: Split; Sluice interior
- Prototype image: none

#### Scene: Sluice interior
- Status: in game | Source: repo | Repo screen: `h2_sluice_interior_day_01`
- Purpose: Inside the sluice house.
- Exits: Sluice house
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Split (central)
- Status: in game | Source: repo | Repo screen: `h2_split_afternoon_01`
- Purpose: The divide, the hub's problem in one shot.
- Exits: Entrance; Drowned lane; Beached lane; Sluice house
- Prototype image: none

#### Scene: Tallest hut (night)
- Status: in game | Source: repo | Repo screen: `h2_tallest_hut_night_01`
- Purpose: Mystery, the hut nobody can reach.
- Exits: Floating hut (one way out)
- Gap: unreachable from the central scene
- Prototype image: none

#### Scene: Tide bell (dusk)
- Status: in game | Source: repo | Repo screen: `h2_tide_bell_dusk_01`
- Purpose: Landmark, the tide bell tower.
- Exits: Rope walkways
- Gap: unreachable from the central scene
- Prototype image: none

## Region: Hub 3 area

Hub 3: a garden village. Mechanic: growth. Finale: the light-hating fungus (story-all.md, pip_2_four_hubs). Region grouping is a guess.

Links to other regions: Hub 2 area, Lowmere area

### District: Garden village (Hub 3) [repo]

Hub 3: a garden village. Mechanic: growth. Finale: the light-hating fungus (story-all.md, pip_2_four_hubs).

Art run order:
1. Garden square (central square) [in game]
2. Wilted corner [in game]
3. Bean shed [in game]
4. Vine bridge [in game]
5. Greenhouse overgrown [idea]
6. Greenhouse interior [idea]
7. Show ground overhead [idea]
8. Garden village [prompted]
9. Show ground [idea]
10. Beanstalk low 01 [idea]
11. Shade garden [idea]
12. Marrow patch [idea]
13. Beanstalk high 01 [idea]
14. Vine ditch [idea]
15. Lid crown 01 [idea]
16. Sunflower square [idea]
17. Bean row [idea]
18. Lid closes [idea]
19. Sun through lid [idea]

#### Scene: Bean row
- Status: idea | Source: repo | Repo screen: `h3_bean_row_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Bean shed
- Status: in game | Source: repo | Repo screen: `h3_bean_shed_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: Vine bridge
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: Beanstalk high 01
- Status: idea | Source: repo | Repo screen: `h3_beanstalk_high_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Beanstalk low 01
- Status: idea | Source: repo | Repo screen: `h3_beanstalk_low_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Garden square (central)
- Status: in game | Source: repo | Repo screen: `h3_garden_square_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Pip: Rough run: leaves by the right exit. Plays ph_h3_arrival, ph_h3q3_marrow, ph_h3q5_sunflowers.
- Exits: Vine bridge; Wilted corner
- Prototype image: none

#### Scene: Garden village
- Status: prompted | Source: repo | Repo screen: `h3_garden_village_day_01`
- Purpose: Drafted by Claude from the record and the hub 3 beat.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Greenhouse interior
- Status: idea | Source: repo | Repo screen: `h3_greenhouse_interior_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Greenhouse overgrown
- Status: idea | Source: repo | Repo screen: `h3_greenhouse_overgrown_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Lid closes
- Status: idea | Source: repo | Repo screen: `h3_lid_closes_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Lid crown 01
- Status: idea | Source: repo | Repo screen: `h3_lid_crown_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Marrow patch
- Status: idea | Source: repo | Repo screen: `h3_marrow_patch_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Shade garden
- Status: idea | Source: repo | Repo screen: `h3_shade_garden_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Show ground
- Status: idea | Source: repo | Repo screen: `h3_show_ground_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Show ground overhead
- Status: idea | Source: repo | Repo screen: `h3_show_ground_overhead_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Sun through lid
- Status: idea | Source: repo | Repo screen: `h3_sun_through_lid_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Sunflower square
- Status: idea | Source: repo | Repo screen: `h3_sunflower_square_afternoon_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Vine bridge
- Status: in game | Source: repo | Repo screen: `h3_vine_bridge_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Pip: Rough run: leaves by the right exit. Plays ph_h3q1_vine_bridge.
- Exits: Garden square; Bean shed
- Prototype image: none

#### Scene: Vine ditch
- Status: idea | Source: repo | Repo screen: `h3_vine_ditch_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Wilted corner
- Status: in game | Source: repo | Repo screen: `h3_wilted_corner_day_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: Garden square
- Gap: dead end, only one exit
- Prototype image: none

## Region: Lowmere area

Hub 4: Lowmere, the final boss, the general; possibly just a boss fight a little further on, needing all three mechanics at once (story-all.md). Mostly night shots, no links written yet.

Links to other regions: Hub 3 area

### District: Lowmere (Hub 4) [repo]

Hub 4: Lowmere, the final boss, the general; possibly just a boss fight a little further on, needing all three mechanics at once (story-all.md). Mostly night shots, no links written yet.

Art run order:
1. Lowmere battle (night) (central square) [idea]
2. Lowmere overhead (night) [idea]
3. Lowmere fog (night) [idea]
4. Help arrives (night) [idea]
5. General waits (night) [idea]
6. General twitch (night) [idea]
7. General escapes (night) [idea]

#### Scene: General escapes (night)
- Status: idea | Source: repo | Repo screen: `h4_general_escapes_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: General twitch (night)
- Status: idea | Source: repo | Repo screen: `h4_general_twitch_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: General waits (night)
- Status: idea | Source: repo | Repo screen: `h4_general_waits_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Help arrives (night)
- Status: idea | Source: repo | Repo screen: `h4_help_arrives_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Lowmere battle (night) (central)
- Status: idea | Source: repo | Repo screen: `h4_lowmere_battle_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Prototype image: none

#### Scene: Lowmere fog (night)
- Status: idea | Source: repo | Repo screen: `h4_lowmere_fog_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

#### Scene: Lowmere overhead (night)
- Status: idea | Source: repo | Repo screen: `h4_lowmere_overhead_night_01`
- Purpose: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet.
- Exits: none yet
- Gap: no exits
- Prototype image: none

## Region: TEST: shape generation

TEST REGION, not part of the game plan. Dummy districts and scenes for trying Fill and the row/grid repeat, from plain to fringe. Safe to delete the whole region.

### District: Test A: plain [placeholder]

TEST. Ordinary scenes the premade props should handle.

Links to other districts: Test B: structured

Art run order:
1. Market square (test) (central square) [idea]
2. New scene 8 [idea]
3. Cottage yard (test) [idea]
4. New scene 3 [idea]
5. New scene 9 [idea]
6. New scene 7 [idea]
7. New scene 6 [idea]
8. New scene 5 [idea]
9. New scene 4 [idea]

#### Scene: Market square (test) (central)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A busy village market square: a fountain in the middle, six stalls in a ring, barrels and crates stacked by the stalls, a few trees and lamp posts around the edge.
- Pip: Walks between the stalls and talks to the sellers.
- Exits: Cottage yard (test); New scene 4; New scene 5; New scene 6; New scene 8; New scene 9
- Prototype image: none
- Notes: TEST scene A1, plain. Shape-generation stress test, not canon.

#### Scene: Cottage yard (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A small yard in front of a cottage: one house, a low fence along the front, a vegetable patch, a stump and a log, two trees.
- Pip: Wanders the yard, chats over the fence.
- Exits: Market square (test); New scene 3
- Prototype image: none
- Notes: TEST scene A2, plain. Shape-generation stress test, not canon.

#### Scene: New scene 3
- Status: idea | New, not in the repo yet
- Exits: Cottage yard (test)
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: New scene 4
- Status: idea | New, not in the repo yet
- Exits: Market square (test)
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: New scene 5
- Status: idea | New, not in the repo yet
- Exits: Market square (test)
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: New scene 6
- Status: idea | New, not in the repo yet
- Exits: Market square (test); New scene 7
- Prototype image: none

#### Scene: New scene 7
- Status: idea | New, not in the repo yet
- Exits: New scene 6
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: New scene 8
- Status: idea | New, not in the repo yet
- Exits: Market square (test)
- Gap: dead end, only one exit
- Prototype image: none

#### Scene: New scene 9
- Status: idea | New, not in the repo yet
- Exits: Market square (test)
- Gap: dead end, only one exit
- Prototype image: none

### District: Test B: structured [placeholder]

TEST. Scenes full of repeated parts: good for row and grid.

Links to other districts: Test A: plain, Test C: fringe

Art run order:
1. Stilt boardwalk (test) (central square) [idea]
2. Playground (test) [idea]
3. Orchard rows (test) [idea]
4. Crate warehouse (test) [idea]

#### Scene: Stilt boardwalk (test) (central)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A long wooden boardwalk standing on a grid of thin stilts above water, with a railing along both edges and a row of lamp posts. Twelve stilts along the length, two rows deep.
- Pip: Runs along the boardwalk, looks down between the planks.
- Exits: Playground (test)
- Prototype image: none
- Notes: TEST scene B1, structured. Shape-generation stress test, not canon.

#### Scene: Playground (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A village playground: three swings in a row on a frame, a tall slide with a ladder, a seesaw, a sandpit with a low wooden border and a roundabout.
- Pip: Plays on the swings, races down the slide.
- Exits: Stilt boardwalk (test); Orchard rows (test)
- Prototype image: none
- Notes: TEST scene B2, structured. Shape-generation stress test, not canon.

#### Scene: Orchard rows (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: An orchard planted in a strict grid, five rows of six trees, with a low stone wall around it and a ladder leaning on one tree.
- Pip: Weaves between the trunks, picks fruit.
- Exits: Playground (test); Crate warehouse (test)
- Prototype image: none
- Notes: TEST scene B3, structured. Shape-generation stress test, not canon.

#### Scene: Crate warehouse (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: The inside of a big warehouse: stacks of crates in a grid of aisles, tall shelves along the walls, pillars every four metres holding up the roof.
- Pip: Hides among the stacks.
- Exits: Orchard rows (test)
- Gap: dead end, only one exit
- Prototype image: none
- Notes: TEST scene B4, structured. Shape-generation stress test, not canon.

### District: Test C: fringe [placeholder]

TEST. Strange ideas that push past what blocks and cylinders express easily.

Links to other districts: Test B: structured

Art run order:
1. Floating islands (test) (central square) [idea]
2. Giant sleeping creature (test) [idea]
3. Town inside a hollow tree (test) [idea]
4. Upside-down rooms (test) [idea]
5. Impossible stairs (test) [idea]
6. Flooded library (test) [idea]
7. New scene 7 [idea]

#### Scene: Floating islands (test) (central)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A cluster of small rocky islands floating in the sky at different heights, each with a tree or hut on top, joined by rope bridges, with waterfalls pouring off the edges into nothing.
- Pip: Hops from island to island across the bridges.
- Exits: Giant sleeping creature (test)
- Prototype image: none
- Notes: TEST scene C1, fringe 4/5. Shape-generation stress test, not canon.

#### Scene: Giant sleeping creature (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: The whole scene is the body of a colossal sleeping animal seen as landscape: its back is a hill with fur-like grass, a ribcage forms arches, one huge ear rises like a cliff, and its slow breathing lifts the ground.
- Pip: Tiptoes up its back so as not to wake it.
- Exits: Floating islands (test); Town inside a hollow tree (test)
- Prototype image: none
- Notes: TEST scene C2, fringe 5/5. Shape-generation stress test, not canon.

#### Scene: Town inside a hollow tree (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A whole town built inside a giant hollow tree: three storeys of balconies and spiral stairs ringing the inside of the trunk, houses clinging to the walls, lanterns hanging from the branches above, light falling through a hole in the top.
- Pip: Climbs the spiral up past the houses.
- Exits: Giant sleeping creature (test); Upside-down rooms (test)
- Prototype image: none
- Notes: TEST scene C3, fringe 4/5. Shape-generation stress test, not canon.

#### Scene: Upside-down rooms (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A house where the rooms are hung from the ceiling: a table, chairs and a bed stuck to the underside of the floor above, and a chandelier standing up from the ground like a plant.
- Pip: Walks on the ceiling and finds the door.
- Exits: Town inside a hollow tree (test); Impossible stairs (test)
- Prototype image: none
- Notes: TEST scene C4, fringe 5/5. Shape-generation stress test, not canon.

#### Scene: Impossible stairs (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A courtyard of stairs that loop back on themselves: flights going up, sideways and down that join in a never-ending cycle, with small doors at odd angles and a figure on every landing.
- Pip: Climbs and ends up where he started.
- Exits: Upside-down rooms (test); Flooded library (test)
- Prototype image: none
- Notes: TEST scene C5, fringe 5/5. Shape-generation stress test, not canon.

#### Scene: Flooded library (test)
- Status: idea | Source: placeholder | New, not in the repo yet
- Purpose: A huge library with its floor under knee-deep water, bookshelves rising in tall rows like cliffs, books drifting on the surface and fish swimming between the shelves.
- Pip: Wades between the shelves and rides a floating desk.
- Exits: Impossible stairs (test); New scene 7
- Prototype image: none
- Notes: TEST scene C6, fringe 3/5. Shape-generation stress test, not canon.

#### Scene: New scene 7
- Status: idea | New, not in the repo yet
- Exits: Flooded library (test)
- Gap: dead end, only one exit
- Prototype image: none

## To do (scenes not yet in game)

- [ ] Market square (Market square) is idea: The busy central square of the market district
- [ ] Spoke 2 (unnamed) (Market square) is idea: Placeholder exit from the market square
- [ ] Spoke 3 (unnamed) (Market square) is idea: Placeholder exit from the market square
- [ ] Spoke 4 (unnamed) (Market square) is idea: Placeholder exit from the market square
- [ ] Spoke 5 (unnamed) (Market square) is idea: Placeholder exit from the market square
- [ ] Spoke 6 (unnamed) (Market square) is idea: Placeholder exit from the market square
- [ ] After smoke horizon (dawn) (Hub 1 village) is prompted: Hint 2 payoff, smoke trails heading off
- [ ] Barrow course (Hub 1 village) is prompted: Barrow race course layout
- [ ] Barrow finish loss (Hub 1 village) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Barrow finish win (Hub 1 village) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Barrow start (Hub 1 village) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Courtyard overhead (Hub 1 village) is prompted: Layout or map shot of the whole hub
- [ ] Gate (dusk) (Hub 1 village) is prompted: Through the arch, a first glimpse of the Organ
- [ ] Organ back in time (night) (Hub 1 village) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Organ close (Hub 1 village) is prompted: Close on the sleeping face, for the tiptoe quest or an intro beat
- [ ] Organ low (dusk) (Hub 1 village) is prompted: The sleeping giant, close to its scale
- [ ] Organ rears (night) (Hub 1 village) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Organ wrong tune (night) (Hub 1 village) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Squirrel tree (dusk) (Hub 1 village) is prompted: Looking up the squirrel tree at dusk
- [ ] Sq bunting tree (Hub 1 side quests) is prompted: Quest 3, the bunting stuck up a tree
- [ ] Sq tiptoe route (Hub 1 side quests) is prompted: Quest 5, the stealth route past the Organ
- [ ] Sq tiptoe route 2 (Hub 1 side quests) is prompted: Quest 5, the tense close pass
- [ ] Barge stuck (Stilt village (Hub 2)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Drowned market (Stilt village (Hub 2)) is prompted: The raft market
- [ ] Drowned rooftops (Stilt village (Hub 2)) is prompted: The rooftop walkways, the only dry route
- [ ] Entrance (Stilt village (Hub 2)) is prompted: Entering hub 2 from the flats
- [ ] Halfway path (Stilt village (Hub 2)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Listing houses (Stilt village (Hub 2)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Overview high (Stilt village (Hub 2)) is prompted: Map shot of the whole hub
- [ ] Sluice gate main (Stilt village (Hub 2)) is prompted: The main jammed gate
- [ ] Sluice gauge (Stilt village (Hub 2)) is prompted: The water-level gauge board
- [ ] Bean row (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Beanstalk high 01 (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Beanstalk low 01 (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Garden village (Garden village (Hub 3)) is prompted: Drafted by Claude from the record and the hub 3 beat
- [ ] Greenhouse interior (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Greenhouse overgrown (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Lid closes (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Lid crown 01 (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Marrow patch (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Shade garden (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Show ground (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Show ground overhead (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Sun through lid (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Sunflower square (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Vine ditch (Garden village (Hub 3)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] General escapes (night) (Lowmere (Hub 4)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] General twitch (night) (Lowmere (Hub 4)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] General waits (night) (Lowmere (Hub 4)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Help arrives (night) (Lowmere (Hub 4)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Lowmere battle (night) (Lowmere (Hub 4)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Lowmere fog (night) (Lowmere (Hub 4)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] Lowmere overhead (night) (Lowmere (Hub 4)) is idea: Listed in the shot list (docs/story/shots-pip-ff7
- [ ] The Reed-Basket Dump (Market square) is idea: A comic dead-end spoke off the Market square where a sagging heap of broken baskets, fish crates and cabbage husks hides small rewards
- [ ] Stilt Boardwalk Play Deck (Market square) is idea: A kids' playground built as a raised wooden deck over shallow marsh water, reached from Market lane
- [ ] Market square (test) (Test A: plain) is idea: A busy village market square: a fountain in the middle, six stalls in a ring, barrels and crates stacked by the stalls, a few trees and lamp posts around the edge
- [ ] Cottage yard (test) (Test A: plain) is idea: A small yard in front of a cottage: one house, a low fence along the front, a vegetable patch, a stump and a log, two trees
- [ ] Stilt boardwalk (test) (Test B: structured) is idea: A long wooden boardwalk standing on a grid of thin stilts above water, with a railing along both edges and a row of lamp posts
- [ ] Playground (test) (Test B: structured) is idea: A village playground: three swings in a row on a frame, a tall slide with a ladder, a seesaw, a sandpit with a low wooden border and a roundabout
- [ ] Orchard rows (test) (Test B: structured) is idea: An orchard planted in a strict grid, five rows of six trees, with a low stone wall around it and a ladder leaning on one tree
- [ ] Crate warehouse (test) (Test B: structured) is idea: The inside of a big warehouse: stacks of crates in a grid of aisles, tall shelves along the walls, pillars every four metres holding up the roof
- [ ] Floating islands (test) (Test C: fringe) is idea: A cluster of small rocky islands floating in the sky at different heights, each with a tree or hut on top, joined by rope bridges, with waterfalls pouring off the edges into nothing
- [ ] Giant sleeping creature (test) (Test C: fringe) is idea: The whole scene is the body of a colossal sleeping animal seen as landscape: its back is a hill with fur-like grass, a ribcage forms arches, one huge ear rises like a cliff, and its slow breathing lifts the ground
- [ ] Town inside a hollow tree (test) (Test C: fringe) is idea: A whole town built inside a giant hollow tree: three storeys of balconies and spiral stairs ringing the inside of the trunk, houses clinging to the walls, lanterns hanging from the branches above, light falling through a hole in the top
- [ ] Upside-down rooms (test) (Test C: fringe) is idea: A house where the rooms are hung from the ceiling: a table, chairs and a bed stuck to the underside of the floor above, and a chandelier standing up from the ground like a plant
- [ ] Impossible stairs (test) (Test C: fringe) is idea: A courtyard of stairs that loop back on themselves: flights going up, sideways and down that join in a never-ending cycle, with small doors at odd angles and a figure on every landing
- [ ] Flooded library (test) (Test C: fringe) is idea: A huge library with its floor under knee-deep water, bookshelves rising in tall rows like cliffs, books drifting on the surface and fish swimming between the shelves
- [ ] New scene 7 (Test C: fringe) is idea
- [ ] New scene 3 (Test A: plain) is idea
- [ ] New scene 4 (Test A: plain) is idea
- [ ] New scene 5 (Test A: plain) is idea
- [ ] New scene 6 (Test A: plain) is idea
- [ ] New scene 7 (Test A: plain) is idea
- [ ] New scene 8 (Test A: plain) is idea
- [ ] New scene 9 (Test A: plain) is idea

## Art run prompt stubs

Per district in art run order. Fill in style and depth-hold wording from docs/story/screen-prompts.md.

### Hub 1 village
1. **Barrow start**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
2. **Organ rears (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
3. **Barrow finish win**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
4. **Organ low (dusk)**: The sleeping giant, close to its scale. Pip: (to fill in) Exits lead to: none yet.
5. **Barrow finish loss**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
6. **Organ close**: Close on the sleeping face, for the tiptoe quest or an intro beat. Pip: (to fill in) Exits lead to: none yet.
7. **Barrow course**: Barrow race course layout. Pip: (to fill in) Exits lead to: none yet.
8. **Organ back in time (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
9. **Gate (dusk)**: Through the arch, a first glimpse of the Organ. Pip: (to fill in) Exits lead to: none yet.
10. **Squirrel tree (dusk)**: Looking up the squirrel tree at dusk. Pip: (to fill in) Exits lead to: none yet.
11. **Organ wrong tune (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
12. **Courtyard overhead**: Layout or map shot of the whole hub. Pip: (to fill in) Exits lead to: none yet.
13. **After smoke horizon (dawn)**: Hint 2 payoff, smoke trails heading off. Pip: (to fill in) Exits lead to: none yet.

### Market square
1. **Market square**: The busy central square of the market district. About six exits fan out from it to spoke scenes. Pip: (to fill in) Exits lead to: Market lane, Spoke 2 (unnamed), Spoke 3 (unnamed), Spoke 4 (unnamed), Spoke 5 (unnamed), Spoke 6 (unnamed).
2. **The Reed-Basket Dump**: A comic dead-end spoke off the Market square where a sagging heap of broken baskets, fish crates and cabbage husks hides small rewards. Proposal only; whether it stays a dead end is not yet settled. Pip: Pip creeps along the heap's shadowed side to find a glinting trinket behind a fish crate, or farts at the heap's base to scatter the flies and reveal a different hidden item. Running makes the flies buzz up and keeps the trinket hidden. Prompt idea: Modern Ghibli hand-painted game screen, fixed camera with raised 45 degree viewpoint, bright daylight. A sagging mound of broken reed baskets, fish crates and cabbage husks in the upper middle of a marsh village scene, a boggy puddle to one side, dragonflies in sunlit air, wide walkable muddy-green ground around the heap, exit path at the bottom edge, soft painterly detail. Exits lead to: Market lane.
3. **Stilt Boardwalk Play Deck**: A kids' playground built as a raised wooden deck over shallow marsh water, reached from Market lane. It is a lively, low-stakes spot in the Market square district with a small toy-rescue goal (proposed, not confirmed). Pip: Pip runs the rope bridges, creeps along the narrow rail gap, and farts to make the lily pads wobble. Pip talks to two or three kids, including one worried about a toy floating below, and can retrieve it via the lily-pad stepping path. Prompt idea: Hand-painted modern Ghibli style, fixed camera at a raised 45-degree downward angle, bright daylight. A raised wooden play deck over shallow marsh water, with a rope bridge leading to a small tower with a tube slide, a curving lily-pad stepping path, reeds around the edges, dragonflies, warm weathered wood and soft shadows. Wide walkable plank foreground suited to a chibi character, with an entrance at the bottom edge. Exits lead to: Market lane.
4. **Spoke 2 (unnamed)**: Placeholder exit from the market square. Needs a name and a purpose. Pip: (to fill in) Exits lead to: Market square.
5. **Spoke 3 (unnamed)**: Placeholder exit from the market square. Needs a name and a purpose. Pip: (to fill in) Exits lead to: Market square.
6. **Spoke 4 (unnamed)**: Placeholder exit from the market square. Needs a name and a purpose. Pip: (to fill in) Exits lead to: Market square.
7. **Spoke 5 (unnamed)**: Placeholder exit from the market square. Needs a name and a purpose. Pip: (to fill in) Exits lead to: Market square.
8. **Spoke 6 (unnamed)**: Placeholder exit from the market square. Needs a name and a purpose. Pip: (to fill in) Exits lead to: Market square.

### Hub 1 side quests
1. **Sq bunting tree**: Quest 3, the bunting stuck up a tree. Pip: (to fill in) Exits lead to: Sq bunting reeds.
2. **Sq tiptoe route**: Quest 5, the stealth route past the Organ. Pip: (to fill in) Exits lead to: none yet.
3. **Sq tiptoe route 2**: Quest 5, the tense close pass. Pip: (to fill in) Exits lead to: none yet.

### Stilt village (Hub 2)
1. **Sluice gate main**: The main jammed gate. Pip: (to fill in) Exits lead to: none yet.
2. **Entrance**: Entering hub 2 from the flats. Pip: (to fill in) Exits lead to: Split.
3. **Overview high**: Map shot of the whole hub. Pip: (to fill in) Exits lead to: none yet.
4. **Listing houses**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
5. **Halfway path**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
6. **Sluice gauge**: The water-level gauge board. Pip: (to fill in) Exits lead to: none yet.
7. **Barge stuck**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
8. **Drowned rooftops**: The rooftop walkways, the only dry route. Pip: (to fill in) Exits lead to: Drowned lane, Drowned market.
9. **Drowned market**: The raft market. Pip: (to fill in) Exits lead to: Drowned rooftops, Drowned square (night).

### Garden village (Hub 3)
1. **Greenhouse overgrown**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
2. **Greenhouse interior**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
3. **Show ground overhead**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
4. **Garden village**: Drafted by Claude from the record and the hub 3 beat. Pip: (to fill in) Exits lead to: none yet.
5. **Show ground**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
6. **Beanstalk low 01**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
7. **Shade garden**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
8. **Marrow patch**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
9. **Beanstalk high 01**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
10. **Vine ditch**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
11. **Lid crown 01**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
12. **Sunflower square**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
13. **Bean row**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
14. **Lid closes**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
15. **Sun through lid**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.

### Lowmere (Hub 4)
1. **Lowmere battle (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
2. **Lowmere overhead (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
3. **Lowmere fog (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
4. **Help arrives (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
5. **General waits (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
6. **General twitch (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.
7. **General escapes (night)**: Listed in the shot list (docs/story/shots-pip-ff7.md); no prompt written yet. Pip: (to fill in) Exits lead to: none yet.

### Test A: plain
1. **Market square (test)**: A busy village market square: a fountain in the middle, six stalls in a ring, barrels and crates stacked by the stalls, a few trees and lamp posts around the edge. Pip: Walks between the stalls and talks to the sellers. Exits lead to: Cottage yard (test), New scene 4, New scene 5, New scene 6, New scene 8, New scene 9.
2. **New scene 8**: (purpose to fill in) Pip: (to fill in) Exits lead to: Market square (test).
3. **Cottage yard (test)**: A small yard in front of a cottage: one house, a low fence along the front, a vegetable patch, a stump and a log, two trees. Pip: Wanders the yard, chats over the fence. Exits lead to: Market square (test), New scene 3.
4. **New scene 3**: (purpose to fill in) Pip: (to fill in) Exits lead to: Cottage yard (test).
5. **New scene 9**: (purpose to fill in) Pip: (to fill in) Exits lead to: Market square (test).
6. **New scene 7**: (purpose to fill in) Pip: (to fill in) Exits lead to: New scene 6.
7. **New scene 6**: (purpose to fill in) Pip: (to fill in) Exits lead to: Market square (test), New scene 7.
8. **New scene 5**: (purpose to fill in) Pip: (to fill in) Exits lead to: Market square (test).
9. **New scene 4**: (purpose to fill in) Pip: (to fill in) Exits lead to: Market square (test).

### Test B: structured
1. **Stilt boardwalk (test)**: A long wooden boardwalk standing on a grid of thin stilts above water, with a railing along both edges and a row of lamp posts. Twelve stilts along the length, two rows deep. Pip: Runs along the boardwalk, looks down between the planks. Exits lead to: Playground (test).
2. **Playground (test)**: A village playground: three swings in a row on a frame, a tall slide with a ladder, a seesaw, a sandpit with a low wooden border and a roundabout. Pip: Plays on the swings, races down the slide. Exits lead to: Stilt boardwalk (test), Orchard rows (test).
3. **Orchard rows (test)**: An orchard planted in a strict grid, five rows of six trees, with a low stone wall around it and a ladder leaning on one tree. Pip: Weaves between the trunks, picks fruit. Exits lead to: Playground (test), Crate warehouse (test).
4. **Crate warehouse (test)**: The inside of a big warehouse: stacks of crates in a grid of aisles, tall shelves along the walls, pillars every four metres holding up the roof. Pip: Hides among the stacks. Exits lead to: Orchard rows (test).

### Test C: fringe
1. **Floating islands (test)**: A cluster of small rocky islands floating in the sky at different heights, each with a tree or hut on top, joined by rope bridges, with waterfalls pouring off the edges into nothing. Pip: Hops from island to island across the bridges. Exits lead to: Giant sleeping creature (test).
2. **Giant sleeping creature (test)**: The whole scene is the body of a colossal sleeping animal seen as landscape: its back is a hill with fur-like grass, a ribcage forms arches, one huge ear rises like a cliff, and its slow breathing lifts the ground. Pip: Tiptoes up its back so as not to wake it. Exits lead to: Floating islands (test), Town inside a hollow tree (test).
3. **Town inside a hollow tree (test)**: A whole town built inside a giant hollow tree: three storeys of balconies and spiral stairs ringing the inside of the trunk, houses clinging to the walls, lanterns hanging from the branches above, light falling through a hole in the top. Pip: Climbs the spiral up past the houses. Exits lead to: Giant sleeping creature (test), Upside-down rooms (test).
4. **Upside-down rooms (test)**: A house where the rooms are hung from the ceiling: a table, chairs and a bed stuck to the underside of the floor above, and a chandelier standing up from the ground like a plant. Pip: Walks on the ceiling and finds the door. Exits lead to: Town inside a hollow tree (test), Impossible stairs (test).
5. **Impossible stairs (test)**: A courtyard of stairs that loop back on themselves: flights going up, sideways and down that join in a never-ending cycle, with small doors at odd angles and a figure on every landing. Pip: Climbs and ends up where he started. Exits lead to: Upside-down rooms (test), Flooded library (test).
6. **Flooded library (test)**: A huge library with its floor under knee-deep water, bookshelves rising in tall rows like cliffs, books drifting on the surface and fish swimming between the shelves. Pip: Wades between the shelves and rides a floating desk. Exits lead to: Impossible stairs (test), New scene 7.
7. **New scene 7**: (purpose to fill in) Pip: (to fill in) Exits lead to: Flooded library (test).
