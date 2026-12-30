# Recipe: levels as treats

Levels are few, about three or four a region, and each brings something to see. Quests, kart races and minigames give
experience as well as fights. Gear carries most of Bonk and Toughness (`gear.md`).

| What | Where |
|---|---|
| Per-level numbers | `data/battle/scaling.json`, `"pip"` (and `"firefly"` for her Light) |
| Treats, what each source is worth, lolly room, extra headbutts | the same file, `"level_up"` |
| Reading them, handing out experience | `scripts/levels.gd` (`Levels`) |
| Where experience comes from | a quest finishing (`QuestLog._finish`), a minigame won for the first time (`MinigameLink.went`), a first race and first race won (`KartRace._finish`), fights (their own EXP) |

- A source is a share of the way from this level to the next (0.2 is a fifth), so it keeps its worth at any level. Each pays
  once; fights pay every time, so grinding still works.
- A treat is `lolly` (one more of a treat he can carry), `combo` (one more headbutt in a Bonk, worth `extra_bonk` of the
  first) or `colour` (what Toot comes out as). Add a row for a level, with its `words`.
- After changing numbers: `python3 tools/battle_roster_build.py`, then `python3 tools/battle_sim.py` and `--gear all`.
  A set piece that drifts gets an `hp_scale` in `encounters.json`.
- The foes assume no gear. With everything bought the set pieces are nearly always won (2026-12-30), which is what shopping
  is for.
