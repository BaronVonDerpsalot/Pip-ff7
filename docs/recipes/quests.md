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

## Clone a quest in the 3D districts (worked example: the Treaty of Wetfoot, THE-173)
The Treaty of Wetfoot (Committee Hall) is the template: a giver who starts it, people to ask, a thing to read, and the
giver again to finish. Everything is data; the only code is the probe.
1. **Words**: write each conversation in `lines/wickwater.txt` (`wk_<who>_<beat>`): the giver's opener, a waiting line, a
   line for "done too early" if a step can be done out of order, the finishing talk and an after line; each helper's
   plain hello and their quest line; the read text. Copy the Story Room's own lines where they exist (say which in a
   `# Story Room: <id>` comment); new wording follows its voice and stays brainstorm.
2. **Quest**: add `== <id>` to `lines/quests.txt` with `starts: flag:<id>_asked` and one step per beat, each checking the
   flag its talk sets (`flag:treaty_pellicott`, `flag:treaty_seen`, ...).
3. **Who says what**: in `lines/story_3d.txt` give each person a `== npc` block. A plain `talk:` with `sets:` starts the
   quest; `case:` lines pick the quest version once it runs, first match wins, e.g.
   `case: flag:treaty_asked | wk_pellicott_treaty res://lines/wickwater.txt | treaty_pellicott`. Put the latest state
   first (after, finishing, too early, waiting), and join checks with `+` when a beat needs several
   (`flag:treaty_seen + flag:treaty_pellicott + flag:treaty_twitch`).
4. **Where they stand**: in `tools/district3d/wickwater_hand.json` `extra."<District>:<key>".place`, a creature with a
   `"story": "<npc id>"` key (named skins live in `assets/creatures/*/skins/`), or `"story_shapes": {"<shape index>": id}` to make a
   board shape readable (the Treaty Stone). Lantern Market spots go in `lantern_market_hand.json`. Run
   `python3 tools/district3d/layout.py tools/district3d/wickwater_hand.json` and commit the hand file with the data.
5. **Check**: `godot --headless --path . res://scenes/wickwater_3d.tscn -- --story` places and talks to every story NPC,
   then plays the treaty in a stumbling order and saves and loads. Add the new quest's order to the `steps` list in
   `_people_probe` (`scripts/wickwater_3d.gd`). `tests/test_lines.gd` checks every conversation the story file names
   exists and every placed story id has a block.

## Pickups, counters and rewards (worked example: Bulratha's lost tadpoles, THE-199)
The proof quest for everything beyond talking: three things to find (each counts), a finishing talk that pays out. It is
the template for the bunting (THE-200), the band parts (THE-201) and any "find N things, tell the giver" quest.
1. **A pickup is a story NPC.** Place a creature (or a `marker` sign) in the hand file with `"story": "tadpole_1"` and a
   block in `lines/story_3d.txt` with `sets: tadpole_1_found` and `on_set: tadpole_1_found | count:tadpoles_found`.
   Talk plays its found line the first time and its `again` line after, and `count:` adds 1 to the int flag only the
   first time, so a second talk can't count twice.
2. **`on_set:` effects** run the first time a talk sets that flag (`Story3D.apply_on_set`): `count:<counter>`,
   `item:<id>[:n]` (the item needs an entry in `lines/menu.cfg`), `pebbles:<n>`. Join several with `|`.
3. **The quest step** checks the counter: `step find | flag:tadpoles_found:3 | ...` (the log shows 1 of 3).
4. **The giver** has `case:` lines, latest state first: after (`flag:<returned>`), reward (`asked + counter:3`, sets the
   `returned` flag), waiting (`asked`), then `talk`. The reward is an `on_set:` on the giver for the `returned` flag, so it
   pays out once and survives a save.
5. **Check**: the `--story` probe has a "3b" section that walks the quest in a stumbling order (a pickup before being
   asked, one pickup twice, the giver too early) and checks counts, reward once, save and load.
Not in the proof, add per quest: the music swelling near a pickup, hiding a found pickup, a quest-toast on each find, and
quest-specific lines per pickup (the three tadpoles share one found line).

Quests that need more than talking (pickups, fart-waking, a tiptoe walk, a race) need their mechanic in the 3D world
first; the cards on the board say which.

## "What now?" nudge (`scripts/quest_nudge.gd`, `lines/nudges.txt`)
One line for the top of the quest log ("What now? ...") and one Firefly says when asked (key Y, a trial key like J and N;
only after she has joined Pip). It follows the current chapter (`lines/story.txt`): the first live main quest and its
current step, or "find <giver> in <area>" before the quest has started. Nothing is needed for a new quest: the line is
made from its `from`, `area` and step text in `lines/quests.txt`. To give a quest its own voice, add `== <quest id>` to
`lines/nudges.txt` with `log:` / `firefly:` (and `log.<step id>:`, `firefly.<step id>:`, `.start` forms); `== ch:<chapter>`
covers a chapter with no quest yet, `== default` the rest. `tests/test_quest_nudge.gd` checks every quest it names exists.
Not done: a player-facing button (the debug key goes away in a release export; a pause-menu entry needs an input action
added in the editor).

## Gotchas
- **Never name a static function `reload()` on a script class** (2026-12-10): `QuestLog.reload()` called
  GDScript's own `Script.reload()`, which reset every static var, so the test file it had just set was lost.
  It's `reread()` now. Check a static helper's name against Script's and Object's methods.
- **A new hypnotised villager must be added to `== @villagers` in `lines/quests.txt`**, or `test_quest_log` fails (2026-12-10).
