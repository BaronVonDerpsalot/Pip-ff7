# Christmas plan: Prologue plus all of Wickwater

Order and dependencies only. No day-by-day estimates and no time guesses, by the user's choice (19 Dec). The board is the status; this file is the shape of the work. Goal and scope: `docs/BRIEF.md` "Delivery", DECISIONS 2026-12-18 (Christmas goal, 3D-first, Prologue shape). Milestone: "Christmas: Prologue + Wickwater (25 Dec)" on the Linear project "Pip FF7".

Done when: the user has played the Prologue and all of Wickwater (6 districts, 69 scenes in the board plan) start to end on the pad, in the web build, and said yes; then Christine gets the link.

## Checkpoints, in order

Each checkpoint unlocks the next. Issue ids are where the work lives; they are not a schedule.

1. **The 3D toolkit is settled.** Look decided (THE-177, THE-193 shader picks), ground tiles, foliage, house kit and polycount (THE-181, 182, 185, 190, 180), one shared scene builder that reads board specs (THE-178). Unlocks: every square after the first, and anything that places buildings or props.
2. **One district proven.** Lantern Market (THE-196) is the test: five squares, streets, gates, painted-interior doors. It must hold frame rate and memory on the user's PC and show streaming at the seams. Unlocks: the size targets becoming firm (DECISIONS 2026-12-19), and a recipe other district threads copy.
3. **Story works in a square.** One conversation, one cutscene, one quest step in Lantern Market (THE-197), then the quest structure and a clone recipe (THE-173). Unlocks: quest and villager content for the other five districts (THE-165).
4. **The user's 3D checkpoint (THE-160).** The user judges at least three Wickwater squares walkable in 3D. This is the gate for committing to full 3D: pass means build the remaining districts in 3D; fail means the Prologue plus the ready 3D squares ship, with the 10 painted Wickwater scenes on main filling the gaps (plan B).
5. **Remaining districts, one thread each.** Organ Courtyard, Reed Row, Bandstand Green, Committee Hall and the Steam Baths, each following the Lantern Market recipe. Needs 1, 2 and 3. Districts do not depend on each other except through gates, so they can run in parallel.
6. **Joined world.** Every square joined to its neighbours and the region exits (THE-70), the way on to Tidesend ending in a finished "to be continued" card. Needs enough of 5 to join.
7. **Prologue complete in parallel with 5.** The fakeout (THE-88, needs the user's Pip level picks, THE-108), the trimmed marsh (THE-157), the short boxed-in overworld (THE-172). The Prologue hands Pip to Wickwater's chokepoint, so it only needs 6 for the final hand-off.
8. **Content pass.** Villagers, minimum lines, music per district, the gate (THE-165, THE-176) and minigame spots (THE-192) in every district. Needs the districts to exist.
9. **Web build with Wickwater and the unlock switch (THE-166), then hosting for Christine (THE-167).** Needs 6 and 7. Build size is the risk here (below), so a size check starts as soon as the first district is in, not at the end.
10. **The user's play-through (THE-162, THE-168), the fix list (THE-169), then the test on Christine's device (THE-170).** Each only starts once the one before has finished; nothing new goes in during the fix step.
11. **Sign-off (THE-171).** The user's yes, then Christine gets the link.

## What unlocks what

- Look and kit (1) block all squares. If the look slips, everything slips, so it is the thing to settle first and not keep reopening.
- Lantern Market (2) is the proof for sizes, streaming and the district recipe. Until it passes, the other districts shouldn't start building.
- Story scripting (3) blocks content for all districts, but not the geometry, so geometry and story can run side by side once each exists once.
- The user's checkpoint (4) is the one decision that changes the plan's shape.
- Build size and hosting (9) block everything after them, including the play-throughs. They need an early dry run, not a late one.
- Everything after 9 is the user's time, which is the scarcest input and cannot be parallelised.

## What to cut first if things run short

In this order, stopping as soon as the list fits:

1. The physical NES cartridge (the hidden controller button is the blow).
2. Painted-interior doors beyond the ones the quests need; the remaining interiors can stay closed.
3. Minigame spots beyond a few per district (THE-192 has twelve).
4. Side quests and the barrow race; keep the main quest in each district.
5. Music per district: fall back to fewer tracks shared across districts.
6. Fewer 3D squares per district: the painted scenes on main fill the gaps (plan B, already agreed).
7. Never cut: the fakeout, the trimmed Prologue, a finished "to be continued" card, the user's play-through, the test on Christine's device.

## Biggest risks

1. **District count.** Six districts and 69 scenes is far more than the one district proven so far. Mitigation: one recipe, small single-district threads, the shared scene builder, and plan B at the checkpoint. Watch for each district taking longer than Lantern Market did; that is the early signal to cut squares.
2. **Story working in 3D squares.** Everything so far was written for painted screens with fixed cameras. Talk triggers, cutscenes, blockers and chokepoints may behave differently with a free camera. Mitigation: THE-197 is deliberately early and narrow; do not mass-produce quests until it passes.
3. **Web build size, about 320 MB.** The slice build was 84 MB (`docs/recipes/delivery.md`); Wickwater's 3D models and 10 painted scenes plus interiors push it to roughly 320 MB. Risks: slow first load on Christine's connection, browser memory limits, and hosting caps (the artifact route splits files at 32 MiB). Mitigation: measure early; shrink textures and polycount (THE-185 is already on it); load districts on demand rather than all at once; strip anything `release.json` doesn't open. Decide the host before the build is large.
4. **Prologue's 3D stretch.** The short boxed-in overworld (THE-172) is a new kind of scene, and the full overworld is post-Christmas. Mitigation: keep it deliberately tiny, one path to the chokepoint; if it is late, a painted or card transition replaces it.
5. **Web performance of live 3D.** PC is the target and web is a bonus (DECISIONS 2026-12-18), but Christine plays in a browser. A frame-rate and memory check in the web build, not only the PC build, is needed before the play-through.
6. **The user's judging time.** Checkpoint, play-throughs and fix list all need the user. Batch what needs his eyes into review packs (`docs/recipes/review-pack.md`) instead of one-off asks.
7. **RunPod volume.** It is deleted if the balance lapses (THE-14); the interiors and any repaint depend on it.

## Not part of this plan

Battles, the full 3D overworld, minimap, side spots and later regions' content: "Post-Christmas: Battles + 3D overworld". Nothing there starts before Christmas work is done (DECISIONS 2026-12-18).
