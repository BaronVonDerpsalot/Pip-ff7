# Villager routines in a 3D square (THE-207, THE-210)

A villager comes out of a house, walks to a stall, chats with the keeper, ambles back and goes in. Code: `scripts/npc_routines.gd` (`NpcRoutines`), driven from `scripts/district_3d.gd`. Data: `lines/routines.txt`. Four hand-written routines in Market Square, plus day patterns (templates) that every other villager in every square and street gets (THE-210).

## Check it
`godot --headless --path . scenes/lantern_market_3d.tscn -- --routines` prints `PROBE RESULT PASS`: every routine runs 600 simulated seconds, no villager stuck or standing inside a building or prop, chats happen, far villagers freeze, story people hold still, and the per-tick cost is printed. Also run `-- --story` (quests unchanged). The whole region (every square and street, about 480 villagers, 600 simulated seconds, nobody stuck, a frame's cost with Pip in the busiest squares) is `godot --headless --path . scenes/wickwater_3d.tscn -- --routines`; it takes about 8 minutes.

## The file
- `== spots <square id>`: `name: x, z` in metres (x east, z south). Doors, benches, crossings. `stall_<n>` needs no entry: it is the spot in front of stall n (the builder knows it; stall numbers present in a square are printed by the probe, e.g. square A has 0, 1, 3, 5, 7).
- `== chat <id>`: lines `Name: text`. The first speaker is whoever walked up; lines show as bubbles over each head, 2.4 s apiece.
- `== routine <id>`: `square:`, `who:` (`stroller <slot>`, the slot is the villager's number in the square, or `npc <story id>`), optional `home:` (a spot; the villager starts indoors and fades in there), `delay: a-b` seconds before the first step, `loop: no`. Then `steps:` and one step per line.

Steps: `leave_house`, `walk_to <spot>`, `chat_with <stall_n | routine id> <chat id>`, `wait <s | a-b>`, `say "text"`, `stroll_home` (slow walk to home, then fades in at the door and out of the world), `enter_house`. The list loops. A chat with a routine id skips itself if that person is indoors or busy; one with a stall keeper walks up to the stall front. Stall keepers who carry a story id are never chat partners and never walk.

## Day patterns for everyone else (THE-210)
A `== template <id>` block is a routine nobody owns (`who: any`). Every villager in a square or on a street without a routine of their own gets one, picked by square and slot, so a run is repeatable. Eight patterns exist: idler, shopper, commuter, gossip, pacer, sitter, window_shopper, errand. Street villagers have the square id `st:<street id>` and work around where they stand.
- Spots that need no table, worked out fresh each time a step starts (a free point with a clear line from the walker, so nobody is sent into a pocket): `roam` (inside the square), `roam_far` (towards the edge), `near` (3 to 7 m away), `center`, `rim` (a gap in the ring of stalls), `stall_any` (a reachable stall front, else the middle).
- `home: rim` makes a villager arrive from, and slip away to, the street end of the square; `delay: a-b` spreads the arrivals.
- `chat_with near <chat>` talks to the nearest free villager within 8 m; `chat_with stall_any <chat>` to that stall's keeper. A chat id ending in `*` picks any chat starting with the rest (`gossip*`). `say "a|b|c"` picks one of the lines. Each villager walks at their own pace (0.85 to 1.15 times).
- Add a pattern by adding a block; add lines by adding `== chat gossip_5`.
- Story people, stall keepers and the placed story creatures are not given patterns; they keep the plain wander.

## Lines, groups and shops (THE-229)
Most villagers now wait in a line at a stall or shop, stand in a small knot, or gather round the middle of the square; only a few mill about (`lines/routines.txt`, patterns huddler, shopper, gatherer, commuter, gossip, sitter, errand, idler; `weight: n` makes a pattern n times as common).
- `queue`: walk to a stall or shop front (the busier line draws more people), join the back (QUEUE_MAX 5; a full line is skipped), shuffle forward as it moves, get served for 4 to 8 s with a bubble, leave. 45 s of waiting and they give up.
- `huddle <a-b>`: stand 1 m round a point with up to three others (the nearest group within 14 m, else a new one) for a-b seconds, facing the middle, with the odd murmur bubble. `gather <a-b>`: same, up to eight, in a loose ring round the square's middle.
- Lines and groups are in `NpcRoutines._queues` and `_groups`. A villager frozen far from Pip is taken out of both, so nobody holds up a line. Slots are only used where `free_at`; a line that cannot reach its slot gives up instead of tripping the watchdog.
- Shops: houses that use `assets/houses/wickwater/shop.glb` or `assets/town3d/shop.glb` get a frog keeper in the window (`SHOP_WINDOWS` in `district_3d.gd`: x, feet height, z, keeper height, in the model's frame at 6.5 m wide; found by eye with `scratch/villagers/shop_view.gd`). It is registered like a stallholder (`stall` 100 and up), so `queue` and `stall_any` treat a shop as a stall. The front spot is placed outside the house's blocker box. Add another window shop by adding its path and offsets. Houses in the kit (free houses) have no windows and no keeper.
- `scratch/villagers/shots.gd` runs the square's day and photographs a line, a group and shop windows (`--scaleshot --pipscale=` for the Pip size test).
- Probe additions (`--routines`): villagers were served, a group of three or more formed, crowd sound rises near villagers and is silent far away.
- (2026-12-21) The old probe step "carries on once Pip has gone" used Pip's own spot, which can be within 5 m of the crossing walker once the random day changes; it now moves Pip 12 m away.

## Jobs (THE-311)
- `work <any | job> <a-b>`: the villager looks round for something that wants doing within 15 m, walks to it and does it for a-b seconds with a tool in hand. Code: `scripts/npc_jobs.gd` (`NpcJobs`). Jobs: `sweep` (house fronts), `water` and `hoe` (bushes), `mend` (fence ends), `count` and `haul` (barrels, crates; a hauled crate is left beside a stall), `polish` (street lamps, duster on a pole), `fish` (ponds and lakes), `bench` (sits down, two to a bench). Nothing in reach: the step is skipped.
- What a thing is comes from its blocker's `word` (`district_3d.gd`, `market_square_3d.gd`); a bench or fence also says which way it faces in `front`. To make something new workable, tag its blocker, add it to `NpcJobs.AT`, then a tool in `_model` and a movement in `_work`. `KEEN` leans the choice by time of day.
- Tools are plain shapes moved in code, placed by the body's own shoulder height and arm length, and the hands follow (`scripts/npc_pose.gd`, over `KitHoldArms`), so one movement fits a mouse and a frog. Geese have no arms and never work.
- Whoever is served at a stall walks off with what it sells (`BOUGHT`) until their next line or front door.
- Somebody reacting to Pip or dancing for the clock puts the tool down beside them and picks it up after; somebody on a bench gets up. On a bench `pos` stays on the open ground in front and only the body moves over (`s["seat"]`), or the probe would call it standing in a prop.
- `scratch/react/jobs.tscn` photographs each job close to (`--only=fish,bench`), `scratch/react/jobs_check.tscn` checks a hello interrupts them. `scratch/react/mend_all.tscn` has one of each body mend the same fence and measures the mallet against their head and the post: where they stand depends on arm length, so check a new body there. Market Square has no bush, bench, fence or pond, so the first puts some there.

## What people say at stalls (THE-250)
- `== stall <kind>` in `lines/routines.txt`, with lines `way:` (walking up), `wait:` (in the line), `buy:` (being served) and `got:` (leaving). The kinds are the stalls' own (`berries`, `carver`, `cloth`, `pots`, `rope`), plus `any`, which everyone can also draw from and shops use.
- Nobody in a line says what somebody else in that line has said, and one person in it talks at a time (`_stall_say`). More lines: just add them.
- Keepers behind a counter are run by `scripts/stall_keepers.gd` (THE-249): they stand, and gesture when serving, chatting or near Pip.
- Anyone reacting to Pip has `reacting` in their entry and is left alone here (`hello.md`).

## What passers-by say
- `scripts/street_talk.gd` picks it, from `lines/street_talk.txt` (news for the chapter that is open, side-quest news, anytime lines), the villager's own bark set, and the crowd sets in `SHARED`. No line comes round again while a fresh one is left; a line up for under 0.9 s (Pip ran past) counts as unread, but stays away for two minutes, or the same half line greets him all down a street. Before this a stroller always opened with line one of their set, and the critic counted "Happy festival! Whatever it's for!" 14 times in five minutes.
- **Every line stands alone.** Pip hears one, picked at random, from a stranger. So it says who or what it's about, then makes one joke. A stranger who hears only that line can say who is talking about what. No lore (treaty clauses, tides, places he never visits), the Organ by name and as "it", and nothing that sounds like the second line of a longer talk. Copy the berry seller. A nod to Pip 1 is welcome from Pip and Firefly: Christine has played it. (the user, 2026-12-24)
- To add lines, just add them: `when:` takes the same checks as `lines/quests.txt`, `who:` is any, frog, squirrel, child or goose. Geese and children only say their own.
- Bark sets are kept by hand in `data/lantern_market/barks.json` (`extract_barks.py` is retired). A set can carry `folk` (who can say it), `when` (a list of checks) and `in` (square ids, such as `OC.c`). A passer-by whose set doesn't fit says something from the news, the anytime lines or `SHARED` instead. Stallholders always say their own.
- Whoever is talking keeps the floor by 0.7 m, so two people side by side don't swap at every step.

- `in:` on a set in `lines/street_talk.txt` ties it to a district (LM, OC, RR, BG, CH, SB): one passer-by in three there says one of its lines, and nobody does anywhere else (THE-330).

## Talking to somebody again (THE-330)
Christine goes back to everybody, so a named villager needs more than a hello and one line after it.
- `chats:` on an npc in `lines/story_3d.txt` lists the standing talks (`wk_gideon_again`) that small talk may follow. Once Pip has heard one of those, each new Talk plays the next of `<npc id>_1`, `<npc id>_2` ... from `lines/chats.txt`. After the last, the standing talk takes a turn and they go round again. To add one, write the next number there; nothing else needs touching.
- Never list a talk that reminds Pip what to do ("Three balls of blue, dear"): it must be there every time he asks. Nobody makes small talk in the murk chapter.
- A small talk is a whole joke, true at any point in the story, and hands out no job. It doesn't raise the small speech bubble, which is for the story's news.
- The named villagers also have a line for the murk (`wk_<name>_murk`) and one for after the finale (`wk_<name>_late`), as `case:` lines.
- Check: `only=talk_news` (order, and that every small talk belongs to somebody), and `scratch/react/chats.tscn`, which goes up to a few of them in the town and talks until they come round.
- What strangers answer to a hello is at the top of `scripts/npc_react.gd`.

## Chat on the road
- Pip and Firefly talk as they walk: `scripts/road_chat.gd` (hung on `FireflyCompanion`). Bubbles over their heads, no button, nothing stops. About 900 chats, each heard once in a game (flag `chat_<id>`): some four hours of wandering before one comes round again.
- **Add some:** write them in the file they belong to in `lines/road_chat/` (`places`, `things`, `doing`, `home`, `since`, `anytime`), or a new `.txt` there; every file in the folder is read. The format is at the top of `lines/road_chat.txt`. That file's own chats come first, in order, and hold the ones the game calls by name; the folder's are dealt at random. Two to five lines, 90 letters each. Never change an id that has shipped: saves hold it.
- **What makes a good one:** Pip takes something literally, Firefly answers drily, and one of them shows who they are. It must be true wherever and whenever it can come up. Voices: `docs/plans/voice-sheet.md`. Pip can't read, never sleeps and hates savoury food; her name is never said; Firefly never says "peach" (Pip corrects her aloud).
- What they notice, all optional and all written in the lines file: `at:` the square, `near:` things beside him, `light:` the time of day, `when:` how far the story has got (chapters, any story flag, a count such as `flag:stat_farts:100`, `met:<npc>`, `canon:<question>`), `home` for the friends at home. A follow-on asks for the first with `when: flag:chat_<id>`; the duck story and the I spy game in `anytime.txt` run that way. `{canon:age}` in a line is what she picked.
- `near:` words: a prop's `word` in the district data (`bench`, `bin`, `barrel`, `crate`, `bush`, `fence`, `rock`, `tree`, `oak`, `arch`, `sign`, `pillar`, `pond`, `stilt`, `lowwall`), a creature's folder (`ox`, `goat`, `goose`, `badger`, `rabbit`, `snail`, `beetle`, `donkey`, `bat`, `frog`, `squirrel`, `hedgehog`, `mistle`, `fennick`, `teeterlow`), and `fountain`, `cart`, `house`, `stall`, `lamp`, `lake`, `grass`, `door`, `puddle`, `high`, `still` (stood 4 s), `farted` (the last 14 s). `things_near` in `district_3d.gd` answers those. What he is up to comes from `RoadChat._doing`: `running` (6 s of it), `wet` (standing in water), `back` (in a square he left over 150 s ago), `spree` (three farts in 12 s). The smoke test fails a word that nothing in Wickwater is.
- **News:** a chat with a `when:` that has only just come true (a minigame played, a thing poked, a quest done, the hundredth fart) comes up within seconds of him being free, and for four minutes goes ahead of where he is. Nothing to call: set a flag in your feature, and write a chat that asks for it in `since.txt`. A loaded save has no news.
- Order (`RoadChat.pick`): `first`, a fart (at most one in 40 s), news, the square, what he is up to, something beside him (rare things before bushes and fences), then the story, home and the anytime ones by weighted chance. After one about a place or a thing the next is always about something else. Those may break the quiet early (8 s for a square, 11 s for a thing); otherwise it is 14 to 24 s, `GAP`. Turn that up if it is ever too much.
- When there is nothing new for here and now, an old one comes round every 45 to 75 s: never a story one or a follow-on, and never one of the last 40.
- In the murk chapter only chats with `ch:wk_murk` in their `when:` are used.
- It waits for passers-by to finish, passers-by wait for it, and any talk, race, carry, fight, minigame or interior cuts it off (`free_to_chat` in `district_3d.gd`). One that is cut before its last line comes round again, not sooner than 90 s.
- Check: `only=road_chat`; `tools/road_chat_probe/probe.tscn` wanders for four hours in half a minute and says when they first repeat themselves (`--say` prints every word); `town.tscn` beside it takes pictures in the village.

## Rules
- Pathing: straight at the spot, sidestepping blockers (fixed buildings and props) by 35 to 110 degrees, on the district's walk ground. Other villagers are ignored, so nobody blocks anybody. A watchdog puts a villager on the spot after 5 s without progress and counts it; the probe fails on any, so fix the spot, not the watchdog.
- Cost: only villagers within 34 m of Pip move; the rest stand frozen. Animations pause while standing (the walk clip is the only one the creatures have). `NpcRoutines.tier`: 2 all in range, 1 nearest four at 15 Hz, 0 off. The low-spec presets should set it; nothing sets it yet. Measured about 0.1 to 0.2 ms a tick headless with four moving (the probe's `COST` lines); judge real frame time with `--fps` on the PC.
- Story people (`story` id): the whole scene holds while a conversation, cutscene or interior is open, a story person faces Pip, and stands still when Pip is within 5 m so Talk finds them. Still, give a quest giver a short loop near their post. The Market Square stallholder has no routine.
- Indoors: the node is hidden, the blocker is moved away, barks are skipped. Doors fade by scaling; real transparency does not work on these materials in Compatibility.

## Adding routines to another square
1. In the builder's `_square_theme`, strollers already carry `slot` and `sq`; stalls carry `stall`. Anything else you want to bind needs `"node"`, `"blk"` (a blocker dict with `"mover": true`), `"sq"` and `"slot"` in its npc dict, and the node's shadow blob as meta `blob`.
2. Add `== spots <id>` with doors and benches. Pick spots on open ground, a metre or two from props.
3. Add routines and chats. Run `--routines` (add the square's spots to the probe if it is not Market Square).

## Gotchas
- (2026-12-20) The district binds villagers before the far squares' props exist. Spots are therefore picked when a step starts, a villager is moved to open ground when first in range (`_snap_start`), and a walker whose spot turns out blocked picks another (three tries, then the watchdog). Fixed blockers are flattened into arrays at each bind, only around Pip, and the district's walk ground is cached per quarter metre: that took the whole-region cost from about 5 ms to the Market Square's 0.3 ms a tick.
- (2026-12-20) A probe that reads the "bad start" or "stuck" counts must tick once first: snapping happens when a villager first comes into range.
- (2026-12-19) A new `class_name` needs one `--import` before a scene run sees it.
- (2026-12-19) The probe calls `_routines._bind()` itself: the district's own frame tick has already used up the half-second bind timer.
- (2026-12-19) Assigning a freed node to a typed variable errors; check `is_instance_valid` on the untyped dictionary value first (unloaded squares free their villagers).
- (2026-12-19) Not yet judged by eye: the scale fade at doors, the bubble size and how the walkers look walking (the clip is the creatures' one walk cycle).
- (2026-12-24) Frame cost: about half of a routines tick was `_ground_y` (50 to 70 us a call in software), asked for every villager every tick, standing or not. `_apply` now keeps the answer until the villager moves `GY_STEP`, and `_bind` forgets it. The next biggest was `free_at` walking every blocker within 54 m; it now asks only those reaching into its 4 m cell. Before adding anything per villager per tick, time it: wrap the call in `Time.get_ticks_usec()` and print the totals from the `--routines` cost loop.

## Markers and quality (THE-207)
- Each villager with a routine and out of doors carries a bobbing cyan diamond and a name tag (fixed screen size, shows through walls). Debug menu, "Mark routine villagers" on 3D districts, off by default (THE-240). Cyan so it isn't taken for the gold minigame rings or violet door beacons.
- The graphics preset caps routines: `Quality.routine_tier()` gives 1 on Low and Medium (nearest four, 15 Hz), 2 on High and Max.
- (2026-12-20, THE-218) Named villagers in Wickwater squares: place a creature in `tools/district3d/wickwater_hand.json` (`extra."<District>:<scene>".place`, `"story": "<id>"`, square-relative metres), run `python3 tools/district3d/layout.py tools/district3d/wickwater_hand.json` (it rewrites `data/districts/wickwater.json`, deterministic), add `== npc` in `lines/story_3d.txt`, lines in `lines/wickwater.txt`, and a routine with `who: npc <id>`, `home: rim` and dynamic spots (`near`, `roam`) in `lines/routines.txt`. `home: rim` is the plain house door: they walk out of the ring and back in. Organ Courtyard has three (Dorrit Sump, Wendle Brack, Tamsin Plume). `--story` grows by 5 PASS per villager. The `--routines` frame-cost check is noisy in software GL (same code gave 2.6 ms and 1.2 ms against the 1.5 ms limit; plain main gave 1.47): rerun once before blaming a change.
- (2026-12-20, THE-218) A named villager with `home: rim` starts hidden and walks about, so the `--story` probe cannot talk to them at their fixed post (Reed Row's first two failed with "nobody in range"). `_go_to_npc` in `scripts/wickwater_3d.gd` now follows the villager's live position (up to 90 s) until they stand next to Pip, who then holds them still.

