# Saves

How the save system fits together, for anything that saves, loads or keeps run state (a pause menu, a story
moment, a new item). Code: `scripts/game_state.gd`, `scripts/save_game.gd`, `scripts/save_menu.gd`.

- **Run state lives in `GameState`** (static, no autoload): `set_flag` / `get_flag`, `add_item` / `remove_item`
  / `item_count`, `has_visited`, `play_seconds`. Villagers woken (`Villager._woken`), npc flags and the quest
  log ride along (`recipes/quests.md`). Anything new a
  run must remember goes in `GameState.to_dict` and `from_dict`, with a default so older saves still load.
- **Slots**: 0 is the autosave, 1 to `SaveGame.SLOTS` (3) are the player's, in `user://saves/` as `.cfg` plus
  a 320x180 `.png` picture. The first toad test's `user://save.cfg` becomes slot 1 on first read.
- **Autosave** happens when Pip comes onto a screen through an exit (`Screen._arrive`), not when a scene is
  run straight from the editor or loaded. After a story moment, call `SaveGame.autosave_now(get_tree())`.
- **A menu that saves or loads** opens `SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE or LOAD)` and awaits
  `closed(slot)` (-1: backed out; `menu.failed` says the file couldn't be written). It pauses the tree while
  open and puts the pause back as it found it, so a pause menu can open it on top of itself. Saving needs the
  current scene to be a `Screen`.
- **Loading** (`SaveGame.load_slot`) puts the run back, unpauses, and goes to the saved screen through
  `ScreenChanger`; the screen takes Pip's spot from `SaveGame.take_arrival` instead of an entry point.
- **Tests** set `SaveGame.folder` to their own folder so they never touch the player's saves
  (`tests/test_save_game.gd`). Don't call `load_slot` inside the test runner: it changes scene and ends the run.
