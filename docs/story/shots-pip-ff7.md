# Shot list: Pip 2

> **Note (2026-12-16): hubs are now regions.** The ladder is land > region > district > scene > shot (`docs/DECISIONS.md`, 2026-12-16). Where this file says "hub N" read "region N", and the roads between hubs are now 3D overworld. Ids and file names (`h1_`, `hub_2_…`, `…-hub-split.json`) keep the old word on purpose. Nothing else in this file was changed.

From Mike's Story Room, 8 Dec 2026. 264 to make, 0 already picked (left out). Held back below: 0 stale, 0 with Pip in shot, 44 states.

For the flow-assets skill: each numbered item is a name (use it as the image title), its kind (screen, character, item or cinematic) and what the image must hold. No style, medium or art direction here: the recipe's style block supplies all of that. Shot purpose is for the planning room to turn into a camera angle. Screens name the path's route (the edges it enters and leaves by) and where characters stand, so exits line up between screens. Pip may be in any cinematic (a cinematic allows him unless it’s unticked), never on a gameplay screen. Each item with Pip says so.

## Screens

### Opening flashback

1. fb_door_day_01
   kind: screen · shot: establishing · time: day
   Path route: None: an establishing still of the door, not a playable screen.
   Characters stand: not set yet
   Place: none yet
   Beats: Pip 2 opens on the game-show door and a "last time on PIP" recap (pip_2_opens_on_the_game_show_door_and_a_last_time_on_pip_rec)
   Contents: A single freestanding ornate door standing on its own in a green grassy meadow at the edge of a small village of cottages, daytime, clear sky. There is no wall or building around the door. The door frame is lined with rows of round light bulbs, all lit, with gold trim and red velvet panels on the door itself, like a game-show or casino entrance. The door is closed. Behind the door is just more meadow. Low green hills in the distance.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

2. fb_door_day_02
   kind: screen · shot: insert (close detail) · time: day
   Path route: None: an insert, a close detail of the door and its sign.
   Characters stand: not set yet
   Place: none yet
   Beats: Pip 2 opens on the game-show door and a "last time on PIP" recap (pip_2_opens_on_the_game_show_door_and_a_last_time_on_pip_rec)
   Contents: A single freestanding ornate door standing on its own in a green grassy meadow, daytime. No wall or building around it. The door frame is lined with rows of round lit light bulbs, gold trim and red velvet panels. Above the door frame is an arched sign in gold lettering that reads "GAME 2". The door is closed. Meadow grass and a few daisies at its base. Low green hills behind.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "GAME 2" (exact wording; painted in or overlaid is the planning room's call)

3. fb_jammed_day_02
   kind: screen · shot: insert (close detail) · time: day
   Path route: None: an insert, a close detail of the jammed door.
   Characters stand: not set yet
   Place: none yet
   Beats: Pip 2 opens on the game-show door and a "last time on PIP" recap (pip_2_opens_on_the_game_show_door_and_a_last_time_on_pip_rec)
   Contents: Close view of the handle and edge of an ornate door. Red velvet panel, gold trim, a column of round light bulbs down the frame with most of them dark and two flickering. The brass handle is bent downward and a thin line of white light leaks out around the door's edge. Daytime, grass at the bottom of the frame.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "close view", "bottom of the frame". Shot purpose sets the camera.

### The marsh before the village

4. m1_arrival_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Start screen, no way in: Pip arrives here. One path out, through the reeds at the top edge, centre.
   Characters stand: Pip appears in the middle of the soggy patch.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." (pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe)
   Contents: A small patch of soggy ground in a marsh, morning. Reeds stand on all sides, taller than a small child. Mist lies on the ground at knee height. Three small pools around the patch are perfectly still and reflect the reeds like glass. A narrow muddy path leads out of the patch between the reeds on the far side. Pale sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

5. m1_arrival_morning_02
   kind: screen · shot: reveal (scale) · time: morning
   Path route: None: a reveal still from Pip's height, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." (pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe)
   Contents: A marsh in the morning, seen from just above the mud. Reeds tower overhead on both sides of a narrow squelchy path. Mist at the bottom of the frame hides the mud. A still pool on the left reflects the reed tops and pale sky. The path disappears into mist ahead.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from", "bottom of the frame". Shot purpose sets the camera.

6. m1_first_puddle_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge from the arrival patch and leaves at the top edge toward the signpost. The only way on is through the puddle.
   Characters stand: Nobody fixed. If the beat's optional NPC is used, they stand at the far edge of the puddle, looking down at their own feet.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: The first puddle (the_first_puddle)
   Contents: A marsh path in the morning, mist at knee height, reeds taller than a small child on both sides. Across the middle of the path lies one wide puddle of soft wet mud under a thin skin of water, too wide to step round. The mud around its edges is smooth and unmarked. Still pools beyond the reeds.
   Must be visible: The puddle is the point of the screen. Footprints are made in-engine, not painted.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

7. m1_sign_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and leaves at the top edge; the path runs straight up past the leaning signpost.
   Characters stand: Nobody: the sign is the point of the screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." (pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe)
   Contents: A marsh path in the morning, mist at knee height. A crooked wooden signpost leans sideways among reeds beside the path. Its painted board reads "MONARCH'S WALLOW. Please wipe your feet. Ping pong tables are located in the slippery gulch". In front of the sign, half sunk in the mud, lies a small woven reed doormat. Still pools on either side.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "MONARCH'S WALLOW. Please wipe your feet. Ping pong tables are located in the slippery gulch" (exact wording; painted in or overlaid is the planning room's call)

8. m1_sign_morning_02
   kind: screen · shot: insert (close detail) · time: morning
   Path route: None: an insert, a close detail of the sign.
   Characters stand: not set yet
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." (pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe)
   Contents: Close view of a crooked wooden sign board on a post, leaning to one side among reeds, morning light, mist below. Hand-painted lettering on weathered planks reads "MONARCH'S WALLOW. Please wipe your feet. Ping pong tables are located in the slippery gulch". Moss on the top edge of the board, one nail sticking out.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "close view". Shot purpose sets the camera.
   Text on screen: "MONARCH'S WALLOW. Please wipe your feet. Ping pong tables are located in the slippery gulch" (exact wording; painted in or overlaid is the planning room's call)

9. m1_lilypad_pool_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom-left along the near bank, follows the bank, and leaves at the top-right corner.
   Characters stand: The frog on the big lily pad in the middle of the pool.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." (pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe)
   Contents: A wide still pool in a marsh, morning, surface as smooth as glass and reflecting the sky. One large lily pad floats near the middle, with smaller lily pads scattered around the edges. Tall reeds ring the pool. Mist at knee height on the banks. A muddy path runs along the near bank.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

10. m1_light_in_mist_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and leaves at the top edge into the mist.
   Characters stand: The pale light hovers partway along the path at head height.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." (pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe)
   Contents: A marsh path in the morning disappearing into thick mist. Reeds on both sides. Partway along the path, hovering at head height inside the mist, is a single small pale light. Still pools glint on either side of the path.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

11. m1_light_in_mist_morning_02
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and leaves at the top edge along the tussock trail.
   Characters stand: The pale light, far along the tussock trail.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Pip 2's first land is wet and strange: "Magical, mystical marshes. Novel music." (pip_2s_first_land_is_wet_and_strange_magical_mystical_marshe)
   Contents: A marsh in the morning, thick mist. A trail of firm tussocks leads across a shallow pool to the far bank. Far along the trail, in the mist, a single small pale light hovers at head height. Reeds on both banks. The water between the tussocks is still.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

12. m1_deeper_bog_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge; the plank path winds between the reed beds and leaves at the top edge.
   Characters stand: Nobody: a path screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: padding
   Contents: A marsh in the daytime, mist thinning. A path of grey wooden planks laid flat on the mud winds between reed beds, some planks tilted or half sunk. A fallen tree lies across a pool on the right with moss along its trunk. Still black-green water. A few cattails.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

13. m1_deeper_bog_day_02
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge and splits round the reed island: left over the footbridge, leaving by the left edge (to the slippery gulch); right over the stepping stones, leaving by the right edge (onward).
   Characters stand: Nobody: the bare post stands at the fork.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: padding
   Contents: A marsh in the daytime. A muddy path splits in two around a small island of reeds. The left branch leads to a short wooden footbridge over a channel. The right branch leads to a row of stepping stones across a pool. A leaning wooden post with no sign on it stands at the fork. Mist low on the water.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

14. m1_deeper_bog_day_03
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge, follows the path round the pool, and leaves at the top edge.
   Characters stand: Nobody: a path screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: padding
   Contents: A marsh in the daytime. A wide still pool with a path around its edge. Lily pads on the pool are arranged in five neat parallel rows, like lines on a page of music, with round water lilies dotted along the rows. Reeds behind. Thin mist.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

15. m1_slippery_gulch_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the right edge, down the single plank into the gully. A dead end: the way out is back up the plank.
   Characters stand: Nobody: an optional side screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: padding
   Contents: A narrow muddy gully in a marsh, daytime. The sides of the gully are wet, shiny mud. On the gully floor stand three full-size ping pong tables in a row: dark green tops with white edge lines and a white centre line, low nets stretched across the middle, folding metal legs. They are old and worn: paint chipped at the corners, one net sagging, rust on the legs, the legs sunk ankle-deep in mud. A layer of wet mud is smeared across every table top, with puddles standing on them. A single plank leads down into the gully.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

16. m1_slippery_gulch_day_02
   kind: screen · shot: reveal (scale) · time: day
   Path route: None: a reveal still across a table top, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: padding
   Contents: Looking across the top of an old ping pong table standing in a muddy marsh gully, daytime, from just above the table's surface. The dark green top has a white centre line and a worn white edge, chipped at the corner, slick with a thin layer of wet mud and a few standing puddles. The net in the middle sags. Two more muddy ping pong tables stand behind it in a row. Reeds line the top of the gully, mist above.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking across", "from just above". Shot purpose sets the camera.

17. m1_first_tub_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge along the near bank and leaves at the right edge; the stepping stones are a short detour out to the tub on the hummock.
   Characters stand: The tub on the hummock is part of the set: a pickup.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: The first tub (the_first_tub)
   Contents: A marsh in the daytime. A small mossy hummock rises out of a still pool. Sitting upright on top of the hummock is a round lidded ice cream tub, the lid knocked slightly askew, a little frost on its side. Reeds around the pool. A row of stepping stones leads out to the hummock from the near bank.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

18. m1_scattered_tubs_day_01
   kind: screen · shot: layout (map) · time: day
   Path route: None: a layout shot of the wider marsh. The plank path crossing it from bottom-left to top-right is the route through the area.
   Characters stand: not set yet
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: The first tub (the_first_tub)
   Contents: A wide stretch of marsh seen from high up, daytime. Reed beds, winding channels and pools. Round lidded ice cream tubs are scattered across it: some upright on hummocks, some tipped on their sides in the mud, some floating, one caught in the top of the reeds. A plank path crosses the scene diagonally.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from". Shot purpose sets the camera.

19. m1_frog_log_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the left edge and leaves at the top edge; the clearing opens round the log at the pool's edge.
   Characters stand: The frog drummer behind the log; Mistle hovering in the reeds nearby.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: The fairy and the frog (the_fairy_and_the_frog)
   Contents: A marsh clearing in the afternoon. At the edge of a still pool lies a big hollow log on its side, its top worn smooth and slightly dished from use. Small pale lights hover in the reeds around the clearing, evenly spaced. A muddy bank, cattails, lily pads on the pool.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

20. m1_frog_log_afternoon_03
   kind: screen · shot: reveal (scale) · time: afternoon
   Path route: None: a reveal still of the smoke drifting off, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: The fairy and the frog (the_fairy_and_the_frog)
   Contents: A marsh in the afternoon seen from low among the reeds. A big hollow log in the foreground at the edge of a pool. Above the reed tops, a small puff of purple smoke drifts away from the log in a thin trail, heading across the open marsh toward a flat horizon. The pale lights in the reeds are all steady and bright.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from", "in the foreground". Shot purpose sets the camera.

21. m1_camp_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the bottom edge onto the hummock and leaves at the top edge toward the hill. A rest stop.
   Characters stand: Pip sleeps in the reed-lined hollow at the foot of the tree.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Firefly comes down the hill (firefly_comes_down_the_hill)
   Contents: A dry grassy hummock in a marsh at night, under a leaning tree with low branches. A hollow at the base of the trunk is lined with dry reeds. Black pools around the hummock reflect stars. A few small pale lights hover far off in the reeds. A hill rises at the back edge of the marsh, its top dark against the sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

22. m1_camp_dawn_01
   kind: screen · shot: playable · time: dawn
   Path route: Enters at the bottom edge onto the hummock and leaves at the top edge toward the hill.
   Characters stand: Pip waking in the hollow at the foot of the tree.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Firefly comes down the hill (firefly_comes_down_the_hill)
   Contents: A dry grassy hummock in a marsh at dawn, under a leaning tree with low branches, a hollow lined with dry reeds at the base of its trunk. Mist on the pools. Behind the marsh a grassy hill rises with a narrow dirt path winding down its slope into the reeds. First light along the top of the hill.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

23. m1_hill_path_dawn_01
   kind: screen · shot: playable · time: dawn
   Path route: Enters at the bottom edge from the marsh; the path zigzags up the hill and leaves at the top edge.
   Characters stand: Firefly's seat: the flat rock with the dent, halfway up.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Firefly comes down the hill (firefly_comes_down_the_hill)
   Contents: A grassy hillside at dawn sloping down into a marsh. A narrow dirt path zigzags down the slope between gorse bushes and flat rocks, then becomes a plank path where the grass gives way to reeds and pools at the bottom. Mist sits on the marsh below. One flat rock halfway down has a dent worn in it like a seat.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

24. m1_hill_path_dawn_02
   kind: screen · shot: reveal (scale) · time: dawn
   Path route: None: a reveal still up the hill for Firefly's entrance, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Firefly comes down the hill (firefly_comes_down_the_hill)
   Contents: Looking up a grassy hill from the edge of a marsh at dawn. Reeds in the foreground. A narrow dirt path zigzags up the slope between gorse bushes and flat rocks to the top of the hill. The sky above the hilltop is pale and brightening. Mist lies across the bottom of the frame.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking up", "in the foreground", "bottom of the frame". Shot purpose sets the camera.

25. m1_reed_bridge_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge, runs straight across the pool along the reed walkway, and leaves at the top edge under the overhanging trees.
   Characters stand: Nobody fixed: a chase screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: "Squirrels! Run!" (squirrels_run), Catch the squirrel (catch_the_squirrel)
   Contents: A marsh in the daytime. A floating walkway made of thick bundles of reeds tied together with twine runs straight across a wide pool, sagging slightly in the middle. Tall reeds on both banks. Marsh trees with low twisting branches overhang the far end. Still water, lily pads along the walkway's edges.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

26. m1_reed_bridge_day_02
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge onto the round platform. Walkways leave by the left edge (to the tree with low branches) and the top edge (across the gap where a bundle drifted loose); the walkway on the right stops at a reed bank.
   Characters stand: Nobody fixed: a chase screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Catch the squirrel (catch_the_squirrel)
   Contents: A marsh in the daytime. Floating walkways made of tied reed bundles branch in three directions from a small round reed platform in the middle of a pool. One walkway leads to a tree with low branches, one to a reed bank, one away across the pool. One walkway has a gap where a bundle has drifted loose. Lily pads.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

27. m1_low_branches_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the right edge and winds along the low branches to leave at the left edge.
   Characters stand: Nobody fixed: a chase screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Catch the squirrel (catch_the_squirrel)
   Contents: A wooded part of a marsh in the daytime. Gnarled trees grow out of the water with thick low branches stretching horizontally just above the surface, their branches touching from tree to tree so they form a continuous winding path. Moss on top of the branches. Black water beneath. Reeds between the trunks.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

28. m1_treetop_post_day_01
   kind: screen · shot: playable · time: day
   Path route: Reached up the rope ladder at the bottom edge. A dead end for Pip; the rope lines run off left and right, the squirrels' route, not his.
   Characters stand: Nobody: the letterbox is the point of the screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Catch the squirrel (catch_the_squirrel)
   Contents: The upper branches of marsh trees in the daytime. Ropes are strung from tree to tree with small wooden message tubes hanging from them on hooks. A tiny wooden letterbox with a slot is nailed to one trunk, a little roof over it. A rope ladder hangs down toward the marsh. Marsh and reed beds visible far below between the leaves.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

29. m1_dark_stretch_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge; the plank path runs into the dark and leaves at the top edge.
   Characters stand: Nobody: Firefly lights the way.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Catch the squirrel (catch_the_squirrel)
   Contents: A marsh under a thick canopy of overgrown trees in the daytime. Almost no light reaches the ground. A narrow plank path runs between roots and black pools, only its first few planks visible, the rest disappearing into darkness. Hanging moss drapes from the branches. A single sliver of daylight hits the water far along the path.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

30. m1_dark_stretch_day_02
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge under the root arches and leaves at the top edge, where the tunnel opens onto daylight.
   Characters stand: Nobody: a path screen.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Catch the squirrel (catch_the_squirrel)
   Contents: A dense dark thicket in a marsh in the daytime, almost no light under the canopy. Huge arching tree roots rise out of black water and form low tunnels. A path of flat stepping stones runs under the arches. Hanging moss. The far end of the tunnel opens onto bright reeds in daylight.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

31. m1_cornered_stump_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge along the low branches. A dead end at the stump.
   Characters stand: The squirrel post-runner, cornered on top of the stump.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: Catch the squirrel (catch_the_squirrel)
   Contents: A marsh in the daytime. A path of low branches ends at a wide tree stump standing in a pool, its top flat and smooth like a table. Behind it a wall of thick reeds. A hollow in the side of the stump holds a small bundle of rolled papers tied with string. Lily pads around the stump.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

32. m1_toad_house_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the left edge along the bank; the path ends at the toad's door. The village in the distance can't be reached from here.
   Characters stand: The toad, if he answers, in his doorway by the sign.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: The toad who won't (the_toad_who_wont)
   Contents: A squat round house of mud and flat stones at the edge of a marsh, afternoon, half sunk into a grassy bank. The round windows are stuffed with moss. The shutters are nailed shut. A wooden sign hammered into the mud by the door reads "NO MUSIC. NO VISITORS. NO." In the far distance behind the house, across the reeds, strings of bunting and the tops of a village's thatched roofs.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "NO MUSIC. NO VISITORS. NO." (exact wording; painted in or overlaid is the planning room's call)

33. m1_toad_interior_day_01
   kind: screen · shot: playable · time: day
   Path route: An interior: enters through the door at the bottom edge, no other way out.
   Characters stand: The toad in the armchair facing the wall.
   Place: Monarch's Wallow (monarchs_wallow)
   Beats: The toad who won't (the_toad_who_wont)
   Contents: Inside a small round house with mud walls, daytime. The walls are padded all over with stuffed moss and old cushions nailed in place. One armchair facing the wall, a small table with a single cup on it, a woven rug. The round window is plugged with moss and only a thin line of light comes through. A row of extra cushions stacked by the door.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

### Hub 1

34. h1_approach_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge along the boardwalk and leaves through the reed arch at the top edge.
   Characters stand: Nobody fixed: a path screen.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A long raised boardwalk of grey planks on posts crossing open marsh toward a village on a clearing of dry land, afternoon. At the end of the boardwalk, where the planks meet solid ground, stands an arch woven from reeds, hung with strings of triangular cloth bunting. Beyond the arch, round thatched huts on dry grassy ground. Reeds and pools on both sides of the boardwalk. Mist low on the water.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

35. h1_approach_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge along the boardwalk and leaves through the reed arch at the top edge.
   Characters stand: Nobody fixed: the arrow sign is on a boardwalk post.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A long raised boardwalk of grey planks on posts crossing a marsh toward a village on a clearing of dry land, dusk. Small round lights hang from the boardwalk posts every few metres. A wooden arrow sign nailed to a post reads "FESTIVAL THIS WAY". At the far end, a reed arch hung with bunting where the boardwalk meets the grass, and behind it round thatched huts with lit windows.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "FESTIVAL THIS WAY" (exact wording; painted in or overlaid is the planning room's call)

36. h1_gate_dusk_01
   kind: screen · shot: reveal (scale) · time: dusk
   Path route: None: a reveal still through the arch, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: An entrance arch woven from thick reeds standing where a boardwalk meets dry grassy ground, dusk. Strings of triangular cloth bunting hang from it, and small round lights are tucked into the weave. Through the arch, a lane between round thatched huts leads to a wide open courtyard, and at the far end of the lane, lying in a very shallow pond, rises the curved back of a huge sleeping creature made of reeds and pale bones, with tall bone pipes standing up from it.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

37. h1_courtyard_day_01
   kind: screen · shot: playable · time: day
   Path route: The hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed.
   Characters stand: Villagers on the flagstones round the pond's edge, never in the water. The Organ lies in the pond as part of the set.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A village on a clearing of dry land in a marsh, daytime. A large open courtyard of packed earth and flat stones fills the centre, ringed by round thatched huts with walls of woven reed and mud. In the middle of the courtyard is a large pond of very shallow clear water, with water lilies and a low stone edge. Lying in the middle of the pond is a huge sleeping creature the size of a house, the shallow water only lapping around its belly and legs: made of tangled reeds and long pale hollow bones, with bone pipes of different lengths standing up from its back like the pipes of an organ, its large eyes closed. Strings of small hanging lanterns made from seed pods run between the huts.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

38. h1_courtyard_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: The hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed.
   Characters stand: Villagers on the flagstones round the pond's edge, never in the water. The Organ lies in the pond as part of the set.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A village courtyard of packed earth and flat stones on a clearing in a marsh, dusk, ringed by round thatched huts with lit windows. Strings of glowing seed-pod lanterns run between the huts. In the middle of the courtyard, a large pond of very shallow water with a low stone edge and water lilies. Lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature made of tangled reeds and pale hollow bones sleeps, bone pipes of different lengths standing up from its back like an organ, a faint wisp of breath coming from the top of one pipe.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

39. h1_courtyard_night_01
   kind: screen · shot: playable · time: night
   Path route: The hub screen. Lanes leave between the huts by all four edges; the path rings the pond, which can't be crossed.
   Characters stand: A few villagers out late by the pond's edge. The Organ lies in the pond as part of the set.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A village courtyard on a clearing in a marsh at night. All the seed-pod lanterns strung between the round thatched huts are lit, and their reflections lie on a large pond of very shallow water in the middle of the courtyard. Lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature of tangled reeds and pale hollow bones sleeps, its bone pipes standing up from its back like an organ, lantern light catching their tops. Stars above, mist at the edges of the clearing where the marsh begins.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

40. h1_courtyard_overhead_day_01
   kind: screen · shot: layout (map) · time: day
   Path route: None: a layout shot of the whole hub. The lanes leaving the courtyard like spokes are the routes out.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A round village on a clearing of dry land in a marsh, seen from high above in the daytime. A large open courtyard of packed earth and flat stones in the centre. A large pond of very shallow water fills the middle of the courtyard, and lying curled up in the middle of the pond, the water barely covering its legs, is a huge creature of reeds and pale bones with bone pipes standing up from its back. Round thatched huts ring the courtyard, with narrow lanes leading out between them like spokes. A big tree on one side, a bandstand on another. Boardwalks lead off from the clearing's edge across the open marsh.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.
   Camera words to leave out: "seen from". Shot purpose sets the camera.

41. h1_organ_low_dusk_01
   kind: screen · shot: reveal (scale) · time: dusk
   Path route: None: a reveal still of the sleeping Organ, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: Looking across a pond of very shallow water at dusk from just above the surface. Filling the middle of the frame, lying in the shallow water with it lapping around its belly and legs, a huge sleeping creature made of tangled reeds and long pale hollow bones, bone pipes of different heights standing up from its back like the pipes of an organ, one large eye closed, small water lilies floating around it. Behind it, round thatched huts with lit windows and strings of glowing seed-pod lanterns.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.
   Camera words to leave out: "looking across", "from just above", "middle of the frame". Shot purpose sets the camera.

42. h1_organ_close_day_01
   kind: screen · shot: insert (close detail) · time: day
   Path route: None: an insert, a close detail of the Organ's face.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: Close view of the head of a huge sleeping creature lying in the very shallow water of a pond, daytime. The head is made of woven reeds and pale bone, with one large closed eye, a long bone snout resting in the shallow water with ripples around it, reeds growing between the bones like hair. A dragonfly sits on the closed eyelid. A small stone-edged bank of the pond in the foreground.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.
   Camera words to leave out: "close view", "in the foreground". Shot purpose sets the camera.

43. h1_quiet_signs_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and leaves at the right edge along the flagstone path round the pond.
   Characters stand: Nobody fixed: the signs line the path.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: The low stone edge of a large pond of very shallow water in a village courtyard, daytime. Small hand-painted wooden signs on short posts stand along the edge every few metres, each reading "SHHH. ORGAN SLEEPING." Straw mats laid on the flagstones along the path as padding. In the pond behind the signs, the reed-and-bone flank of a huge sleeping creature lying in the shallow water. Round thatched huts across the courtyard.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.
   Text on screen: "SHHH. ORGAN SLEEPING." (exact wording; painted in or overlaid is the planning room's call)

44. h1_courtyard_north_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge from the pond side; leaves by the left and right edges along the curve of huts.
   Characters stand: Villagers at their round doors.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: The north side of a village courtyard of packed earth and flat stones on a clearing in a marsh, daytime. A curved row of round thatched huts with walls of woven reed and mud, round doors and flower boxes of marsh flowers under the windows. Seed-pod lanterns hang between them. Along the near side, the low stone edge of a pond of very shallow water with water lilies, and the tips of tall bone pipes from a creature lying in the pond.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

45. h1_courtyard_south_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the top edge from the pond and leaves through the gap between the huts at the bottom edge, onto the lane.
   Characters stand: Nobody fixed.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: The south side of a village courtyard on a clearing in a marsh, afternoon. Between two round thatched huts a wide gap opens onto a lane. Barrels and a coil of rope stacked against one hut's wall. A small rowing boat turned upside down on the flagstones beside the low stone edge of a pond of very shallow water. In the pond, the reedy tail of a huge sleeping creature trails in the shallow water.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

46. h1_lane_washing_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge and leaves at the top edge into the courtyard.
   Characters stand: Nobody fixed: a lane.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A narrow lane of packed earth between two rows of round thatched huts in a village on a clearing in a marsh, daytime. Washing lines strung across the lane overhead with small cloths and tiny jackets hanging on them. Flower pots on the doorsteps. At the end of the lane, a glimpse of a sunlit courtyard and the tall bone pipes of a creature lying in a pond.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

47. h1_lane_washing_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge and leaves at the top edge into the courtyard.
   Characters stand: Nobody fixed: a lane.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A narrow lane of packed earth between round thatched huts at dusk. Washing lines overhead with small cloths drying. Windows lit. A string of seed-pod lanterns glows along the eaves. At the end of the lane, a courtyard with a shallow pond reflecting the lights, and the dark outline of bone pipes standing up from a huge sleeping shape.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

48. h1_lane_barrels_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge and bends out of sight at the right edge.
   Characters stand: Nobody fixed: a back lane.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A crooked back lane behind a row of round thatched huts in a village on a clearing in a marsh, daytime. Rain barrels under the eaves, stacked clay pots, a wheelbarrow with a wonky wheel, fishing nets hung to dry on a fence. The lane bends out of sight. Over the hut roofs, the tops of tall pale bone pipes stick up from the courtyard beyond.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

49. h1_marsh_edge_boardwalk_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge along the bank; the boardwalk leaves from the top edge out across the marsh.
   Characters stand: Nobody fixed.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: The edge of a village on a clearing of dry land, daytime. The grass ends at a low bank and a plank boardwalk on posts carries on out across the marsh. A row of round thatched huts stands back from the bank. Crates, a rowing boat and fishing nets on the grass by the boardwalk's start. Reeds and pools beyond.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

50. h1_squirrel_tree_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge and loops round the ring of stones at the trunk's foot; a dead end on the ground.
   Characters stand: Squirrels in the trunk's doorways and on its balconies.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: An enormous old tree growing at the edge of a village courtyard on a clearing in a marsh, daytime. Its trunk has round doors and little windows cut into it at several heights, with rope ladders, small balconies and rope bridges linking them. Bunting strung between its branches. A ring of flat stones around the base of the trunk. Round thatched huts nearby.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

51. h1_squirrel_tree_dusk_01
   kind: screen · shot: reveal (scale) · time: dusk
   Path route: None: a reveal still up the trunk, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: Looking up the trunk of an enormous old tree at dusk. Round doors and small lit windows cut into the trunk at many heights, rope ladders and tiny balconies, rope bridges running out to other trees. Seed-pod lanterns hang from the branches. The sky above the branches is deep orange.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking up". Shot purpose sets the camera.

52. h1_frog_homes_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and leaves at the right edge along the flat-stone path behind the log homes.
   Characters stand: Frog folk on their lily-pad doorsteps.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: The marshy edge of a village clearing, daytime. A row of big hollow logs lies along the bank where the grass meets the water, with round doors cut into their ends and little chimneys poking out of the top. Each has a lily-pad doorstep floating in front. A path of flat stones runs behind them. Reeds and a pool.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

53. h1_fairy_nooks_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the left edge and leaves at the right edge along the stone path at the foot of the reed wall.
   Characters stand: Fairies at the doorways of the glowing alcoves.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A tall dense wall of reeds at the edge of a village clearing at dusk. Dozens of tiny alcoves are hollowed out of the reed wall at different heights, each with a miniature doorway, some with a soft glow inside. A path of flat stones runs along the foot of the wall.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

54. h1_bandstand_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge onto the flagstones; the bandstand is a dead end facing the pond.
   Characters stand: Fennick Glissade and the band on the bandstand.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village), Win the village over (win_the_village_over)
   Contents: A round open wooden bandstand on the edge of a village courtyard, daytime, raised on a low stone base with a pointed reed-thatch roof, facing a shallow pond. On its floor: a row of reed pipes on a stand, two drums made from hollow logs (one with its drum skin torn), a stringed instrument with one string missing, and a stack of chairs. Seed-pod lanterns hang from the roof edge.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

55. h1_market_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge from the courtyard and leaves at the top edge.
   Characters stand: Stallholders behind the stalls (generic).
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A wide lane of packed earth leading off a village courtyard on a clearing in a marsh, daytime, lined with small wooden stalls with reed awnings. Stalls hold baskets of berries, coils of rope, clay pots, folded cloth and small carved things. Bunting strung overhead between the round thatched huts behind the stalls. No ice cream on any stall.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

56. h1_back_jetty_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge from the village; the jetty runs out and stops at the top edge. A dead end: the marsh beyond is off limits.
   Characters stand: Nobody fixed.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: A wooden jetty at the back of a village on a clearing in a marsh, dusk, reaching out from the grassy bank into open marsh. The seed-pod lanterns along the jetty stop at its end. Beyond the last lantern the open marsh is dark, with low thick mist and a faint purple tint on the horizon. Behind the jetty, the lit village.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

57. h1_hut_interior_day_01
   kind: screen · shot: playable · time: day
   Path route: An interior: enters through the door at the bottom edge, no other way out.
   Characters stand: Whoever lives here, by the stove or the table.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: Inside a round thatched hut, daytime. Walls of woven reed and mud and a pointed thatched ceiling with beams. A round window looking out onto a courtyard. A small clay stove, a table with three stools, hammocks hung along one side, shelves of clay jars, a woven rug on a packed earth floor.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking out". Shot purpose sets the camera.

58. h1_hut_interior_night_01
   kind: screen · shot: playable · time: night
   Path route: An interior: enters through the door at the bottom edge, no other way out.
   Characters stand: Whoever lives here, by the stove or the table.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival village (the_festival_village)
   Contents: Inside a round thatched hut at night. A seed-pod lantern hangs from the ceiling beam. A clay stove with a small fire. Hammocks along one wall, a table with a cloth and two cups. Through a round window, a courtyard with lanterns and the dark outline of tall bone pipes. Shelves of jars and bundles of dried reeds.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

59. h1_festival_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: The festival hub. Lanes leave between the huts by all four edges; the path rings the roped-off pond.
   Characters stand: Visitors at the game stalls and along the rope barrier, the band on the bandstand, the squirrel committee (Nutley, Pellicott, Twitch) in the middle of it all.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival, where the dread starts (the_festival_where_the_dread_starts)
   Contents: A festival in a village courtyard on a clearing in a marsh, dusk. Bunting criss-crosses the courtyard on long strings from hut to hut. Small wooden game stalls with striped reed awnings stand around the courtyard. Seed-pod lanterns glow everywhere. A decorated bandstand on one side. In the middle, a large pond of very shallow water with a rope barrier around its stone edge, and lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature of reeds and pale bones sleeps with bone pipes standing up from its back, a garland of flowers draped carefully over one pipe.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

60. h1_festival_dusk_02
   kind: screen · shot: playable · time: dusk
   Path route: The festival hub from the other side: the path rings the pond, lanes leave at the left and right edges, the bandstand is across the pond at the top.
   Characters stand: The band on the bandstand; visitors at the stalls on both sides.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival, where the dread starts (the_festival_where_the_dread_starts)
   Contents: A festival in a village courtyard at dusk, seen across a pond of very shallow water toward a decorated bandstand. Lying in the shallow water between, the reedy back of a huge sleeping creature with bone pipes standing up from it. Paper streamers and bunting hang from the bandstand's thatched roof. Game stalls with striped awnings stand around the courtyard on either side. Seed-pod lanterns reflect on the water. A rope barrier runs around the pond's stone edge.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

61. h1_festival_night_01
   kind: screen · shot: playable · time: night
   Path route: The festival hub. Lanes leave between the huts by all four edges; the path rings the pond.
   Characters stand: Visitors at the lit stalls and round the pond; the band on the bandstand.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival, where the dread starts (the_festival_where_the_dread_starts)
   Contents: A festival in a village courtyard on a clearing in a marsh at night. Hundreds of seed-pod lanterns on lines strung over a large pond of very shallow water. Lying in the middle of the pond, the water only lapping around its belly and legs, a huge creature of reeds and pale bones sleeps, lantern light on its bone pipes. Game stalls around the courtyard with their awnings lit from inside. The bandstand is decorated with streamers. Stars overhead.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

62. h1_festival_games_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the left edge and leaves at the right edge along the row of stalls.
   Characters stand: A stallholder behind each stall; players in front.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival, where the dread starts (the_festival_where_the_dread_starts)
   Contents: A row of festival game stalls on the flagstones of a village courtyard at dusk. One stall has a line of lily pads floating in a shallow trough with numbers painted on them. One stall has a ring-toss game with upright reeds as targets. One has a stack of hollow nut shells to knock down with a ball. Prize shelves with small carved frogs and cloth bunting. Lanterns overhead.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

63. h1_festival_gate_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge from the festival and leaves through the arch onto the boardwalk at the top edge.
   Characters stand: The first swirl-eyed visitors coming in off the boardwalk.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The festival, where the dread starts (the_festival_where_the_dread_starts)
   Contents: The entrance arch of woven reeds at the edge of a village clearing at dusk, where a boardwalk from the marsh meets the grass, hung with festival bunting and small lights. Inside the arch, the lit festival. Outside the arch, the boardwalk leads away across the marsh into low mist that has a faint purple tint. Two of the lights on the arch are dim. A few muddy footprints lead off the boardwalk onto the grass.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

64. h1_barrow_course_afternoon_01
   kind: screen · shot: layout (map) · time: afternoon
   Path route: None: a layout shot of the race course. The loop round the village is the route.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Festival barrow race (festival_barrow_race)
   Contents: A race course seen from high above, afternoon, running in a loop around the outside of a round village on a clearing in a marsh. The track is made of planks and packed mud, with wooden ramps over two narrow channels, a puddle section and a tight bend around a big tree. A start and finish line of painted planks with bunting on two poles. Little wooden stands for spectators along one side.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from". Shot purpose sets the camera.

65. h1_sq_reed_bed_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge from the grass; the trampled path leads into the reeds and stops at the tall green clump.
   Characters stand: Nobody: the stool and cut reeds are by the path.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: A dense reed bed at the edge of a village clearing in a marsh, daytime. One clump of reeds in the middle stands taller and greener than the rest, with thick hollow stems. A narrow trampled path leads into the reeds from the grass. A small wooden stool and a bundle of already-cut dry reeds tied with twine by the path.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

66. h1_sq_squirrel_nest_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters along the rope bridge at the left edge; a dead end at the nest.
   Characters stand: Nobody: the string is the point of the screen.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: High in the branches of a big tree in a marsh, daytime. A large round squirrel nest of twigs and moss sits in a fork of the branches, with a long shiny instrument string woven through it in loops, one end dangling down. A rope bridge leads to the nest from another branch. Thatched village roofs and a courtyard far below.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

67. h1_sq_drying_frames_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and leaves at the right edge along the grass in front of the frames.
   Characters stand: Nobody fixed.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: A sunny patch of grass at the edge of a village clearing in a marsh, daytime. Wooden frames stand in a row, each with a giant round lily leaf stretched tight and drying across it like a drum skin. Pegs around the edge of each frame. A bucket of water and a coil of twine on the grass. Reeds and open pools behind.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

68. h1_sq_tadpole_reeds_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge; the mud paths wind between the pools and leave at the left, top and right edges.
   Characters stand: One tadpole hiding in a pool.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: A maze of shallow clear pools divided by narrow banks of reeds at the edge of a village clearing in a marsh, daytime. Lily pads, water weed, smooth pebbles on the pool floors. Narrow mud paths wind between the pools. The reeds are tall enough to hide what is in the next pool.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

69. h1_sq_tadpole_reeds_day_02
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge; a dead end at the pool.
   Characters stand: A tadpole in the upturned clay pot.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: A shallow pool among reeds in a marsh, daytime. A half-sunk upturned clay pot lies on the pool floor with an opening facing out. Lily pads overhead cast round shadows on the water. A fallen reed bundle makes a little bridge across one corner. Reeds all around.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

70. h1_sq_tadpole_reeds_day_03
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge over the plank; a dead end where the reeds close over the channel.
   Characters stand: A tadpole by the water lily at the far end.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: A narrow channel of shallow water in a marsh, daytime, overhung by low reeds on both sides so it forms a green tunnel. The water is clear, with stones and roots on the bottom. A round water lily floats near the far end. A plank laid across the channel at the near end.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

71. h1_sq_bunting_tree_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge along the stepping stones; a dead end at the tree.
   Characters stand: Mr Teeterlow, if he comes, stays at the bottom of the stepping stones.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: A lone tall thin tree standing on a hummock in an open marsh, daytime. A long piece of triangular cloth bunting is tangled in its top branches, well out of reach, fluttering. The trunk is smooth with no low branches. Pools and reeds around the hummock. A stepping-stone path leads to it.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

72. h1_sq_bunting_reeds_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge; the plank path winds up to the top edge past the snagged bunting.
   Characters stand: Nobody fixed.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: An open marsh in the daytime. Short pieces of triangular cloth bunting are snagged across the reeds, one on a cattail, one floating on a lily pad, one draped over a leaning wooden post in the middle of a pool. A plank path winds between them.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

73. h1_sq_tiptoe_route_day_01
   kind: screen · shot: layout (map) · time: day
   Path route: None: a layout shot of the stealth route. The flagstone path round the pond, from the pot stall to the bandstand, is the route.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: A village courtyard of flat stones seen from high above, daytime. A large pond of very shallow water fills the middle, and lying in the middle of the pond, the water barely covering its legs, a huge creature of reeds and pale bones sleeps, bone pipes standing up from its back. A path of flagstones runs around the pond's low stone edge. Some flagstones along the path are loose and tilted, with a few scattered pebbles and dry twigs between them. A stall stacked with clay pots and a wooden crate at one end of the path, a bandstand at the other.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.
   Camera words to leave out: "seen from". Shot purpose sets the camera.

74. h1_sq_tiptoe_route_day_02
   kind: screen · shot: reveal (scale) · time: day
   Path route: None: a reveal still of the close pass, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: Win the village over (win_the_village_over)
   Contents: Looking along a flagstone path at the stone edge of a pond of very shallow water, daytime, from just above the ground. Some flagstones ahead are loose and tilted, with dry twigs across them. Right beside the path, filling the side of the frame, lies the huge sleeping flank of a creature made of reeds and pale bones, lying in the shallow water with ripples around it, one bone pipe arching high overhead. Small "SHHH" signs on posts along the path.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.
   Camera words to leave out: "looking along", "from just above", "side of the frame". Shot purpose sets the camera.
   Text on screen: "SHHH" (exact wording; painted in or overlaid is the planning room's call)

75. h1_hyp_courtyard_night_02
   kind: screen · shot: reveal (scale) · time: night
   Path route: None: a reveal still up at the hypnotised Organ, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The murk push (hub 1 finale) (the_murk_push_pip_2_climax)
   Contents: Looking up from the stone edge of a very shallow pond at night. Towering above, a huge creature of tangled reeds and pale hollow bones stands on its legs in the shallow water, purple mist pouring from the tops of its tall bone pipes into the dark sky. Its two large eyes have purple spiral swirls. The water at the bottom of the frame reflects the purple light. The outlines of dark thatched huts and unlit lanterns behind.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.
   Camera words to leave out: "looking up", "towering", "bottom of the frame". Shot purpose sets the camera.

76. h1_hyp_pond_edge_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the left edge and leaves at the right edge along the flagstone path round the pond.
   Characters stand: Murk creatures in the sludge puddles on the flagstones.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The murk push (hub 1 finale) (the_murk_push_pip_2_climax)
   Contents: The flagstone edge of a shallow pond in a village courtyard at night. The lanterns on posts along the edge are dark. Puddles of purple-black sludge lie across the flagstones and trail into the water. The "SHHH. ORGAN SLEEPING." signs lean crooked or lie face down. Faint purple light from the pond and from the mist overhead.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "SHHH. ORGAN SLEEPING." (exact wording; painted in or overlaid is the planning room's call)

77. h1_hyp_village_edge_night_01
   kind: screen · shot: playable · time: night
   Path route: Same as h1_back_jetty_dusk_01: enters at the bottom edge from the village; the jetty runs out to the top edge, where the murk is coming in.
   Characters stand: Murk creatures coming up over the end of the jetty.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The murk push (hub 1 finale) (the_murk_push_pip_2_climax)
   Contents: A wooden jetty at the back of a village on a clearing in a marsh at night. A tide of purple-black sludge with lumpy shapes in it is pouring up out of the marsh, over the end of the jetty and onto the grassy bank toward the huts. The lanterns along the jetty have gone out from the far end inward; only the nearest two still glow, dimly.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

78. h1_after_smoke_horizon_dawn_01
   kind: screen · shot: reveal (scale) · time: dawn
   Path route: None: a reveal still of the smoke trails, not a playable screen.
   Characters stand: not set yet
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The murk push (hub 1 finale) (the_murk_push_pip_2_climax), Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Looking out over an open marsh at dawn from the end of a village jetty. Several thin trails of purple smoke drift across the sky above the reeds from different directions, all heading the same way, toward one point on the flat horizon. The marsh below is still, with mist on the pools.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking out". Shot purpose sets the camera.

79. h1_exit_boardwalk_dawn_01
   kind: screen · shot: playable · time: dawn
   Path route: Enters at the bottom edge from the village and leaves along the boardwalk at the top edge.
   Characters stand: Nobody: the blank signpost stands at the boardwalk's start.
   Place: Monarch's Wallow village (monarchs_wallow_village)
   Beats: The murk push (hub 1 finale) (the_murk_push_pip_2_climax), Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A long plank boardwalk leading away from the grassy edge of a village clearing at dawn, out across open marsh toward the horizon. A wooden signpost at the start of the boardwalk with one blank arm pointing out along it. Behind, the village's thatched roofs and a few lanterns. Ahead, reeds, pools and low mist.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

### Road: hub 1 to hub 2

80. r12_leave_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge from the village and leaves along the boardwalk at the top edge.
   Characters stand: Nobody fixed: a path screen.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A long plank boardwalk on posts crossing open marsh, morning. Far behind, a small village of round thatched huts on a dry clearing, with the tall pale tips of bone pipes just visible over its roofs. Ahead, the boardwalk runs on into reeds and pools with low mist. A single seed-pod lantern hangs from the last post nearest the village; the posts beyond have none.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine. The Bog Organ is the exception: it is part of the set.

81. r12_leave_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge and leaves at the top edge along the boardwalk, past the sludge.
   Characters stand: Murk creatures by the sludge puddle.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A plank boardwalk on posts crossing open marsh, midday. The planks are dry and grey. Halfway along, a puddle of purple-black sludge lies across two planks and drips between them into the water. A few reeds beside it are wilted and grey. Open pools and reeds on both sides, a flat horizon.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

82. r12_fork_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge onto the island. Three routes leave: the stone causeway by the left edge, the mud path into the wood by the top edge, the lily pads by the right edge.
   Characters stand: Nobody: the signpost stands in the middle of the island.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A small dry island of grass in a marsh, morning, where three paths split. To the left, a wide raised path of old flat stones runs off across open marsh. Straight ahead, a narrow mud path leads into a wood of trees standing in water. To the right, a line of huge lily pads big enough to stand on leads out across open shallow water. In the middle of the island stands a crooked wooden signpost with three arms, reading "THIS WAY", "THAT WAY" and "NOT THAT WAY".
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "THIS WAY / THAT WAY / NOT THAT WAY" (exact wording; painted in or overlaid is the planning room's call)

83. r12_fork_overhead_day_01
   kind: screen · shot: layout (map) · time: day
   Path route: None: a layout shot of the three routes, from the island at the bottom to the mud flats at the top.
   Characters stand: not set yet
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A marsh seen from high above in the daytime. A small grassy island in the lower middle of the frame with a signpost on it. From the island, three routes lead away toward the top of the frame: on the left a long raised stone causeway across open marsh, in the middle a dense wood of trees standing in water, on the right a wide stretch of open shallow water dotted with lines of giant lily pads. At the top of the frame all three meet at a wide flat of mud and channels.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from", "middle of the frame", "top of the frame". Shot purpose sets the camera.

84. r12_a_causeway_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Route A, first screen: enters at the right edge from the fork and turns to leave along the causeway at the top edge.
   Characters stand: Nobody fixed: a path screen.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A wide raised path of old flat stones running straight across open marsh, morning. The stones are worn smooth and moss grows in the cracks between them. Every so often a short square stone post stands at the path's edge with a notch carved in its top. Reeds and still pools on both sides. Low mist on the water. Flat horizon.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

85. r12_a_causeway_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge, crosses the collapsed section on the planks, and leaves at the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A raised path of old flat stones across a marsh, midday. Ahead, a section of the path has collapsed into the water, leaving a gap of dark water between two broken edges. Three long planks have been laid across the gap side by side, one of them cracked. Fallen stones lie under the water on either side. Reeds, pools, open sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

86. r12_a_causeway_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge and leaves at the top edge along the causeway, through the sludge.
   Characters stand: Murk creatures in the sludge across the path (a fight screen).
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A raised path of old flat stones across a marsh, afternoon. Several puddles of purple-black sludge lie across the stones, one of them large enough to cover the whole width of the path. One of the short square stone posts at the path's edge has toppled over into the reeds. The reeds nearest the sludge are wilted and grey. Pools on both sides.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

87. r12_a_tower_stump_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge and leaves at the top edge along the causeway, past the ruined tower; its doorway is a side room.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A raised path of old flat stones passing a ruined round stone tower at dusk. Only the bottom of the tower is left, about two storeys high, with no roof. An arched doorway faces the path and a small niche is cut into the wall beside it with a stub of candle in it. Ivy and reeds grow up the stones. Open marsh all around.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

88. r12_a_boulder_door_afternoon_01
   kind: screen · shot: playable · time: afternoon · planted mystery
   Path route: Enters at the bottom edge and bends round the boulder to leave at the top edge.
   Characters stand: Nobody: the door in the boulder stays shut.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A raised path of old flat stones bending around a huge round grey boulder in a marsh, afternoon. In the side of the boulder is a small round wooden door with a brass knocker and a doormat in front of it. A tiny window with a curtain sits above the door. No chimney, no path to it other than the causeway. Reeds and pools around the boulder's base.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

89. r12_a_causeway_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the bottom edge and leaves at the top edge along the causeway.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A wide raised path of old flat stones running across open marsh at night. Short square stone posts along its edge. Several thin trails of purple smoke drift across the starry sky above, all heading the same way toward one point on the horizon. Black pools on either side reflect the stars and the purple trails.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

90. r12_b_wood_edge_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Route B, first screen: enters at the bottom edge from the fork and leaves into the wood at the top edge along the root walkway.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: The edge of a wood standing in water, morning. Open marsh in the foreground gives way to tall trees with grey trunks rising straight out of still dark water. A narrow mud path leads in between the first trunks and then becomes a walkway of tree roots. Hanging moss drapes from the lower branches. Inside the wood, it gets darker quickly.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "in the foreground". Shot purpose sets the camera.

91. r12_b_root_bridges_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge and winds along the root arches to leave at the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Inside a wood of trees standing in still dark water, midday. Thick tree roots arch out of the water and join up from trunk to trunk, forming a winding walkway just above the surface. A few shafts of daylight come down through the canopy onto the water. Hanging moss. A fallen branch lies across one of the root arches.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

92. r12_b_dark_hollow_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge; the root walkway runs into the dark and leaves at the top edge.
   Characters stand: Nobody: Firefly lights the way. The eyes between the trunks belong to the dark.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Deep inside a wood of trees standing in water, daytime. The canopy is closed overhead and almost no light reaches the ground. Only the nearest roots of a winding root walkway are visible; beyond them the walkway disappears into darkness. A few drops of water glint on the hanging moss. Small pairs of pale eyes reflect from between the trunks in the dark.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

93. r12_b_sock_trees_afternoon_01
   kind: screen · shot: playable · time: afternoon · planted mystery
   Path route: Enters at the bottom edge and winds between the dead trees to the top edge.
   Characters stand: Nobody: the socks are the point of the screen.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A part of a wood where the trees standing in the water are all dead, grey and leafless, afternoon. From one low branch of every tree hangs a single sock, each one different: striped, spotted, long, short, one with a hole in the toe. No pairs. A root walkway winds between the trees. Still dark water, a little mist.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

94. r12_b_giant_trunk_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge and crosses the fallen trunk over the sludge to leave at the top edge.
   Characters stand: Murk creatures in the sludge below the trunk.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Inside a wood standing in water at dusk. An enormous fallen tree trunk lies across a wide channel as a bridge, its bark peeling and moss along its top. The water in the channel beneath is covered in purple-black sludge, with bubbles rising through it. Root walkways lead up to each end of the trunk. Hanging moss, last orange light through the branches.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

95. r12_b_wood_exit_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and drops off the root walkway onto the mud flats at the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: The far edge of a wood of trees standing in water, morning. The trees thin out and the root walkway drops down onto a wide flat of wet mud crossed by shallow channels. Beyond the trees, open sky and a flat horizon. Water marks on the last trunks show bands of wet and dry bark well above head height.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

96. r12_c_lily_flats_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Route C, first screen: enters at the left edge from the fork and winds across the lily pads to the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A wide stretch of open shallow water, morning, clear enough to see the mud on the bottom. Huge lily pads, each big enough to stand on, float in a winding line across the water as a path. A few clumps of reeds stand on their own here and there. Low mist on the water. A flat horizon.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

97. r12_c_lily_gap_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge and crosses the pads to the top edge; the drifted gaps have to be bridged.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Open shallow water in a marsh, midday. A winding line of huge lily pads big enough to stand on runs across the water, but halfway along, three pads have drifted apart, leaving wide gaps of open water between them. A long stick floats in one of the gaps. A clump of reeds nearby. Bright open sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

98. r12_c_lily_tubs_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge and crosses the pads to the top edge, past the floating tubs.
   Characters stand: Nobody: the tubs are pickups.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Open shallow water in a marsh at dusk. A winding line of huge lily pads big enough to stand on crosses the water. Round lidded ice cream tubs float among the pads, some upright, one sitting on a lily pad of its own, one tipped on its side with the lid floating next to it. The water reflects the orange sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

99. r12_c_lily_rain_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge and crosses the pads to the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Open shallow water in a marsh in light rain, afternoon, grey sky. Rain dimples the water's surface. A winding line of huge lily pads big enough to stand on crosses the water, with small puddles collecting on top of each pad. A few clumps of reeds bending in the wind. The far end of the line fades into grey.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

100. r12_c_upside_pool_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the bottom edge and crosses the pads to the top edge, past the round pool.
   Characters stand: Nobody: the pool is the point of the screen.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Open shallow water in a marsh at night, with a line of huge lily pads crossing it. In the middle of the pads lies one perfectly round, perfectly still pool of water with a stone rim. The night sky above is dark and starry, but the reflection in the round pool shows a bright blue daytime sky with white clouds and a sun.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

101. r12_c_lily_murk_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and crosses the grey pads to the top edge.
   Characters stand: Murk creatures on the sludge-filled pads (a fight screen).
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: Open shallow water in a marsh, morning. A winding line of huge lily pads crosses the water. Several of the pads ahead have turned grey and curled at the edges, with puddles of purple-black sludge sitting in their middles. The water around them has a purple sheen. The pads behind are green and flat.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

102. r12_flats_low_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge, where the three routes meet, and leaves at the top edge along the channels.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A wide flat of wet shiny mud crossed by narrow shallow channels, morning, the water out. Small rowing boats sit stranded on their sides on the mud. Tall wooden posts stand in the mud at intervals, each painted with white measuring marks and numbers up its length. Bands of stranded weed lie across the mud. Flat horizon.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

103. r12_flats_rush_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge and leaves at the top edge, beside the channel the water is rushing in through.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: A wide flat of mud in a marsh, midday, with water pouring in through a deep channel in a fast wide stream, spreading out over the mud in thin sheets. A stranded rowing boat is starting to float. A tall wooden post painted with white measuring marks stands in the channel with water piling up against it. Weed and an ice cream tub carried along in the flow.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

104. r12_flats_tideline_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and leaves at the top edge, crossing the tide line.
   Characters stand: Nobody: the stranded things are pickups and oddities.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help)
   Contents: The edge of a wide mud flat in a marsh, morning. A curved line of stranded things marks where the water reached: weed, shells, sticks, a single boot, a broken oar, and three ice cream tubs, one still sealed. Above the line the ground is dry and cracked; below it, wet shiny mud running out to distant water.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

105. r12_flats_sluice_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge, crosses the channel beside the jammed sluice, and leaves at the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help), Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wooden sluice gate across a channel on a wide mud flat, afternoon. The gate is a frame of thick posts with a sliding wooden panel and a big wheel on top for lifting it. Purple-black sludge is packed into the gate's runners, jamming it half-shut. On one side of the gate the water is piled up high and spilling over the top; on the other side the channel is almost dry mud.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

106. r12_flats_first_sight_dusk_01
   kind: screen · shot: establishing · time: dusk
   Path route: None: an establishing still of hub 2 in the distance, not a playable screen.
   Characters stand: not set yet
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help), Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Looking across a wide mud flat at dusk toward a village in the distance. The village is made of tall huts standing on long wooden stilts out in the flat. The huts on the left half of the village have water up to their doors, with boats tied to their windows. The huts on the right half stand on dry mud, their stilts fully exposed and their ladders hanging in the air. Lights in a few windows. A sluice gate in the foreground channel, jammed.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking across", "in the foreground". Shot purpose sets the camera.

107. r12_flats_first_sight_morning_01
   kind: screen · shot: reveal (scale) · time: morning
   Path route: None: a reveal still of hub 2 in the distance, not a playable screen.
   Characters stand: not set yet
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: Walking on: he can't not help (walking_on_he_cant_not_help), Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Looking along a wet mud flat at morning from just above the mud, toward a village of tall huts on long wooden stilts in the distance. Half the village stands in deep water up to its doorsteps; the other half stands high and dry on mud with its stilts showing. Channels of water in the foreground lead toward it. Tall posts painted with white measuring marks along the way.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking along", "from just above", "in the foreground". Shot purpose sets the camera.

108. r12_d_shipwreck_day_01
   kind: screen · shot: playable · time: day
   Path route: A side screen: enters at the bottom edge through the reeds; the plank up into the hole in the hull is the way in. The way out is back the way you came.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A large old wooden sailing ship lying tilted on its side in the middle of a marsh, daytime, half sunk in mud. Its main mast is snapped halfway up and its sails hang in grey rags. Reeds grow up through gaps in the hull. A plank leads from the reeds up to a hole in its side. Nothing but flat marsh in every direction.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

109. r12_d_shipwreck_hold_day_01
   kind: screen · shot: playable · time: day · planted mystery
   Path route: An interior: enters through the hole in the hull at the bottom edge, no other way out.
   Characters stand: Nobody: whoever wrote MINE isn't home.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: Inside the hold of an old wooden ship lying tilted on its side, daytime. The floor slopes steeply. Shafts of daylight come through gaps in the planks. Puddles of marsh water in the low corner, reeds growing through the boards. Barrels lashed to the wall, a hammock still hanging, and a neat stack of ice cream tubs in one dry corner with a sign on top reading "MINE".
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "MINE" (exact wording; painted in or overlaid is the planning room's call)

110. r12_d_tub_nest_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: A side screen: enters at the bottom edge onto the hummock; the rope ladder climbs to the nest.
   Characters stand: Nobody fixed.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A huge bird's nest at the top of a dead tree standing in a marsh, afternoon. The nest is built from empty ice cream tubs and their lids, woven together with sticks and reeds. Two lids stick out of the side like a roof. A rope ladder hangs down the trunk to a small grassy hummock. Reeds and pools all around.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

111. r12_d_murk_pit_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge onto the plank ring and leaves at the top edge round the far side of the pit.
   Characters stand: Murk creatures rising out of the pit (a fight arena).
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A round pit in a marsh, daytime, about ten metres across, filled with purple-black sludge. Bubbles rise and burst on its surface. A ring of old planks laid on the mud runs around its edge. The reeds around the pit have gone grey and flat. A single ice cream tub floats in the middle of the sludge.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

112. r12_d_murk_pit_night_01
   kind: screen · shot: playable · time: night
   Path route: Same as r12_d_murk_pit_day_01: enters at the bottom edge, leaves at the top edge round the plank ring.
   Characters stand: Murk creatures rising out of the pit (a fight arena).
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A round pit of purple-black sludge in a marsh at night, its surface faintly glowing purple. A ring of old planks laid on the mud around its edge. Grey flattened reeds around it. A thin trail of purple smoke rises from the middle of the pit and drifts off toward the horizon.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

113. r12_d_wrong_lights_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: A side screen: enters at the bottom edge into the clearing; a dead end.
   Characters stand: A hypnotised creature on the flat rock in the middle.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A small clearing among reeds in a marsh at dusk, around a still pool. The small pale lights that usually hover in the reeds are all in the wrong places: some sit on the ground, some hang upside down from the reed tips, and two glow from under the surface of the pool. A faint purple tint in the mist. A flat rock in the middle of the clearing.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

114. r12_d_ferry_crossing_afternoon_01
   kind: screen · shot: playable · time: afternoon · planted mystery
   Path route: Enters at the bottom edge to the near bank; the raft crosses the channel to the top edge.
   Characters stand: Nobody: the ferry-keeper is missing.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A wide deep channel through a marsh, afternoon. A flat wooden raft is tied to a thick rope stretched across the channel between two posts, one on each bank. A pulley wheel turns on each post. On the near bank, a small wooden hut on short stilts with a bell hanging from a post beside it and a painted board reading "RING FOR FERRY". Nobody around.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "RING FOR FERRY" (exact wording; painted in or overlaid is the planning room's call)

115. r12_d_ferry_hut_interior_day_01
   kind: screen · shot: playable · time: day · planted mystery
   Path route: An interior: enters through the open door at the bottom edge, no other way out.
   Characters stand: Nobody: the ferry-keeper is missing.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: Inside a small wooden hut on stilts by a marsh channel, daytime. A narrow bed with a patchwork blanket, a stool, a small table with a half-eaten bowl of something and a spoon left in it. Coils of rope and a spare pulley wheel on hooks on the wall. A calendar on the wall with every day crossed off up to one. The door is open onto the channel.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

116. r12_d_camp_night_01
   kind: screen · shot: playable · time: night
   Path route: A rest stop: enters at the bottom edge onto the stone platform and leaves at the top edge.
   Characters stand: Pip sleeps on the reed bedding under the lean-to.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A flat platform of old stones raised a little above the marsh at night. In the middle, a ring of stones with the embers of a small fire. A lean-to shelter of sticks and reeds against a low broken wall. A pile of dry reeds for bedding. Black pools around the platform reflect the stars. Faint purple trails cross the sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

117. r12_d_camp_dawn_01
   kind: screen · shot: playable · time: dawn
   Path route: Same as r12_d_camp_night_01: enters at the bottom edge, leaves at the top edge.
   Characters stand: Pip waking under the lean-to.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: A flat platform of old stones raised a little above a marsh at dawn. A ring of stones with a cold fire in it, a thin line of smoke still rising. A lean-to shelter of sticks and reeds against a low broken wall. Mist across the pools around the platform. First light along the horizon.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

118. r12_d_fungus_shadow_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and leaves at the right edge along the bank past the fallen log.
   Characters stand: Nobody: the fungus line is the point of the screen.
   Place: The road from hub 1 to hub 2 (road_h1_h2)
   Beats: padding
   Contents: The underside of a fallen log lying across a pool in a marsh, daytime. A patch of pale grey fungus grows along the shaded half of the log, in thin overlapping layers. It stops in an exact straight line where a shaft of sunlight falls across the log; there is not a single speck of it in the sunlit part.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

### Hub 2

119. h2_entrance_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge over the stepping stones and climbs the ladder to the first platform at the top edge.
   Characters stand: Nobody: the tide sign is on the ladder post.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: The edge of a village of tall narrow huts on long wooden stilts standing out on a wide mud flat, morning. A line of flat stepping stones crosses the wet mud to a ladder leading up to the first stilt platform. Nailed to the ladder's post is a painted board reading "TIDE TIMES: NOBODY KNOWS". The huts are built of dark tarred planks with sloping shingle roofs, linked by rope walkways. Shallow channels of water wind across the mud.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "TIDE TIMES: NOBODY KNOWS" (exact wording; painted in or overlaid is the planning room's call)

120. h2_overview_high_day_01
   kind: screen · shot: layout (map) · time: day
   Path route: None: a layout shot of the whole hub. Flooded half left, beached half right, the sluice house at the head of the channel.
   Characters stand: not set yet
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A village of tall narrow huts on long wooden stilts seen from high above on a wide mud flat, daytime. A wide straight channel runs through the middle of the village from top to bottom, crossed by three big wooden sluice gates. At the head of the channel stands a large building on stilts with wheels and chains on its roof. The left half of the village is flooded deep, water up to the hut doors, with boats tied everywhere. The right half stands on dry cracked mud with no water at all. Rope walkways link the huts.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from". Shot purpose sets the camera.

121. h2_split_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: The hub screen. Walkways run along both sides of the jammed gate: the flooded half leaves by the left edge, the beached half by the right edge, and the sluice house is up the channel at the top edge.
   Characters stand: Archduke Croaksworth on the beached side, Grand Duchess Spawnbury on the flooded side, glaring at each other across the channel.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wide wooden sluice gate across a channel in the middle of a village of tall narrow huts on long stilts, afternoon. The gate is jammed with purple-black sludge packed into its runners. On the left side the water is piled high, almost to the top of the gate, and the huts behind it stand in water up to their doors. On the right side the channel is empty mud and the huts behind it stand high and dry on bare stilts with ladders hanging in the air.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

122. h2_split_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Same as h2_split_afternoon_01: flooded half left, beached half right, sluice house up the channel at the top edge.
   Characters stand: Croaksworth on the beached side, Spawnbury on the flooded side.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A village of tall narrow huts of dark tarred planks on long stilts at dusk, split down the middle by a channel with a jammed wooden sluice gate. On the left the water is up to the doorsteps and lit windows reflect in it. On the right the huts stand on bare stilts over dry mud, their ladders hanging metres above the ground, a few windows lit. A thin trail of purple smoke crosses the orange sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

123. h2_drowned_lane_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Flooded: Pip crosses by the doorsteps and moored boats, from the bottom edge to the top edge.
   Characters stand: Flooded-side villagers at their doorways.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A street between two rows of tall narrow huts on stilts, morning, flooded completely. Calm water fills the street up to the hut doorsteps. Small rowing boats are tied to window shutters and door handles. Washing lines strung between the huts hang just above the water, the lowest cloths trailing in it. A door stands open with water lapping at the threshold.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

124. h2_drowned_lane_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Same as h2_drowned_lane_morning_01: doorsteps and boats, bottom edge to top edge.
   Characters stand: Flooded-side villagers at their lit doorways.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A flooded street between two rows of tall narrow huts of dark tarred planks on stilts at dusk. The water is up to the doorsteps and perfectly calm, reflecting lit windows and the orange sky. Rowing boats tied to the shutters. A lantern hangs from a hook over one door, its light on the water. An upturned bucket floats past.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

125. h2_drowned_lane_rain_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Same as h2_drowned_lane_morning_01: doorsteps and boats, bottom edge to top edge.
   Characters stand: Nobody fixed: everyone's indoors out of the rain.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A flooded street between tall narrow huts on stilts in light rain, afternoon, grey sky. Rain dimples the water, which reaches the doorsteps. Rowing boats tied to window shutters are half full of rainwater. A wooden plank is propped from one doorway to a boat. Water runs off the shingle roofs in streams.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

126. h2_drowned_rooftops_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge up the ladder from the boat and runs along the plank walkway over the roofs to the top edge.
   Characters stand: Nobody fixed.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: The rooftops of a flooded village of tall narrow huts on stilts, daytime. Long planks have been laid from roof to roof across the sloping shingles to make a walkway above the water, with rope handrails tied to chimneys. Below, the streets are full of water up to the doors. A ladder leans from one roof down to a boat.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

127. h2_drowned_market_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and hops raft to raft over the planks to the right edge.
   Characters stand: Stallholders on the rafts (generic).
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A market on rafts in a flooded village, daytime. Wooden rafts lashed together with rope float between tall huts on stilts, each raft holding a small stall with a canvas awning: baskets of fish, coils of rope, jars, folded nets, oars for sale. Planks bridge the gaps between rafts. A rope runs from one hut to another with a pulley carrying a basket across.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

128. h2_drowned_square_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the bottom edge; a dead end until the water drops.
   Characters stand: Nobody fixed.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wide open space in a flooded village at night, surrounded by tall narrow huts on stilts with a few lit windows. Only the tops of things stick out of the calm water: the roof of a well, the back of a bench, a signpost with its arms just above the surface, a lamp post with its lamp still lit. Stars reflect on the water.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

129. h2_drowned_interior_day_01
   kind: screen · shot: playable · time: day
   Path route: An interior: enters through the door at the bottom edge; the ladder through the hatch leads up to the loft.
   Characters stand: Nobody: the belongings are floating.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Inside a tall narrow hut of dark planks, daytime, flooded to knee height. A wooden chair and a rug float on the water. Everything dry has been stacked as high as it will go: pots, books and a basket piled on a table, a mattress balanced on top of a wardrobe. A ladder leads up through a hatch to a loft. Daylight through a small window ripples on the ceiling.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

130. h2_beached_lane_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and runs up the dry mud between the stilts to the top edge.
   Characters stand: Beached-side villagers up in their doorways, out of reach.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A street between two rows of tall narrow huts on long wooden stilts, morning, with no water at all. The huts stand high above dry cracked mud on bare stilts. Their ladders hang down from the doors and stop well above the ground. Rowing boats lie tipped on their sides in the mud beneath the huts. A tide line of dried weed runs along the stilts high above head height.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

131. h2_beached_lane_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Same as h2_beached_lane_morning_01: bottom edge to top edge over the dry mud.
   Characters stand: Beached-side villagers up in their doorways.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A street of tall narrow huts on long bare stilts over dry cracked mud, midday, bright sun. A wooden jetty runs out from a hut's doorstep and ends in mid-air over the mud, a mooring post at its end with a rope hanging down to a boat lying on the ground. A few shallow puddles left in the cracks. Dried weed on the stilts high up.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

132. h2_beached_underside_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge under the huts and leaves at the top edge between the stilts.
   Characters stand: Stilt-lickers clinging to the stilts.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Underneath a village of huts on tall stilts, daytime, on dry mud. A forest of wooden stilts in every direction, crusted with dried weed and barnacles up to a high water mark. Things the water left behind lie on the mud: a lost cart wheel, an anchor, tangled nets, a single oar, a teapot. Daylight comes down between the hut floors above in stripes.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

133. h2_beached_interior_day_01
   kind: screen · shot: playable · time: day
   Path route: An interior: enters through the door, no other way out.
   Characters stand: Nobody: everything has slid into the low corner.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Inside a tall narrow hut of dark planks, daytime, the whole room tilted at a steep angle. Everything has slid into the low corner: a table, chairs, pots, a rug, books and a bed, all piled up together. Pictures on the walls hang crooked at the same angle as the floor. A window on the high side shows sky; a window on the low side shows dry mud.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

134. h2_beached_boots_afternoon_01
   kind: screen · shot: playable · time: afternoon · planted mystery
   Path route: Enters at the bottom edge from the huts; the jetty is a dead end over the mud.
   Characters stand: Nobody: the boots are the point of the screen.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wooden jetty on stilts running out over dry cracked mud from a village of tall huts, afternoon. Along the end of the jetty stands a neat row of eleven pairs of boots of different sizes, all lined up side by side, all pointing out toward the distant water. Nothing else on the jetty.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

135. h2_beached_channel_door_day_01
   kind: screen · shot: playable · time: day · planted mystery
   Path route: Enters at the bottom edge and runs up the dry channel floor to the top edge, past the round door.
   Characters stand: Nobody: the door is the point of the screen.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A dry channel running between huts on tall stilts, daytime, its floor bare mud and stones now the water has gone. Set flat into the floor of the channel is a small round wooden door with iron bands and a keyhole, like a trapdoor, with weed dried across it. Water marks on the channel walls show it is normally deep underwater.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

136. h2_sluice_house_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge up the ladders and the rope walkway to the door at the top.
   Characters stand: Bartholomew Lodgemoor on the gantry, re-jamming the gates.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A large building of dark tarred planks on thick stilts at the head of a wide channel, daytime. A waterwheel turns slowly on one side. Along its roof runs a gantry with a row of big iron wheels and long wooden levers, with chains running down from them into the channel to three sluice gates below. Purple-black sludge drips from two of the chains. Ladders and a rope walkway lead to its door.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

137. h2_sluice_house_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Same as h2_sluice_house_day_01: up the ladders and walkway from the bottom edge to the door.
   Characters stand: Bartholomew Lodgemoor on the gantry.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A large building of dark planks on thick stilts at the head of a channel at dusk, with a waterwheel stopped on one side. A gantry of big iron wheels and levers on its roof, chains running down into the water to sluice gates. One window lit. Purple-black sludge clogs the waterwheel's paddles. The village of huts on stilts stretches away behind.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

138. h2_sluice_interior_day_01
   kind: screen · shot: playable · time: day
   Path route: An interior: enters through the door at the bottom edge, no other way out.
   Characters stand: Bartholomew Lodgemoor at the levers.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Inside a sluice house, daytime. Big wooden and iron gears fill one wall, linked by chains that run down through holes in the floor. A row of long wooden levers stands in a line, each with a painted number on its handle. Purple-black sludge oozes out between the teeth of one gear and has jammed it. A tall glass tube on the wall holds water with marks painted up its side. Daylight through high windows.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

139. h2_sluice_gauge_day_01
   kind: screen · shot: insert (close detail) · time: day
   Path route: None: an insert, a close detail of the gauge board.
   Characters stand: not set yet
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Close view of a large painted wooden board on the wall of a sluice house, daytime. A big arrow-shaped pointer on a pivot swings across three painted sections labelled "DROWNING", "FINE" and "BEACHED". The pointer is stuck hard over at one end, with a smear of purple-black sludge on its pivot.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "close view". Shot purpose sets the camera.
   Text on screen: "DROWNING / FINE / BEACHED" (exact wording; painted in or overlaid is the planning room's call)

140. h2_sluice_gate_main_afternoon_01
   kind: screen · shot: reveal (scale) · time: afternoon
   Path route: None: a reveal still up at the main gate, not a playable screen.
   Characters stand: not set yet
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: Looking up at a huge wooden sluice gate across a wide channel from the dry mud at its foot, afternoon. The gate is a frame of thick posts with a sliding wooden panel, an iron wheel on top. Purple-black sludge is packed into the runners on both sides and has set like tar. Water spills over the top of the gate in a thin sheet from the flooded side above.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking up". Shot purpose sets the camera.

141. h2_sluice_gate_side_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the left edge along the bank, past the side sluice, and leaves at the right edge.
   Characters stand: Nobody: the missing crank is the point.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A small wooden sluice gate across a narrow side channel between huts on stilts, morning. It has a square sliding panel and a hand crank on a post beside it, but the crank's handle is missing, leaving just a square iron stub. A lump of purple-black sludge sits in the gate's runner. Water on one side, mud on the other.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

142. h2_sluice_gate_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the left edge and leaves at the right edge along the walkway over the gate.
   Characters stand: Nobody fixed.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wooden sluice gate across a channel at night between huts on tall stilts. The gate is jammed, with faintly glowing purple sludge packed into its runners. Water piled high on one side, dry mud on the other. A lantern hangs from the gate's frame. Stars reflect in the high water.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

143. h2_rope_walkways_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge; the crossing walkways leave by the right and top edges.
   Characters stand: A villager on the bench where three walkways meet.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: High among a village of tall narrow huts on stilts, daytime. Rope walkways with plank floors sag between the huts' doorways, crossing each other at different heights. A small platform where three walkways meet has a bench and a potted plant. Below, the ground is far down. Washing lines run alongside the walkways.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

144. h2_tide_bell_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge to the platform at the tower's foot; a dead end.
   Characters stand: Nobody: the bell rope hangs to the platform.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A tall thin wooden tower on stilts in the middle of a village of huts on stilts, dusk. At its top, under a little shingle roof, hangs a large bronze bell with a long rope dropping all the way down to a platform at its base. Painted marks run up the tower's legs like a measuring stick. The orange sky behind.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

145. h2_floating_hut_day_01
   kind: screen · shot: playable · time: day · planted mystery
   Path route: Enters at the left edge and leaves at the right edge along the walkway at the village's edge; the floating hut is out in the water beside it.
   Characters stand: Nobody fixed: whoever lives in the floating hut stays inside.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A tall narrow hut of dark planks floating on its side in deep water at the edge of a flooded village, daytime, broken stilt stumps sticking out of its floor. Despite this, smoke rises from its chimney, a lit lantern hangs by its door, and a washing line with clothes on it is strung from its chimney to a pole. A rowing boat is tied to it.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

146. h2_tallest_hut_night_01
   kind: screen · shot: playable · time: night · planted mystery
   Path route: Enters at the bottom edge to the pulley basket; the hut itself can't be reached.
   Characters stand: Nobody: the hut nobody can reach.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: The tallest hut in a village of huts on stilts at night, standing on stilts twice as long as the rest, at the edge of the village. It has no ladder and no walkway to it. One window is lit. A rope runs from its doorway down through a pulley to the ground, with an empty basket hanging at the bottom.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

147. h2_breathing_mud_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the left edge and leaves at the right edge along the edge of the mud flat.
   Characters stand: Nobody: the bubbling mud is the point.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wide mud flat beside a village on stilts, morning. Long straight rows of small bubbles rise from the mud at the same moment, as if the ground is breathing out. Shallow pools on the flat have rings of wet mud around them, layer inside layer, showing water levels rising and falling. Mist lies low over the mud.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

148. h2_boatyard_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge onto the platform; a dead end at the crane.
   Characters stand: Boatbuilders at the half-built boat (generic).
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wide wooden platform on stilts at the edge of a village, daytime, used as a boatyard. A half-built boat sits on wooden blocks with its ribs showing. Planks, pots of tar, coils of rope and wooden mallets on the deck. A crane made of a long pole and pulley hangs over the edge with a finished boat dangling from it above the mud.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

149. h2_lookout_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Reached up the ladder at the bottom edge; a dead end.
   Characters stand: Nobody: the telescope is the point.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A small lookout platform at the top of a ladder on a tall pole at the edge of a village on stilts, dusk. A brass telescope on a stand points out over the mud flats toward the horizon. On the far horizon, thin trails of purple smoke drift together toward one point. A stool and a notebook on the platform floor.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

150. h2_pair1_low_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge along the mud. At low water the platform to the back door (top edge) is out of reach, so the way on is closed.
   Characters stand: Nobody fixed.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A narrow channel between two huts on tall stilts, daytime, at low water. The channel floor is bare mud. A small rowing boat sits on the mud at the bottom of a tall wooden post. High up on the post, out of reach, is a little platform leading to a hut's back door. A rope ladder hangs from the platform and stops far above the boat.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

151. h2_pair2_low_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge on the walkway. At low water Pip climbs down to the stone path, crosses the mud and climbs out at the right edge.
   Characters stand: Nobody fixed.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A gap between two walkways of huts on stilts, daytime, at low water. A long log lies on the mud far below the gap, tied at each end with rope to the stilts. The walkways end at the edge of the gap. A narrow path of stones runs across the dry mud below.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

152. h2_barge_stuck_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge along the quay; a dead end at the barge.
   Characters stand: Archduke Croaksworth on the quay beside the barge.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A wide channel on the dry side of a village of tall narrow huts on long stilts, daytime, at low water. A long flat-bottomed cargo barge sits stuck in the mud of the channel floor, tilted a little to one side, its hold stacked with crates and sacks under a tied-down cover. Mooring ropes run from the barge to posts along a wooden quay. The mud around the hull is cracked and dry. A tide line of dried weed runs along the stilts and quay posts well above the barge's deck.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

153. h2_halfway_path_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the left edge at the flooded-side ladder and leaves at the right edge at the beached-side ladder, matching the hub screen. Walkable only at mid-tide.
   Characters stand: Grand Duchess Spawnbury at the left end, Archduke Croaksworth at the right end, each at their own ladder.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A narrow raised path of planks and flat stones running straight across open water between two huts on stilts, afternoon. The water sits just below the path, so it is dry and walkable. At each end a ladder leads up to a hut's doorstep: one hut stands in water up to its door, the other high and dry. Halfway along, one flat stone is a little wider than the rest.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

154. h2_listing_houses_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and leaves at the right edge along the walkway, past the leaning huts.
   Characters stand: Nobody fixed: villagers watch from the straight huts. The stilt-lickers themselves are on h2_beached_underside_day_01.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A row of tall narrow huts on long wooden stilts along a walkway, daytime, at low water. Three of the huts lean at an angle, their stilts gnawed thin just above the mud; one leans so far its ladder hangs clear of the walkway. Chips of wood lie on the mud round the stilt bases. Shutters hang open on the leaning huts, and a pot has slid to the edge of a window ledge. The huts either side stand straight.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

155. h2_restored_morning_01
   kind: screen · shot: playable · time: morning
   Path route: The hub screen, restored: walkways run both ways from the channel to the left and right edges; the sluice house is up the channel at the top edge.
   Characters stand: Villagers out on the walkways; Croaksworth and Spawnbury on the same walkway, still not speaking.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A village of tall narrow huts of dark tarred planks on stilts, morning, with calm water at the same level throughout, a little below every doorstep. Ladders reach down to the water. Rowing boats float upright beside the huts. The sluice gates in the central channel stand open and clean, water flowing gently through them. Washing lines full of laundry.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

156. h2_restored_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge from the village; the plank walkway leaves at the top edge toward hub 3.
   Characters stand: Nobody fixed.
   Place: The stilt village (hub 2) (stilt_village)
   Beats: Hub 2: the stilt village (hub_2_the_stilt_village)
   Contents: A village of tall narrow huts on stilts at dusk, with calm even water around all of them, lit windows reflected in it. Boats tied at every ladder. At the edge of the village a plank walkway leads off across the marsh toward a line of greener ground on the horizon, where tall plants and vines rise against the sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

### Road: hub 2 to hub 3

157. r23_leave_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge from the stilt village and leaves along the plank walkway at the top edge.
   Characters stand: Nobody fixed: a path screen.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A plank walkway on short posts leading away from a village of tall huts on stilts, morning, across the last of a wide mud flat. Ahead, the mud gives way to firm grassy ground rising gently toward low hills, with tall plants and tangled vines along the skyline. Behind, the stilt huts stand in calm water. A thin trail of purple smoke crosses the sky toward the hills.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

158. r23_mud_to_grass_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge along the last planks and leaves uphill across the meadow at the top edge.
   Characters stand: Nobody: the wheelbarrow sits where the planks end.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: The edge of a marsh at midday, where wet mud meets dry ground. The last plank walkway ends at a low bank of grass. Beyond it, rough meadow with tall wild flowers and seed heads climbs gently uphill. On the mud side, reeds and puddles. A single old wheelbarrow full of soil and sprouting weeds sits on the bank where the planks end.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

159. r23_fork_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge onto the rise. Three routes leave: the orchard path by the left edge, the bramble tunnel by the top edge, the terrace steps by the right edge.
   Characters stand: Nobody: the signpost stands in the middle.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A grassy rise on rough meadow ground, morning, where three paths split. To the left, a path leads into a wood of old gnarled fruit trees. Straight ahead, a narrow tunnel opening is cut into a huge wall of tangled brambles and hedges. To the right, a flight of old stone steps climbs a slope of overgrown stepped fields. In the middle stands a wooden signpost with three arms, but all three arms point in exactly the same direction, and they read "UP", "ALSO UP" and "UP, BUT LONGER".
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "UP / ALSO UP / UP, BUT LONGER" (exact wording; painted in or overlaid is the planning room's call)

160. r23_fork_overhead_day_01
   kind: screen · shot: layout (map) · time: day
   Path route: None: a layout shot of the three routes, from the rise at the bottom to the garden wall at the top.
   Characters stand: not set yet
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: Rising countryside seen from high above in the daytime. At the bottom of the frame, the edge of a mud flat and a grassy rise with a signpost. Three routes lead away uphill: on the left a wood of old fruit trees in loose rows, in the middle a dense dark mass of brambles and hedges with a thin tunnel path winding through it, on the right a slope of stepped fields with stone walls and a staircase. At the top of the frame they all meet at a long high garden wall covered in vines.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from", "bottom of the frame", "top of the frame". Shot purpose sets the camera.

161. r23_a_orchard_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Route A, first screen: enters at the right edge from the fork and follows the cart track out at the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: An old orchard gone wild, morning. Gnarled fruit trees stand in loose rows that have mostly lost their shape, branches heavy with apples and pears, long grass and wild flowers between them. Fallen fruit in the grass. A faint old cart track runs between the rows. Dappled sunlight.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

162. r23_a_orchard_wilted_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge and leaves at the top edge along the cart track, between the green side and the grey side.
   Characters stand: Murk creatures by the sludge at the grey tree.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: An old wild orchard at midday. On one side of a cart track the fruit trees are green and heavy with fruit. On the other side the trees are grey and drooping, their leaves curled and their fruit shrivelled and dark, the grass beneath them dead and flat. A puddle of purple-black sludge sits at the foot of the nearest grey tree.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

163. r23_a_orchard_overgrown_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge; the overgrown tree blocks the cart track until it's cut back, then the way leaves at the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: An old orchard in the afternoon where one fruit tree has grown wildly out of control. Its branches have swollen to enormous size and twisted across the cart track, burying an old wooden ladder and a fruit cart in tangled wood. Its fruit has grown as big as barrels and lies split on the ground. Purple veins run through its bark. The trees around it are normal size.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

164. r23_a_press_house_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge and leaves at the top edge along the track; the press house doorway is a side room.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A small stone building in the middle of a wild orchard, daytime, its roof half fallen in and a tree growing up through the gap. Through the open doorway, a huge old wooden fruit press with a big screw handle. Barrels stacked against the outside wall, one of them sprouting a sapling. Fallen apples everywhere.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

165. r23_a_orchard_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the bottom edge and leaves at the top edge along the track, past the glowing tree.
   Characters stand: Nobody: the glowing tree is the point.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: An old wild orchard at night under a clear starry sky. One fruit tree in the middle of the orchard glows faintly from inside each of its fruit, like small lanterns hanging in its branches. The trees around it are dark. A cart track runs past it.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

166. r23_b_tunnel_mouth_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Route B, first screen: enters at the bottom edge from the fork and leaves into the tunnel at the top edge.
   Characters stand: Nobody: the shears hang by the entrance.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A wall of tangled brambles, thorny hedges and climbing plants rising three times the height of a door, morning. A narrow tunnel has been cut into it, its walls and roof made of the bramble itself, with cut stems along the edges. A pair of old rusty shears hangs from a nail on a post beside the entrance. Blackberries on the outer brambles.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

167. r23_b_tunnel_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge; ahead it splits, the low branch leaving by the left edge, the main tunnel by the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: Inside a tunnel cut through dense brambles and hedges, midday. Light comes through the roof in small green-tinted spots. The walls are thick with thorns, leaves and blackberries. The path is packed earth scattered with fallen leaves. The tunnel splits into two ahead, one branch lower than the other.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

168. r23_b_tunnel_blocked_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge; the regrowth blocks the way to the top edge until Pip clears it.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: Inside a tunnel cut through brambles, afternoon. Ahead, the tunnel is blocked by a thick plug of fresh green growth that has grown across it, with new shoots still curling. Cut stems on the floor show it was cleared once before. Thorns, leaves and blackberries on the walls. Spots of light through the roof.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

169. r23_b_clearing_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge; tunnels leave by the left, top and right edges.
   Characters stand: Nobody: the bench and birdbath are a quiet stop.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A small round clearing in the middle of a huge mass of brambles, daytime, open to the sky. The bramble walls rise steeply on all sides. In the middle, a stone bench and a little stone birdbath full of rainwater. Three tunnel openings lead out of the clearing in different directions. Wild flowers in the grass.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

170. r23_b_grey_tunnel_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge and leaves at the top edge along the dead tunnel.
   Characters stand: Murk creatures along the sludge streak.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: Inside a tunnel cut through brambles at dusk. The brambles here have turned grey and brittle, their leaves dead and their blackberries shrivelled black. Gaps in the dead walls let in orange light. Purple-black sludge lies in a long streak down the middle of the path. Further back, the tunnel walls are still green.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

171. r23_b_tunnel_exit_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters at the bottom edge and leaves out of the tunnel mouth at the top edge, onto the meadow.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: The exit of a tunnel cut through a huge wall of brambles, morning. Through the opening, a sunny slope of meadow and, at the top of the rise, a long high stone wall covered in climbing vines and flowers. Thorns and blackberries around the opening's edges.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

172. r23_c_terraces_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Route C, first screen: enters at the left edge from the fork and climbs the stone steps to the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A hillside of old stepped fields, morning, each level held up by a low dry-stone wall. The fields are overgrown with long grass, wild herbs and leggy vegetables that have gone to seed. A flight of worn stone steps climbs straight up through the levels. A broken wooden gate hangs open on one level.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

173. r23_c_terraces_collapsed_midday_01
   kind: screen · shot: playable · time: midday
   Path route: Enters at the bottom edge; the loose-stone path climbs round the slip to the top edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A hillside of old stepped fields at midday. One of the dry-stone walls has collapsed, spilling stones and earth down onto the level below and burying part of the staircase. A path of loose stones picks its way around the slip. Overgrown grass and herbs on the remaining levels. A rusty watering can half buried in the slip.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

174. r23_c_terraces_wilt_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge and climbs the steps through the grey levels to the green ones at the top edge.
   Characters stand: Murk creatures by the pooled sludge.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A hillside of old stepped fields in the afternoon. The upper levels are green and overgrown. The lower levels have gone grey: the plants are dead and flat, the soil is cracked, and purple-black sludge has pooled in the corner of one field against its wall. The stone steps climb through both.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

175. r23_c_scarecrows_dusk_01
   kind: screen · shot: playable · time: dusk · planted mystery
   Path route: Enters at the bottom edge and crosses the field between the scarecrows to the top edge.
   Characters stand: Nobody: the scarecrows are the point.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A wide stepped field on a hillside at dusk, overgrown with long grass. Seven scarecrows stand spread across the field on wooden poles, each dressed differently in old clothes and hats. All seven have been turned on their poles to face exactly the same direction, toward the same point on the far horizon. The orange sky behind them.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

176. r23_wall_approach_morning_01
   kind: screen · shot: playable · time: morning
   Path route: Enters from the left, bottom and right edges, where the three routes meet; the gate at the top edge is shut.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A long high stone wall running across a grassy hilltop, morning, covered from end to end in climbing vines, ivy and flowering plants. A tall wooden gate in the middle of the wall stands closed, with vines grown across it. Paths from three directions meet at a worn patch of ground in front of the gate. Over the top of the wall, the tops of tall trees and plants.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

177. r23_wall_wilt_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the left edge and leaves at the right edge along the foot of the wall.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A long high stone wall covered in climbing vines, afternoon. On one stretch of the wall the vines are green and flowering. On the next stretch they hang dead and grey, and the bare stone shows through, streaked with purple-black stains running down from the top of the wall.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

178. r23_vine_gap_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge along the ditch; the way across to the right edge only opens once the vine is grown.
   Characters stand: Nobody: the watering can sits by the stake.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A deep narrow ditch running along the outside of a garden wall, daytime. On the near side, a planted stake with a dried-up vine wrapped around its base, its shrivelled tip reaching out over the ditch and stopping halfway. On the far side, a matching stake with nothing on it. A wooden watering can sits next to the near stake, empty.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

179. r23_first_sight_dusk_01
   kind: screen · shot: reveal (scale) · time: dusk
   Path route: None: a reveal still up at the gate, not a playable screen.
   Characters stand: not set yet
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: Looking up at a tall wooden gate in a high stone wall covered in vines, dusk. The gate stands slightly open and a warm light shows through the gap. A few vine tendrils curl out through the opening toward the path. Lanterns hang from hooks on either side of the gate, one lit, one dark. Purple smoke trails cross the sky above the wall.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "looking up". Shot purpose sets the camera.

180. r23_d_greenhouse_day_01
   kind: screen · shot: playable · time: day · planted mystery
   Path route: A side screen: enters at the bottom edge through the long grass; a dead end at the greenhouse.
   Characters stand: Nobody: whoever waters the plant is never seen.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A small old greenhouse of wooden frames and glass panes standing alone in the middle of rough meadow, daytime, with no path to it. Most of the panes are cracked or missing, and weeds grow tall all around it. Inside, on a single wooden table, sits one plant in one clay pot, healthy and green. A watering can beside it is still dripping, and there is a wet ring on the table around the pot.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

181. r23_d_shed_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and leaves at the right edge past the shed; the shed door is a side room.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A small wooden garden shed on the edge of a wild meadow, daytime, its door hanging open on one hinge. Tools hang on the outside wall: a spade, a rake, a hoe. A rain barrel by the door. A bench out front with a folded blanket on it. Climbing beans grow all over the roof.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

182. r23_d_shed_interior_day_01
   kind: screen · shot: playable · time: day · planted mystery
   Path route: An interior: enters through the door at the bottom edge, no other way out.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: Inside a small wooden garden shed, daytime, light through a dusty window. One wall is a cabinet of dozens of small wooden seed drawers, each with a handwritten label: "BEANS", "MARROW", "SUNFLOWER", "PEAS", and so on. One drawer near the bottom is labelled "DO NOT" and has been nailed shut. A workbench with clay pots, twine and a trowel. A hammock in the corner.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "BEANS / MARROW / SUNFLOWER / PEAS / DO NOT" (exact wording; painted in or overlaid is the planning room's call)

183. r23_d_marrow_tunnel_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the left edge and leaves at the right edge past the marrow house.
   Characters stand: Whoever lives in the marrow, at its round door.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: An enormous marrow, as long as a cottage, lying on its side in a wild vegetable patch, afternoon. It has been hollowed out and turned into a home: a round wooden door in one end, two small round windows cut into its side with curtains, and a little tin chimney poking out of the top with a thread of smoke rising from it. A doormat at the door.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

184. r23_d_overgrown_cart_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge into the clearing; a fight arena, leaving at the top edge once it's cleared.
   Characters stand: Murk creatures among the stalks.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A wide clearing in rough meadow, daytime, where a patch of plants has grown wildly out of control. Grey-green stalks as thick as tree trunks have grown up through and around an old wooden cart, lifting it off the ground and holding it in the air. Purple veins run up the stalks. The grass around the patch is flattened. Puddles of purple-black sludge between the stalks.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

185. r23_d_wilted_flower_bridge_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the left edge and crosses the dead flower over the gully to the right edge.
   Characters stand: Nobody fixed.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A small steep-sided stream gully in rough meadow, daytime. A single giant flower, its stem as thick as a tree trunk, has wilted and fallen across the gully, its huge dry grey head resting on the far bank as a bridge. Its dry petals lie scattered in the stream below. Green grass and wild flowers on both banks.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

186. r23_d_well_day_01
   kind: screen · shot: playable · time: day · planted mystery
   Path route: A side screen: enters at the bottom edge through the long grass; a dead end at the well.
   Characters stand: Nobody: back in 5 minutes.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: An old round stone well in a patch of meadow, daytime, with a small tiled roof over it on two posts. Instead of a bucket, a wooden ladder leads down inside the well into darkness. A hand-painted sign hangs from the roof beam reading "BACK IN 5 MINUTES". Grass has grown tall around the well and over the path to it.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "BACK IN 5 MINUTES" (exact wording; painted in or overlaid is the planning room's call)

187. r23_d_fungus_lantern_dusk_01
   kind: screen · shot: playable · time: dusk · planted mystery
   Path route: Enters at the left edge and leaves at the right edge along the wood's edge, past the ring of light.
   Characters stand: Nobody: the lantern is the point.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: The edge of a wood at dusk. A patch of pale grey fungus grows across the dark ground under the trees in thin overlapping layers. In the middle of the patch, a single lit lantern has been set on a flat stone, and the fungus stops in a neat circle all the way around it, leaving bare earth in the ring of light. Nobody around.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

188. r23_d_camp_night_01
   kind: screen · shot: playable · time: night
   Path route: A rest stop: enters at the bottom edge onto the rise and leaves at the top edge.
   Characters stand: Pip sleeps under the lean-to.
   Place: The road from hub 2 to hub 3 (road_h2_h3)
   Beats: padding
   Contents: A flat grassy rise at night overlooking the marsh below. A ring of stones with the embers of a small fire. A fallen log to sit on. A lean-to made of bean poles and leafy vines. In the distance below, a village of huts on stilts stands in calm water with a few windows lit. Purple smoke trails cross the starry sky.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

### Hub 3

189. h3_garden_village_day_01
   kind: screen · shot: establishing · time: day · mood: Tended and green, with something wrong in one corner
   Path route: None: an establishing still of the garden village, not a playable screen.
   Characters stand: not set yet
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A village inside a high stone garden wall covered in climbing vines, daytime. Small houses stand among raised beds, trellises and vegetable patches, with paths of packed earth between them. A deep ditch runs across the village, bridged by a thick living vine with its stems woven flat on top. Watering cans sit beside the beds. In one corner the plants along a path have wilted grey and flat, with purple-black stains on the soil; across the path a bean plant has overgrown and swallowed a garden shed, its stalks as thick as tree trunks.
   Must be visible: The growth mechanic: a tended vine bridge. Both things the murk does to plants: wilting and overgrowth.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

190. h3_show_ground_day_01
   kind: screen · shot: playable · time: day
   Path route: The hub screen. Enters at the bottom edge through the main gate in the wall (from r23_wall_approach_morning_01). Lanes leave by the left edge (to the vine ditch), the right edge (to the marrow patch) and the top edge (to the square). A small gate in a hedge on the top side opens into the shade garden.
   Characters stand: Judge Ermine Fitchwell at the notice board, handing out quests. Villagers at the beds.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: The show ground in the middle of a village inside a high garden wall, daytime. A square of mown grass ringed by small houses, raised beds and trellises, with packed-earth paths leaving it. On one side, a long open-sided tent with rows of empty trestle tables, each with a blank folded category card. Strings of bunting lie in a heap on one table, not yet hung. A tall wooden notice board stands at the tent's corner. Two of the beds nearest the tent have wilted grey and flat, with purple-black stains on the soil; the rest are green and tidy. Watering cans by the beds.
   Must be visible: The empty show tent (the hub's goal is getting the village show-ready) and the wilted beds (the murk is here too).
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "VILLAGE SHOW / RULES 1 TO 1,000. ASK THE JUDGE." (exact wording; painted in or overlaid is the planning room's call)

191. h3_show_ground_overhead_day_01
   kind: screen · shot: layout (map) · time: day
   Path route: None: a layout shot of the whole hub. The paths leaving the green are the routes out.
   Characters stand: not set yet
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A village inside a high stone garden wall covered in vines, seen from high above, daytime. A square of mown grass with a long open-sided tent in the middle. A main gate in the wall at the bottom. Paths leave the green to the left (to a deep ditch that splits off a far garden with a long greenhouse against the wall), to the right (to vegetable patches and a garden shed), and to the top (to a paved square with a fountain). A small walled garden under a large old tree sits off the green's top side, behind a hedge.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from". Shot purpose sets the camera.

192. h3_vine_ditch_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the right edge from the show ground along the near bank. The ditch runs across the middle of the screen; once the vine is grown, the way crosses it and leaves at the top edge toward the greenhouse.
   Characters stand: Judge Ermine Fitchwell on the near bank by the notice.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A deep ditch with steep earth sides running across a village inside a garden wall, daytime, splitting one tended garden from another. On the near bank, a young vine grows from a clay pot of dark soil at the foot of a tall wooden stake, its first shoot just reaching the ditch's edge. On the far bank, a matching bare stake, and beyond it a garden path leading to the long glass roof of a greenhouse against the wall. A full watering can by the near stake. A small wooden notice on a post by the ditch.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Text on screen: "NO JUMPING. RULE 9." (exact wording; painted in or overlaid is the planning room's call)

193. h3_greenhouse_overgrown_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge along the path to the nearer door, which stays choked shut until Pip prunes his way in.
   Characters stand: Judge Ermine Fitchwell on the path by the door.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A long greenhouse of wooden frames and glass against the inside of a high garden wall, daytime. The plants inside have grown out of control: stems as thick as arms press against the glass, several panes are pushed out and broken, and vines have grown across both doorways and shut them. Leaves and tendrils spill out of the gaps onto the path. Purple-black stains on the soil along the base. A pair of shears hangs on a nail by the nearer door. The beds along the path outside are tidy.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

194. h3_greenhouse_interior_day_01
   kind: screen · shot: playable · time: day
   Path route: An interior: enters through the door at the bottom edge; the aisle clears toward the far end as Pip prunes. The lolly-cap item is placed in-engine.
   Characters stand: Nobody.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: Inside a long greenhouse, daytime. Stems and leaves fill the aisle between two long benches of clay pots, the pots cracked open by roots. Light comes through the glass in patches between the leaves. At the far end the aisle is choked solid.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

195. h3_marrow_patch_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the left edge from the show ground; a dead end at the marrow bed.
   Characters stand: Gastropod Hargreaves beside the raised bed.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A vegetable patch inside a garden wall, afternoon, the sun getting low over the wall. In the middle, a raised bed of dark soil holds one marrow plant with broad leaves and a single marrow the size of a loaf, resting on straw. A watering can and a blank wooden show label on a stick stand beside it. A garden shed stands at the edge of the patch.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

196. h3_shade_garden_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge through the gate; the path winds through the fungus to the shelter at the top edge. The fungus blocks the path until light pushes it back.
   Characters stand: The Venerable Shellingham at his shelter's doorway, watching the fungus come.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: A small walled garden under the spread of a large old tree, daytime, in shade all over. Moss on the paths, ferns and low shade plants in the beds, a stone bench, and a low wooden shelter with a doorway just big enough for a tortoise. Pale grey fungus grows across the ground from the far side in thin overlapping layers, covering half the beds and creeping along the path toward the shelter.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

197. h3_sunflower_square_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge from the village; the far side of the square, at the top edge, is cut off by the fungus and leads on to the finale.
   Characters stand: Judge Ermine Fitchwell in the sunlit corner, with his rulebook.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3: the garden village (hub_3_the_garden_village)
   Contents: The square of a garden village, afternoon. Small houses face onto a paved square with a dry stone fountain in the middle. Pale grey fungus in thin overlapping layers covers most of the square, over the paving, up the fountain and up the house walls, stopping short of one sunlit corner. A curved line of freshly dug, empty plots runs from that corner, past the edge of the fungus, to the fountain.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

198. h3_bean_row_afternoon_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge from the square (h3_sunflower_square_lidded_afternoon_01). A dead end at the bean plant until it's grown; then the way goes up the stalk to h3_beanstalk_low_01.
   Characters stand: Nobody.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3 finale: The Lid (hub_3_finale_the_lid)
   Contents: A strip of vegetable beds behind a village square, afternoon, but dim under a flat grey ceiling stretched over the rooftops. Rows of bean canes along packed-earth paths. At the top end, a bean plant with stalks as thick as tree trunks has grown over a garden shed and swallowed it. A watering can at its foot.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

199. h3_beanstalk_low_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge from the bean row; the leaves spiral up to leave at the top edge.
   Characters stand: Nobody.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3 finale: The Lid (hub_3_finale_the_lid)
   Contents: High up a giant bean plant, afternoon, dim. Broad bean leaves as big as rugs spiral round a green stalk as wide as a house. Far below, the roofs, beds and walls of a garden village. Pale grey fungus tendrils hang down onto some of the leaves.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

200. h3_beanstalk_high_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge from h3_beanstalk_low_01; leaves at the top edge to the crown (h3_lid_crown_01).
   Characters stand: Nobody.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3 finale: The Lid (hub_3_finale_the_lid)
   Contents: The top of a giant bean plant's stalk, just under a flat grey ceiling that hangs close overhead. Broad leaves as big as rugs spiral round the stalk. Little light. Pale grey fungus in thin overlapping layers covers many of the leaves and hangs in strands from above.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

201. h3_lid_crown_01
   kind: screen · shot: playable · time: afternoon
   Path route: Enters at the bottom edge from h3_beanstalk_high_01. No other exits until the hole is cut.
   Characters stand: Nobody.
   Place: The garden village (hub 3) (garden_village)
   Beats: Hub 3 finale: The Lid (hub_3_finale_the_lid)
   Contents: The crown of a giant bean plant: a wide platform of broad leaves pressed up against the underside of a grey ceiling of fungus, which hangs down in folds and curtains around the edges. Cold and dim. One patch overhead is thinner than the rest and faintly bright.
   Must be visible: The thin, faintly bright patch overhead: where the sword will go.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

### Road: hub 3 to hub 4

202. r34_leave_day_01
   kind: screen · shot: playable · time: day
   Path route: Enters at the bottom edge through the gate from the show ground and leaves downhill at the top edge.
   Characters stand: Nobody.
   Place: The road from hub 3 to hub 4 (road_h3_h4)
   Beats: The road down (hub_4_the_road_down)
   Contents: A narrow gate in a high garden wall stands open onto rough grass, daytime. Beyond the wall the ground falls away downhill toward a wide, darker marsh. A worn path runs from the gate down the slope. Behind, over the wall, the tops of trellises and a show tent.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

203. r34_smoke_trails_dusk_01
   kind: screen · shot: reveal (scale) · time: dusk
   Path route: None: a reveal still of the smoke trails converging, not a playable screen.
   Characters stand: Nobody.
   Place: The road from hub 3 to hub 4 (road_h3_h4)
   Beats: The road down (hub_4_the_road_down)
   Contents: A wide view down a long slope over a marsh at dusk. Thin threads of purple smoke drift in from every direction across the sky, all bending the same way, down into a dark basin far below that is filled with purple fog.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

204. r34_swirl_meadow_dusk_01
   kind: screen · shot: playable · time: dusk
   Path route: Enters at the bottom edge; a fight arena, leaving at the top edge once it's cleared.
   Characters stand: Swirl-eyed creatures, placed in-engine.
   Place: The road from hub 3 to hub 4 (road_h3_h4)
   Beats: The road down (hub_4_the_road_down)
   Contents: A boggy meadow on a slope at dusk, the grass grey at the edges, reeds and dead trees around it. Purple smoke hangs low over the ground. Trampled patches where creatures have been circling.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

205. r34_rim_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the bottom edge and leaves down the steps into the fog at the top edge.
   Characters stand: Nobody.
   Place: The road from hub 3 to hub 4 (road_h3_h4)
   Beats: The road down (hub_4_the_road_down), He's waiting (hub_4_hes_waiting)
   Contents: The rim of a wide basin at night. Rough steps are cut down into the bank, disappearing into thick purple fog that fills the basin below. A few dead reeds along the edge.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

### Hub 4

206. h4_lowmere_overhead_night_01
   kind: screen · shot: layout (map) · time: night
   Path route: None: a layout shot of the whole arena. Steps down from the rim at the bottom; the lock gate left, the ledge for the band right, silt beds across the floor.
   Characters stand: Nobody.
   Place: Lowmere (lowmere)
   Beats: Hub 4: the general (hub_4_the_general)
   Contents: A wide round basin seen from high above at night, its floor of dark drained silt with shallow pools. On one side, an old stone lock gate with a wheel. On the opposite rim, a raised flat ledge. Long low beds of silt run across the floor. Purple fog lies thin over all of it.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.
   Camera words to leave out: "seen from". Shot purpose sets the camera.

207. h4_lowmere_fog_night_01
   kind: screen · shot: playable · time: night
   Path route: Enters at the bottom edge down the steps; the arena has no other exit.
   Characters stand: The general, placed in-engine.
   Place: Lowmere (lowmere)
   Beats: Alone, and losing (hub_4_alone_and_losing)
   Contents: The floor of a drained basin at night, filled with thick purple fog so only a small circle of ground is clear. Dark silt, shallow pools, the outline of a lock gate faint in the fog to one side.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

208. h4_lowmere_battle_night_01
   kind: screen · shot: playable · time: night
   Path route: Same arena as h4_lowmere_fog_night_01: enters at the bottom edge down the steps, no other exit.
   Characters stand: The band on the ledge, Lodgemoor at the lock wheel, the gardeners at the beds, the general in the middle, all placed in-engine.
   Place: Lowmere (lowmere)
   Beats: All three at once (hub_4_all_three_at_once)
   Contents: The floor of a drained basin at night, half covered in shallow water. Lanterns burn along a raised ledge on one rim. An old stone lock gate with a wheel on the other side. Long silt beds across the floor, some with fresh green shoots. Purple fog thinning at the edges.
   Must not be visible: Pip. Any other characters: NPCs are placed in-engine.

## Characters

209. c_firefly_torn
   kind: character
   Record: Firefly (firefly)
   Must show: A firefly, three-quarter view. Small rounded dark body, round tail-light glowing yellow-green, big round eyes, two short antennae, six slender legs. One of her front wings is torn, with a ragged gap through it. A couple of faint bruise marks across her back. She is hovering slightly lopsided.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

210. c_frog_drummer
   kind: character
   Record: The swirl-eyed frog drummer (the_swirl_eyed_frog_drummer)
   Must show: A frog sitting upright behind a short hollow log drum turned on its end. Green skin, wide mouth, big round eyes, webbed hands raised mid-beat over the top of the log.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

211. c_toad_grump
   kind: character
   Record: The toad who won't (toad_who_wont)
   Must show: A toad standing upright with arms folded. Brown warty skin, a heavy brow, wide flat mouth turned down at the corners, small eyes. A tuft of moss stuffed in each ear hole.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

212. c_squirrel_postrunner
   kind: character
   Record: The squirrel post-runner, with a letter from home (the_squirrel_post_runner_with_a_letter_from_home)
   Must show: A squirrel standing upright mid-step. Red-brown fur, a big bushy tail, bright eyes. A leather satchel over one shoulder stuffed with rolled letters. In one paw she holds up a folded letter.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

213. c_tadpoles
   kind: character
   Record: Win the village over (win_the_village_over)
   Must show: Three small tadpoles side by side, each a round dark head with a short wiggly tail and big round eyes.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

214. c_mistle
   kind: character
   Record: Mistle (the_worried_fairy)
   Must show: A tiny person-shaped fairy with a pair of wings on her back. Her wings are damp and slightly crumpled and sag a little, as if never quite dry. Her glow is uneven, bright in one patch and dim in another, mid-flicker. Hands wringing, worried face. Hovering low.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

215. c_bulratha
   kind: character
   Record: Her Moistness Bulratha (her_moistness_bulratha)
   Must show: A large mother frog sitting upright, chin raised, one webbed hand pressed to her chest in distress, looking about. She wears a small woven reed crown.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

216. c_teeterlow
   kind: character
   Record: Mr Teeterlow (mr_teeterlow)
   Must show: A very tall, thin grey heron standing hunched and knock-kneed, neck pulled down into his shoulders, looking at the ground, nervous. A little bag hangs over one wing, holding things that fell out of trees: twigs, a pine cone, an acorn cup, a feather.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

217. c_fennick
   kind: character
   Record: Fennick Glissade (fennick_glissade)
   Must show: A kingfisher standing upright on a stump, wings spread like a conductor mid-flourish, beak raised. A thin reed baton held in one wing tip.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

218. c_nutley
   kind: character
   Record: Chairsquirrel Bramwell Nutley (bramwell_nutley)
   Must show: A plump squirrel standing upright, chest out, paws behind his back. Round his neck, a chain of office made of threaded acorn caps.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

219. c_pellicott
   kind: character
   Record: Treasurer Hazel Pellicott (hazel_pellicott)
   Must show: A thin squirrel standing upright, eyes narrowed, counting on her claws. A small ledger under one arm and a stub of pencil behind her ear.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

220. c_twitch
   kind: character
   Record: Secretary Ondine Twitch (ondine_twitch)
   Must show: A small squirrel standing upright, writing fast with a quill, tail flicking. A long curl of minutes paper trails from her paws to the ground.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

221. c_bog_organ_asleep
   kind: character
   Record: The Bog Organ, whose snoring is the music (the_bog_organ_whose_snoring_is_the_music)
   Must show: A huge ancient creature curled up asleep. Its body is made of tangled reeds and long pale hollow bones. Bone pipes of different lengths stand up from its back like the pipes of an organ. Its large eyes are closed.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

222. c_croaksworth
   kind: character
   Record: Archduke Croaksworth (archduke_croaksworth)
   Must show: A frog standing very upright, nose in the air, his skin a little dull and dry. He wears a lopsided reed crown, slightly bigger than his cousin's.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

223. c_spawnbury
   kind: character
   Record: Grand Duchess Spawnbury (grand_duchess_spawnbury)
   Must show: A frog standing very upright, nose in the air, her skin glossy and dripping wet. She wears a reed crown with a water lily stuck in it, slightly bigger than her cousin's.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

224. c_lodgemoor
   kind: character
   Record: Bartholomew Lodgemoor (bartholomew_lodgemoor)
   Must show: An old beaver standing upright, a little stooped, grey round the muzzle, a broad flat tail, worn front teeth. A big iron key ring hangs on a cord round his neck.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

225. c_the_clog
   kind: character
   Record: The Clog (the_clog)
   Must show: A huge blob of glossy purple-black sludge wrapped round and through a big wooden sluice gate it has swallowed: planks, iron bands and a crank wheel show through the sludge. Small glowing purple eyes scattered across it.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

226. c_stilt_licker
   kind: character
   Record: The stilt-lickers (stilt_lickers)
   Must show: A small purple-black sludge creature about the size of a rat, clinging to a short length of wooden stilt with four sucker-tipped legs, a long tongue licking the wood. A bite-shaped notch in the stilt where it has been eating. Two small glowing purple eyes.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

227. c_fitchwell
   kind: character
   Record: Judge Ermine Fitchwell (judge_ermine_fitchwell)
   Must show: A stoat standing very upright, long thin body, short legs, black tip to his tail, chin up, eyes narrowed and suspicious. A huge thick rulebook held open in both paws.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

228. c_hargreaves
   kind: character
   Record: Gastropod Hargreaves, Esquire (gastropod_hargreaves)
   Must show: A large slug, front end raised, earnest eyes on stalks, a tiny satisfied smile. He wears a neat little bow tie.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

229. c_shellingham
   kind: character
   Record: The Venerable Shellingham (venerable_shellingham)
   Must show: A very old tortoise sitting perfectly still, deeply wrinkled neck, cloudy calm eyes, a worn and chipped shell.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

230. c_murk_blob
   kind: character
   Record: Murk forces (murk_forces)
   Must show: A wobbling knee-high lump of glossy purple-black sludge, partly see-through, with things it has swallowed suspended inside it: an old boot, a teacup, a fish skeleton and a single lily pad. A wide lopsided mouth full of mismatched flat teeth that look like they came from several different animals. Six small glowing purple eyes in no particular arrangement. A dribble running down one side.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

231. c_murk_blob_stack
   kind: character
   Record: Murk forces (murk_forces)
   Must show: A tall wobbling tower of five purple-black sludge blobs stacked on top of each other and partly melted together. Each blob has its own lopsided mouth of mismatched flat teeth and its own scatter of small glowing purple eyes, all looking in different directions. Swallowed objects float inside the sludge: a spoon, a wooden bucket, a garden gnome's hat. The bottom blob is squashed flat and sweating sludge.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

232. c_murk_brute
   kind: character
   Record: Murk forces (murk_forces)
   Must show: A huge hulking creature made of thick purple-black sludge in the shape of a hunched gorilla, wearing a half-dissolved upturned rowing boat on its head like a helmet. Its fists are great clumps of swallowed rocks and tree roots held together with sludge. A row of glowing purple eyes runs down its spine instead of on its face; its face is a smooth blank lump with a single small mouth. A broken oar is stuck through one shoulder. Sludge drips from its knuckles.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

233. c_murk_brute_reed
   kind: character
   Record: Murk forces (murk_forces)
   Must show: A huge hunched gorilla-shaped mass of purple-black sludge with a whole clump of reeds, cattails and a dead tree stump growing out of its back, a frog-shaped hollow in its chest where something escaped. Its arms are so long its knuckles drag. A dozen glowing purple eyes peer out from among the reeds on its back. Its mouth is a long horizontal slit across its stomach.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

234. c_murk_wraith
   kind: character
   Record: Murk forces (murk_forces)
   Must show: A very tall thin floating shape of purple-black smoke and sludge with no legs, its lower half trailing into wisps. Eight long thin arms like heron necks, jointed in too many places. From one bony finger dangles a stolen seed-pod lantern on twine, glowing purple instead of its normal colour. Its head is a hollow hood with nothing inside but two glowing purple eyes set far too close together.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

235. c_murk_wraith_choir
   kind: character
   Record: Murk forces (murk_forces)
   Must show: A tall floating column of purple-black smoke and sludge with no legs, its lower half trailing into wisps. Its body is made of five hollow faces stacked one above the other like a totem pole, each with a wide-open round mouth as if singing, each with a single glowing purple eye. Thin wispy arms trail from the sides like ribbons. One of the mouths has a reed pipe stuck in it sideways.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

236. c_general_p2
   kind: character
   Record: The general (the giant warrior) (the_general)
   Must show: A giant shroom warrior standing full height: a broad brown mushroom cap, scarred, rusty armour, a spiked mace held lowered. Burn scars across his cap and armour from the blast.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

## Items, props and pickups

237. p_ice_cream_tub
   kind: item
   Belongs to: Ice cream (ice_cream)
   Must show: A round ice cream tub with a lid, plain with no label, a little frost on its side.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

238. p_fresh_reed
   kind: item
   Belongs to: Win the village over (win_the_village_over)
   Must show: A single long fresh green reed with a thick hollow stem, cut cleanly at one end.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

239. p_instrument_string
   kind: item
   Belongs to: Win the village over (win_the_village_over)
   Must show: A long coiled shiny instrument string with a small knot at one end and a few bits of twig and moss caught in the coil.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

240. p_lily_drum_skin
   kind: item
   Belongs to: Win the village over (win_the_village_over)
   Must show: A giant round lily leaf, dried flat and stiff like a drum skin.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

241. p_bunting_piece
   kind: item
   Belongs to: Win the village over (win_the_village_over)
   Must show: A short string of triangular cloth bunting in mixed colours, five flags long, slightly muddy.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

242. p_crate_of_pots
   kind: item
   Belongs to: Win the village over (win_the_village_over)
   Must show: A wooden crate piled high with clay pots, metal pans and ladles poking out of the top at different angles.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

243. p_seed_pod_lantern
   kind: item
   Belongs to: Monarch's Wallow village (monarchs_wallow_village)
   Must show: A hanging lantern made from a large dried seed pod with small holes cut in it, glowing from inside, on a short loop of twine.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

244. p_letter_peach
   kind: item
   Belongs to: The squirrel post-runner, with a letter from home (the_squirrel_post_runner_with_a_letter_from_home)
   Must show: A folded paper letter, sealed with a blob of wax, slightly crumpled. Handwritten on the front: "For a peach on legs".
   Isolated, full body, whole and unobstructed: the source for a 3D model.
   Text on screen: "For a peach on legs" (exact wording; painted in or overlaid is the planning room's call)

245. p_crank_handle
   kind: item
   Belongs to: The stilt village (hub 2) (stilt_village)
   Must show: A heavy iron crank handle, L-shaped, with a square socket at one end and a worn wooden grip at the other.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

246. p_oar
   kind: item
   Belongs to: The stilt village (hub 2) (stilt_village)
   Must show: A single wooden rowing oar, its blade chipped at one corner and a strip of rope wrapped around the handle.
   Isolated, full body, whole and unobstructed: the source for a 3D model.

## Cinematics

247. fb_chase_day_01
   kind: cinematic · time: day
   What happens: A meadow at the edge of a small village, daytime. A freestanding ornate door with a frame of lit round light bulbs, gold trim and red velvet panels stands open on its own in the grass, and bright white light pours out of the doorway. Pip runs toward the open door, upright on two legs, a polka-dot knapsack on a stick over his shoulder. A few metres behind him a firefly flies after him with her tail-light glowing bright, front legs reaching out.
   In shot: Pip (pip), Firefly (firefly), The knapsack (knapsack)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

248. fb_vanish_day_01
   kind: cinematic · shot: reveal (scale) · time: day
   What happens: A freestanding ornate door in a grassy meadow, daytime, frame lined with lit round bulbs, gold trim, red velvet panels. The doorway is filled with swirling white light. Pip, polka-dot knapsack on a stick, is halfway through the doorway, his back half and ball tail still visible, the rest swallowed by light. Just behind him a glowing firefly lunges forward with her front legs outstretched, a hand's width from his tail.
   In shot: Pip (pip), Firefly (firefly), The knapsack (knapsack)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

249. fb_jammed_day_01
   kind: cinematic · time: day
   What happens: A freestanding ornate door in a grassy meadow, daytime, now shut. Half the round light bulbs on its frame are dark and the others are flickering. The door handle is bent. A firefly with a glowing tail-light is pressed against the closed door, all six legs pushing on the red velvet panel, wings spread wide. A few scuff marks on the grass in front of the door.
   In shot: Firefly (firefly)

250. fb_firefly_arrives_night_01
   kind: cinematic · time: night
   What happens: Dark marshland at night, flat and wide, reeds and black pools, thin mist on the water. Hanging in the air above a pool is an upright split of white light, the shape of a doorway, with no door or frame. A firefly tumbles out of the light head over tail, her tail-light glowing. No moon. A line of low hills far away on the horizon.
   In shot: Firefly (firefly)

251. fb_firefly_murk_night_01
   kind: cinematic · time: night
   What happens: Dark marshland at night. A firefly flies low over black water between tall reeds. Thick purple-black sludge-like tendrils rise out of the pools on both sides and curl toward her, and faint wisps of her light are being pulled off her tail into them. Her tail-light is down to a faint flicker. Her wings are ragged.
   In shot: Firefly (firefly), Murk (murk)

252. fb_firefly_murk_night_02
   kind: cinematic · shot: layout (map) · time: night
   What happens: Marshland at night seen from high above. A maze of black pools and reed beds. Patches of purple-black sludge sit in many of the pools, some with tendrils reaching up. In the middle of the frame a single tiny point of faint yellow-green light, a firefly, crosses between them. No other light anywhere.
   In shot: Firefly (firefly), Murk (murk)
   Camera words to leave out: "seen from", "middle of the frame". Shot purpose sets the camera.

253. h1_barrow_start_afternoon_01
   kind: cinematic · time: afternoon
   What happens: A start line of painted planks on a muddy race track at the edge of a village in a marsh, afternoon. A banner on two poles above the line reads "BARROW RACE". Three wooden wheelbarrows wait at the line. Pip sits in the middle barrow, gripping its front edge and leaning forward. Frogs, squirrels and toads in small wooden stands along the track, cheering.
   In shot: Pip (pip)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.
   Text on screen: "BARROW RACE" (exact wording; painted in or overlaid is the planning room's call)

254. h1_barrow_finish_win_afternoon_01
   kind: cinematic · time: afternoon
   What happens: A finish line of painted planks on a muddy race track at the edge of a village in a marsh, afternoon, with bunting on two poles. A wooden wheelbarrow has just crossed the line with its front wheel in the air. Pip is standing up in it with both arms raised. Frogs, squirrels and toads in the stands throw their hats.
   In shot: Pip (pip)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

255. h1_barrow_finish_loss_afternoon_01
   kind: cinematic · time: afternoon
   What happens: A muddy race track just short of a finish line of painted planks at the edge of a village in a marsh, afternoon. A wooden wheelbarrow is stuck nose-down in a deep puddle, its wheel spinning in the air. Pip is sitting in the puddle beside it covered in mud, grinning. Two other barrows are past the line. Frogs, squirrels and toads in the stands laughing and clapping.
   In shot: Pip (pip)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

256. h1_organ_rears_night_01
   kind: cinematic · shot: reveal (scale) · time: night
   What happens: A village courtyard at night. In the middle of a very shallow pond, a huge creature that was lying asleep in the water is rearing up onto its legs, water streaming off its belly. Its body is made of tangled reeds and long pale hollow bones, with bone pipes of different lengths standing up from its back like an organ, purple mist bursting from them. Its two large eyes are open with purple swirls in them. On the flagstones at the pond's edge in the foreground Pip stands with his knapsack on a stick, looking up. A firefly with one torn wing hovers beside him, glowing.
   In shot: The Bog Organ, whose snoring is the music (the_bog_organ_whose_snoring_is_the_music), Pip (pip), Firefly (firefly), The knapsack (knapsack)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.
   Camera words to leave out: "in the foreground", "looking up". Shot purpose sets the camera.

257. h1_organ_wrong_tune_night_01
   kind: cinematic · time: night
   What happens: A village courtyard at night. In the middle of a very shallow pond a huge creature of reeds and pale hollow bones stands swaying on its legs in the water, purple mist bursting from its bone pipes. Its eyes have purple swirls. The village lanterns are dark. Lumpy purple-black sludge creatures crawl across the flagstones around the pond. Pip stands at the pond's edge with a glowing firefly beside him.
   In shot: The Bog Organ, whose snoring is the music (the_bog_organ_whose_snoring_is_the_music), Pip (pip), Firefly (firefly), Murk forces (murk_forces)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

258. h1_organ_back_in_time_night_01
   kind: cinematic · time: night
   What happens: A village courtyard at night. Every seed-pod lantern around the courtyard is lit again. Frogs, squirrels, toads and fairies stand around the edge of a very shallow pond playing reed pipes, log drums and strings, and a grumpy toad stamps his foot. In the middle of the pond a huge creature of reeds and pale hollow bones is lying back down in the shallow water, which laps around its belly and legs, its eyes half-closed and clear, the last wisps of purple mist leaving its pipes. Pip stands at the water's edge with a glowing firefly beside him.
   In shot: The Bog Organ, whose snoring is the music (the_bog_organ_whose_snoring_is_the_music), Pip (pip), Firefly (firefly), The swirl-eyed frog drummer (the_swirl_eyed_frog_drummer)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

259. h3_lid_closes_afternoon_01
   kind: cinematic · time: afternoon
   What happens: A sunlit village square with a dry stone fountain and a curved line of tall sunflowers. Beyond the garden walls, pale grey fungus spills over the crown of a big old tree and spreads across the sky, roof to roof, until it closes overhead. Pip, a firefly and a stoat in a judge's collar look up.
   In shot: Pip (pip), Firefly (firefly), Judge Ermine Fitchwell (judge_ermine_fitchwell)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

260. h3_sun_through_lid_afternoon_01
   kind: cinematic · time: afternoon
   What happens: Pip sits on top of an enormous bean plant high above a walled garden village, in full sun, a firefly glowing on the end of his nose. Around him a torn grey ceiling shrivels away from the light, and dry grey flakes drift down over the roofs, a show tent and a square of sunflowers.
   In shot: Pip (pip), Firefly (firefly)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

261. h4_general_waits_night_01
   kind: cinematic · shot: reveal (scale) · time: night
   What happens: A drained basin at night filled with purple fog. The fog parts in the middle to show a huge mushroom warrior with a scarred brown cap, rusty armour and a spiked mace, standing in the silt, purple smoke coiling round the mace and into him. At the top of rough steps on the rim in the foreground, Pip stands with his knapsack on a stick, and a firefly with one torn wing glows beside him.
   In shot: The general (the giant warrior) (the_general), Pip (pip), Firefly (firefly)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.
   Camera words to leave out: "in the foreground". Shot purpose sets the camera.

262. h4_help_arrives_night_01
   kind: cinematic · time: night
   What happens: The rim of a drained, fog-filled basin at night. Along the rim a band starts to play, lanterns lighting: a kingfisher leading, a frog on a hollow log drum, squirrels and fairies with reed pipes. On the water by an old lock gate, a cargo barge with two frogs in fine clothes arguing at the bow and an old beaver holding a large iron key. Along the far rim, a stoat in a judge's robe holding a rulebook, with villagers carrying seed sacks. Below them in the silt, Pip and a dim firefly look up.
   In shot: Fennick Glissade (fennick_glissade), The swirl-eyed frog drummer (the_swirl_eyed_frog_drummer), Archduke Croaksworth (archduke_croaksworth), Grand Duchess Spawnbury (grand_duchess_spawnbury), Bartholomew Lodgemoor (bartholomew_lodgemoor), Judge Ermine Fitchwell (judge_ermine_fitchwell), Pip (pip), Firefly (firefly)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

263. h4_general_twitch_night_01
   kind: cinematic · shot: insert (close detail) · time: night
   What happens: Close on a huge mushroom warrior's head and shoulders at night, scarred brown cap, rusty armour. He has stopped dead mid-swing, mace raised, head cocked to one side as if listening. Purple fog around him.
   In shot: The general (the giant warrior) (the_general)

264. h4_general_escapes_night_01
   kind: cinematic · time: night
   What happens: A drained basin at night. A huge beaten mushroom warrior drags the purple fog round himself like a cloak, and the whole bank of fog rolls up and over the rim and away across the marsh, leaving the basin clear. Pip stands in the silt with a sword lowered, watching it go, a firefly glowing beside him.
   In shot: The general (the giant warrior) (the_general), Pip (pip), Firefly (firefly)
   Pip in shot: allowed, Pip may appear in any cinematic (Mike, 8 Dec; docs/DECISIONS.md). Pip's look: his character record plus the reference image in the game project.

## Held back: states

Variants made by editing their source image. Parked on the board until the slice needs them.

- m1_frog_log_afternoon_02: "gone wrong" of m1_frog_log_afternoon_01. Make the small pale lights in the reeds uneven: some bright, some dim, two out completely. Add a faint purple tint to the mist close to the log.
- m1_toad_house_dusk_01: "dusk" of m1_toad_house_afternoon_01. Change the time to dusk. Light the distant village with many small hanging lights.
- h1_after_courtyard_dawn_01: "restored" of h1_courtyard_day_01. Change the time to dawn. Add a fresh flower garland over one bone pipe, festival bunting half taken down and folded on the flagstones, lanterns glowing faintly, and mist on the marsh beyond the huts.
- h1_hyp_courtyard_night_01: "hypnotised" of h1_courtyard_night_01. Put out every lantern and leave a few hanging broken. Make the creature in the pond rise up onto its legs, standing in the shallow water, eyes open with purple spiral swirls, purple mist venting from its bone pipes. Tint the pond water faintly purple. Darken the hut windows.
- h1_hyp_lane_night_01: "hypnotised" of h1_lane_washing_dusk_01. Change the time to night. Put out every lantern and window. Add low purple mist rolling along the ground at ankle height, doors left open, and a purple glow at the end of the lane with the silhouette of a huge creature standing in the courtyard.
- h1_hyp_bandstand_night_01: "hypnotised" of h1_bandstand_day_01. Change the time to night. Put out the lanterns. Scatter the instruments dropped across the floor, hang torn streamers from the roof, and add purple-black sludge creeping up one post. Faint purple light from the courtyard.
- h1_hyp_festival_night_01: "wrecked" of h1_festival_night_01. Wreck the festival: tip the stalls over, tear the awnings, scatter prizes, snap the bunting into the pond, break the rope barrier, trample a flower garland at the water. Put out every lantern. Add a purple glow rising from the pond.
- r12_fork_dusk_01: "dusk" of r12_fork_morning_01. Change the time to dusk. Add two thin trails of purple smoke crossing the sky, heading the same way.
- r12_flats_high_afternoon_01: "high water" of r12_flats_low_morning_01. Bring the water in: flood the flats with calm water up to the highest marks on the posts, so only their tops show. Float the boats upright, tied to the posts. Leave a line of flat stepping stones just above the surface. Change the time to afternoon.
- h2_beached_lane_dusk_01: "dusk" of h2_beached_lane_morning_01. Change the time to dusk. Light a few windows high above the ground, and add long stilt shadows across the mud.
- h2_restored_sluice_day_01: "restored" of h2_sluice_house_day_01. Clean all the sludge off. Set the waterwheel turning, open all three sluice gates with water flowing evenly through them, and string bunting along the roof gantry.
- h2_pair1_high_day_01: "high water" of h2_pair1_low_day_01. Fill the channel with deep calm water so the rowing boat floats high, right beside the platform, with the rope ladder reaching down into it.
- h2_pair2_high_day_01: "high water" of h2_pair2_low_day_01. Fill the gap with water so the tethered log floats up level with the walkways and bridges the gap. The stone path on the bottom is now deep underwater and out of sight.
- h2_barge_afloat_day_01: "afloat" of h2_barge_stuck_day_01. Raise the water to just under the quay's edge. The barge floats level, clear of the mud, its mooring ropes slack. The cracked mud is gone under the water.
- h2_halfway_path_high_afternoon_01: "high water" of h2_halfway_path_afternoon_01. Raise the water over the path. Only the tops of the stones show; the ladders stand in water.
- h2_halfway_path_low_afternoon_01: "low water" of h2_halfway_path_afternoon_01. Lower the water far below the path. The path stands up on its stones over steep banks of sludge on both sides.
- h2_listing_houses_straight_day_01: "straightened" of h2_listing_houses_day_01. The three huts stand straight again. The stilts are still thin where they were gnawed.
- r23_fork_dusk_01: "dusk" of r23_fork_morning_01. Change the time to dusk. Add two thin trails of purple smoke crossing the sky, heading the same way.
- r23_a_orchard_dusk_01: "dusk" of r23_a_orchard_morning_01. Change the time to dusk with long orange light between the trees.
- r23_c_terraces_top_dusk_01: "dusk, from the top" of r23_c_terraces_morning_01. Change the time to dusk. Add a view from the top of the steps: a long high garden wall covered in vines on the skyline ahead.
- r23_vine_gap_grown_day_01: "grown" of r23_vine_gap_day_01. Make the vine green and thick, grown right across the ditch from the near stake to the far stake, forming a bridge with a flat woven top. Make the watering can wet with water dripping from its spout.
- r23_d_overgrown_cart_night_01: "night" of r23_d_overgrown_cart_day_01. Change the time to night. Make the purple veins in the stalks glow faintly.
- r23_d_camp_dawn_01: "dawn" of r23_d_camp_night_01. Change the time to dawn. Make the fire cold with a thin line of smoke still rising. Add mist over the marsh below.
- h3_show_ground_ready_day_01: "show-ready" of h3_show_ground_day_01. Hang the bunting round the tent. Fill the tables with entries: jars, vegetables, flowers, a cake under a cloth, a few with rosettes. The wilted beds are green again, the stains gone.
- h3_vine_ditch_grown_day_01: "grown" of h3_vine_ditch_day_01. The vine has grown thick and green across the ditch from the near stake to the far stake, its stems woven flat on top into a bridge with a rail of twisting tendrils. Roots have cracked the clay pot.
- h3_greenhouse_pruned_day_01: "pruned" of h3_greenhouse_overgrown_day_01. The vines across the nearer door are cut back to stumps and the door stands open. Cut stems lie in a heap on the path.
- h3_marrow_prize_afternoon_01: "prize" of h3_marrow_patch_afternoon_01. The marrow is three times the size, long and evenly striped, the straw flattened under it. The show label now has a rosette pinned to it.
- h3_marrow_overgrown_afternoon_01: "overgrown" of h3_marrow_patch_afternoon_01. The marrow has grown huge and out of shape, its vine wrapped through the shed, which has caved in under it. Purple-black stains on the soil round the bed.
- h3_sunflower_square_lit_afternoon_01: "lit" of h3_sunflower_square_afternoon_01. A line of tall sunflowers stands in the plots, each head turned toward the next. Sunlight reaches the fountain, and the fungus has shrunk back from the lit ground.
- h3_sunflower_square_lidded_afternoon_01: "lidded" of h3_sunflower_square_lit_afternoon_01. The sky over the square is gone behind a flat grey ceiling and the light is dim. The sunflowers hang their heads, and the fungus has crept back over the paving.
- h3_bean_row_grown_afternoon_01: "grown" of h3_bean_row_afternoon_01. The bean plant has shot straight up out of frame into the grey, with broad leaves spiralling round its stalk like steps.
- h3_lid_crown_cut_01: "cut" of h3_lid_crown_01. A long slit in the grey overhead, with sunlight pouring through onto the leaves and the grey curling back from its edges.
- h4_lowmere_flooded_night_01: "flooded" of h4_lowmere_battle_night_01. Water deep across the floor; the lock gate open.
- h4_lowmere_drained_night_01: "drained" of h4_lowmere_battle_night_01. No water; vines grown thick along the beds; the lock gate shut.
- c_firefly_bright: "bright" of c_firefly_torn. Wing mended, no bruises, tail-light glowing bright; hovering level.
- c_firefly_dim: "dim" of c_firefly_torn. Tail-light almost out, tired eyes, drooping antennae; sitting on the ground instead of hovering.
- c_frog_drummer_swirl: "hypnotised" of c_frog_drummer. A purple spiral swirl in each eye; hands resting on the drum.
- c_mistle_steady: "steady" of c_mistle. Glow steady and even all over, calm face, hovering level; wings still damp.
- c_bog_organ_swirl: "hypnotised" of c_bog_organ_asleep. Reared up, eyes open with purple spiral swirls, purple mist from the tops of the pipes.
- c_lodgemoor_swirl: "hypnotised" of c_lodgemoor. A purple spiral swirl in each eye, slack face, paws hanging.
- c_the_clog_drained: "drained" of c_the_clog. Shrunk and sagging, slumped over the gate, eyes drooping, more of the gate showing.
- c_the_clog_bloated: "bloated" of c_the_clog. Swollen to bursting, skin stretched thin and shiny, the gate's planks straining, eyes squeezed into slits.
- p_ice_cream_tub_open: "open" of p_ice_cream_tub. Lid off and propped against the side, filled to the top with ice cream.
- p_seed_pod_lantern_dark: "out" of p_seed_pod_lantern. Unlit and dark.
