# The general's boss fight: paused before any build, 2026-12-21

Thread 8 of `docs/plans/christmas-plan.md`. The user paused it so the quota goes on polishing the fakeout, prologue and chapter 1. Only reading was done: no code, no tests run, no Linear issue claimed or made. This branch holds this note and nothing else.

## What I found (read from the code on main at da92ccf)
- **The three phases exist only as separate plain fights.** `data/battle/groups/lowmere_general_p1` to `p3` and their foe files are in the lab's list. Nothing in `scripts/` reads `next_group`, so winning phase 1 just ends the fight, although `set_pieces.json` says the loader chains them.
- **None of the special rules exist** (lamps, water level, vines and Bind, mend between phases, scripted escape). They are listed under `the_general` in `data/battle/set_pieces.json`, with a `needs_code` list.
- **The farts and moves the phases lean on are stand-ins.** Oompah, Tide-turner, Compost cloud, Lantern buoy and Sunbeam carry a `new_effect` that no script reads; they play as plain damage, stink, light or heal.
- **The lab fights at the wrong level.** `Combat.reset_lab()` starts Pip at level 1 and the general is built for level 14. The scaling in `tools/battle_scale.py` (damage per level, EXP curve, boss scaling) is not ported to `combat.gd`.
- **The general would stand stiff.** His foe files use `look.model`, and `CombatFoeLive3D.play()` does nothing for a plain model. His `.glb` has a skin and one animation, so try him as a `kit` creature to get the shared clips.
- **The plans disagree on when help arrives.** The story beats (B49 to B51) and `main-quest-chain.md` have Pip alone and losing in phase 1, then the helpers arriving in phase 2. `set_pieces.json` gives phase 1 the music and lights without mentioning helpers.
- **Builds:** `export_presets.cfg` leaves out `assets/creatures/*` and does not include `data/battle/*.json`, so battles can't run in a build as it stands. Thread 1 is changing the creature rule; check that adding battle data doesn't put this fight in the gift.

## Left (in order)
1. Finish the parts of `battle-core-2026-12-17.md`'s "Left" list that this needs: look at the probe's screenshots, port the scaling, let the lab set Pip's level.
2. Chain the phases in one fight: `next_group`, the mend, no victory screen until the last one.
3. Phase 1, then the helpers arriving, then phases 2 and 3 and the escape.
4. Test: extend `tests/test_battle.gd` and `tools/battle_probe/`, then the user plays it in the lab.

## Suggested shape (mine, the user hasn't seen it)
Phase 1 is Pip and Firefly alone, and ends when the general is worn down or Pip is nearly beaten, so losing is part of the story. The helpers then arrive, and each works one mechanic: the band the lamps, Lodgemoor the water, Fitchwell's gardeners the vines.

## Set up on a cloud machine
Godot 4.7.2 from `godot-builds` on GitHub imported the project with no errors. The import leaves untracked `.import` files behind; don't commit them.
