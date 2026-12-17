# Handover: foe roster (THE-150), 2026-12-17

## State
- Branch: `claude/project-thread-s60kru`, stacked on the battle core branch `claude/project-thread-57dju4` (THE-148, data format in `docs/recipes/battle-data.md`).
- PR: https://github.com/BaronVonDerpsalot/Pip-ff7/pull/223 (base is the THE-148 branch; retarget to main when that merges). Not merged: the user decides.
- Linear: THE-150, In Progress, Owner label User. A comment there summarises the PR.
- Nothing was run in Godot (none in the session). CI `smoke-tests` was still running at handover; check it first.

## Done
- Data under `data/battle/`: `scaling.json` (every constant), `archetypes.json` (21 foe types), `encounters.json` (58 authored fights); generated: `foes/*_p<par>.json`, `groups/*.json`, `zones.json`, `par.json`, `items.json`. Also `limit.json` and `set_pieces.json` (rules, not loaded yet).
- Fart and Firefly unlocks in `farts.json` and `firefly_moves.json` (`learned` plus an `unlock` block; new effects play as the nearest known one and say what they want in `new_effect` and `wants`).
- Treats (PR 219 list) with numbers and prices, generated from `scaling.json`'s `items`.
- Par levels: marsh 1, wickwater 3 to 4, tidesend 8, tendwell 11 to 12, general 14. Story path ends at level 15 of cap 30.
- Plan doc `docs/plans/battle-roster.md` (ends with 12 open questions), Story Room return `docs/story/returns/story-return-ho-20261208-1352-d3bcf0-battle-roster.json` (31 changes).
- Simulator results (normal, Good taps): normal fights 99 to 100 percent, 2 to 3 Pip turns; horde 86, Clog 75, fungus 83, general 86 percent, 4 to 5 minutes. Hard is steep (Clog about 24).

## Left
- The user reads the doc, answers the open questions and names things in the Story Room (the return file).
- Retarget PR 223 to main once THE-148 merges; merge only on the user's say.
- THE-148's code must port `foe_stats`, `exp_for`, flee rule, boss scaling, difficulty (all in `tools/battle_scale.py`) and the new effects listed in the doc. The thread was told.
- Not done: no DECISIONS lines (they need the user's yes), no project-memory note, no art for borrowed models.

## Decisions pending
Doc's open questions: level damage bonus (6 percent per level recommended), marsh tutorial fights, Smoke Basin wisps, drooping shroom origin, second Wickwater tail fight, names, hard mode steepness, treat prices, flee gap 12 and cap 30, which scene teaches each fart.

## Data format agreed with the battle core
One JSON per foe and per group (the THE-148 loader, `scripts/combat/battle_data.gd`). Foes: name, tags, look, size, hp, atb, moves (name, dmg, hit, weight, kind, effect, chance...), rewards, intro, blurb. Groups: name, foes (up to 3), can_run, intro, backdrop. Farts and Firefly moves carry `learned` (non-"start" means flag `fart_<id>` or `glow_<id>`). Items use the loader keys (`heal`, `fp`, `relight`, `revive`, `everything`, `cure`, `buff`, `throw`), written by the build script. Extra fields (`par`, `kind`, `next_group`, `set_piece`, `generated`, `_pct`, `price`) are ignored by the loader. Set pieces are chained groups with `can_run: false`.

## How to run
```
python3 tools/battle_roster_build.py          # rewrite generated files, print par and fight-length report
python3 tools/battle_roster_build.py --check  # fails if generated files drift
python3 tools/battle_sim.py --runs 400        # also: --difficulty story|normal|hard, --tap good|perfect|miss, --only <group id part>, --overworld, --seed
```
Edit `scaling.json`, `archetypes.json` or `encounters.json`, never the generated files; then rebuild and re-run the sim.

## Gotchas
- Treats raise set-piece win rates: the Clog went 90 to 100 percent until its `dmg_k` was raised to 2.6.
- Par levels come from a fixed-point EXP simulation; changing EXP or the level curve moves every par and regenerates all foe file names (`_p<par>`).
- Foe `look.model` paths are `res://assets/creatures/...`; all exist.
- Never put the owner's names in commits, PR text or branch names; say "the user".
- The throwaway generators in `/tmp/gen` are gone with the container; the repo files are the source.
