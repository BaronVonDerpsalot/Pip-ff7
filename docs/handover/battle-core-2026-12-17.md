# Battle core (THE-148): handover, 2026-12-17

Written in a hurry because quota ran out. The work is committed and pushed, not merged (the user said not to merge for now).

## Where
- Branch `claude/project-thread-57dju4` on BaronVonDerpsalot/Pip-ff7. It already has main merged in up to PR 219.
- PR: opened as a draft from that branch (link in the thread). THE-150's roster (PR 223) is stacked on this branch and retargets when this merges.
- Linear: THE-148 is In Progress, claimed by Code. Not set Done: it needs the user's eye in Godot.

## Done
- Data-driven battle: `data/battle/` (foes, groups, farts, items, Firefly's moves) read by `scripts/combat/battle_data.gd`; format in `docs/recipes/battle-data.md`; `BattleData.problems()` checks it.
- `scripts/combat/combat.gd` is the switchboard (`Combat.begin(group_id, return_to)`), all tunable numbers, progress in `GameState` (lab has its own).
- `scripts/combat/turn_fight.gd` rewritten: up to 3 foes with a target pointer, Firefly with her own gauge and Light (Glow, Flash, Soothe), Pip's Feed (R1), Run (L1; groups with `can_run: false` refuse), FP naming, Pip can be down while lit Firefly fights on and revives him with Pong salts, game over when Pip is down and Firefly dim or absent (`Combat.game_over()` loads the newest save, or the title), data-driven treats (heal, FP, Light, relight, cure, revive, buffs, thrown slow/stop), fart timing hook `_fart_timing()` returning "good" (THE-152), level cap 30.
- Battle lab (`scenes/combat/battle_lab.tscn`) is the test scene: any group, Firefly toggle, the lab's own progress.
- Input actions `battle_feed` and `battle_run` added through Godot itself (a headless script calling ProjectSettings.save(); diff is only the two blocks). Back uses the existing `cancel`.
- Tests: `tests/test_battle.gd`, 14 pass headless, including a full autopilot fight (3 foes plus Firefly). Autopilot is `Combat.autopilot`.
- Screenshot probe `tools/battle_probe/` (xvfb, see below). It ran and wrote 14 shots to /tmp/shots, which I did NOT get to look at.

## Left
1. Look at the screenshots (layout of the bottom windows with three foes and Firefly's row, target pointer, the Firefly model's size and place near (1245, 600), glow, game over). Expect layout fixes; none have been judged.
2. Run the whole test suite (only `only=battle` was run) and fix anything the changes broke (CombatFoe, combat spike scene, `lines/menu.cfg` untouched).
3. The user must judge by eye or feel in Godot: the fight itself, Firefly, Feed, target picking. Issue goes to the user, not Done.
4. Port THE-150's scaling (foe_stats, exp_for, flee rule, boss scaling) once PR 223 is in; its items.json uses the key `gas` where the loader now reads `fp`. Reconcile (rename in one place).
5. Not done: Sniff command, difficulty setting, Options for Active/Wait and timing, pause menu "wind" to FP rename (`lines/menu.cfg`, `inventory.gd`), sicker/toxic foe deaths, real fart animations (THE-152), Firefly's Limit "sparkler".
6. `export_presets.cfg`: needs `data/battle/*.json, data/battle/*/*.json` in include_filter, and `assets/creatures/*` is excluded from exports today, so foes would not show in a build. Not changed.

## Decisions pending
- Pip starts every fight at full HP and FP (spike behaviour). Carry-over would be harsher with classic game over. Recommend full; the user hasn't been asked.
- Treat names are placeholders; battle items use their own ids, separate from the pause menu's `marsh_berry`/`bog_mint`.

## Run and test
- Godot 4.7.2: Linux zip from github.com/godotengine/godot-builds (`docs/recipes/godot.md`). `godot --headless --import --path .` first.
- Tests: `godot --headless --path . res://tests/run_tests.tscn -- only=battle` (about 90 s).
- Screenshots: `apt-get install -y mesa-vulkan-drivers`, then `xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 res://tools/battle_probe/battle_probe.tscn -- group=murk_mix tag=a_` (add `solo` for no Firefly). Shots go to /tmp/shots.
- On PC: open `scenes/combat/battle_lab.tscn` and press F6.

## Gotchas
- `Feel.hit_stop` sets `Engine.time_scale` back to 1 after each hit, so a test that speeds up time must re-apply it every frame.
- The test runner has no setup step: each test calls `_reset()`.
- Import dirties a few `assets/creatures/props/*.png(.import)` files; `git checkout -- assets` before committing.
- Never edit project.godot by hand; the one-off script is described above.
