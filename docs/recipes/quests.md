# Quests, npc flags and the wake-the-villagers tracker

How the quest log fits together, for anything that starts or moves a quest, gives a villager memory, or shows
progress (a pause menu's Quests page). A trial: nothing shows until J or N is pressed. Code:
`scripts/quest_log.gd`, `scripts/villager_tracker.gd`, `scripts/quest_log_view.gd`, `scripts/quest_log_panel.gd`,
`scripts/quest_toast.gd`, `scripts/quest_keys.gd`. Data: `lines/quests.txt` (its format is at the top of the file).

- **Quests are data.** Each quest in `lines/quests.txt` has a title, an optional giver and area, steps, and
  `starts:` / step checks such as `flag:mole_awake`, `item:band_part:3`, `talked:mole`, `woken:mole`,
  `quest:lost_tadpoles` or `wake_all:Marsh`. `QuestLog.refresh()` runs whenever `GameState` changes, so a quest
  usually needs no code. A step with an empty check is finished from code: `QuestLog.complete_step(id, step)`.
  A step id ending in `?` is optional. Done steps stay done even if their flag is cleared later.
- **Npc flags** live in `GameState.npcs` (`set_npc_flag`, `get_npc_flag`, `npc_flags`). Villager sets `seen`
  (on screen hypnotised), `met` (Pip in talk range), `talked` (a count) and `woken` under `npc()`: its
  `npc_id`, else its node name in snake_case. Story ids follow the Story Room's snake_case flag ids
  (DECISIONS 2026-12-08).
- **The tracker** counts the `== @villagers` list in `lines/quests.txt`, so it knows villagers on screens Pip
  hasn't reached. Add every new hypnotised villager there; `tests/test_quest_log.gd` fails if one is missing.
- **Saving**: quests and npc flags ride in `GameState.to_dict` (`quests`, `npcs`), with defaults, so older
  saves load. Loading refreshes quietly (`QuestLog.quiet_change`), so nothing toasts.
- **A pause menu** opens `QuestLogPanel.open(get_tree())` and awaits `closed` (it pauses and restores the pause
  like SaveMenu), or puts a `QuestLogView` on its own page and calls `move(-1 / 1)` on up and down.
  Notes on screen: `QuestToast.enabled = true` (a settings toggle would set it).
- **Tests** point `QuestLog.file` at `tests/quests_sample.txt` and call `QuestLog.reread()`.

## Gotchas
- **Never name a static function `reload()` on a script class** (2026-12-10): `QuestLog.reload()` called
  GDScript's own `Script.reload()`, which reset every static var, so the test file it had just set was lost.
  It's `reread()` now. Check a static helper's name against Script's and Object's methods.
- **A new hypnotised villager must be added to `== @villagers` in `lines/quests.txt`**, or `test_quest_log` fails (2026-12-10).
