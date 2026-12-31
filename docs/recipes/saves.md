# Saves

How the save system fits together, for anything that saves, loads or keeps run state (a pause menu, a story
moment, a new item). Code: `scripts/game_state.gd`, `scripts/save_game.gd`, `scripts/save_menu.gd`.

- **Run state lives in `GameState`** (static, no autoload): `set_flag` / `get_flag`, `add_item` / `remove_item`
  / `item_count`, `has_visited`, `play_seconds`. Villagers woken (`Villager._woken`), npc flags and the quest
  log ride along (`recipes/quests.md`). Anything new a
  run must remember goes in `GameState.to_dict` and `from_dict`, with a default so older saves still load.
- **What a map-tool town remembers** goes in `GameState.towns`, a key each. Tidesend saves to a folder of its own for now (`district-joins.md`, "Saving").
- **Slots**: 0 is the autosave, 1 to `SaveGame.SLOTS` (3) are the player's, in `user://saves/` as `.cfg` plus
  a 320x180 `.png` picture. The first toad test's `user://save.cfg` becomes slot 1 on first read.
- **Autosave** happens when Pip comes onto a screen through an exit (`Screen._arrive`), not when a scene is
  run straight from the editor or loaded. The 3D world does it when Pip arrives and whenever the story moves (a flag,
  a quest, a villager woken, an item), once he has been free for a second and at most every ten
  (`District3D._autosave_tick`). A Wickwater run with flags after `--` never autosaves, so probes leave the player's saves
  alone (`--bot` turns it back on, with the tool's own `SaveGame.folder`). After a story moment, call `SaveGame.autosave_now(get_tree())`.
- **Closing the window** autosaves too (`GameMenu.save_for_quit`), except mid-talk, against the clock, where there is
  nowhere to save, or on the Strand road (`road_foes.gd` switches autosave off there, `road-fights.md`). A new timed thing on a savable scene goes in that scene's `against_the_clock`.
- **Volume buses** are Music, Effects and Voice (`GameSettings.BUSES`). Every new player sets one, or no slider reaches it:
  `p.bus = GameSettings.bus("Voice")` for anything spoken.
- **A menu that saves or loads** opens `SaveMenu.open(get_tree(), SaveMenu.Mode.SAVE or LOAD)` and awaits
  `closed(slot)` (-1: backed out; `menu.failed` says the file couldn't be written). It pauses the tree while
  open and puts the pause back as it found it, so a pause menu can open it on top of itself. Saving needs the
  current scene to be a `Screen` or a 3D scene with a `save_spot()` (below).
- **Loading** (`SaveGame.load_slot`) puts the run back, unpauses, and goes to the saved screen through
  `ScreenChanger`; the screen takes Pip's spot from `SaveGame.take_arrival` instead of an entry point.
- **Tests** set `SaveGame.folder` to their own folder so they never touch the player's saves
  (`tests/test_save_game.gd`). Don't call `load_slot` inside the test runner: it changes scene and ends the run.
- **A 3D scene that can be saved on** (THE-239) has `save_spot()`, giving `{"position": Vector3, "heading": yaw}`, or `{}`
  while a talk or a cutscene has Pip (in a walk-in room it is the doorstep outside, `room_in`); in `_ready` it takes them back with `SaveGame.take_arrival(scene_file_path)`.
  Without it the scene can't be saved and the pause menu won't open there. `district_3d.gd`, `prologue_overworld.gd`, `marsh_land_3d.gd`,
  `marsh_arrival_3d.gd`, `towns/tidesend.gd` and `towns/grey_town.gd` have it. Give the scene a name for the slot list under `[places]` in `lines/menu.cfg`.
- **Proof**: `tools/save_probe/probe.tscn` arrives, walks, saves and loads in each 3D scene, and leaves Wickwater while it
  is building. Run after any change here: the command is at the top of `probe.gd`, `--only=<leg>` does one, and the legs run
  side by side with a different `XDG_DATA_HOME` each.
- **Gotcha** (2026-12-21): headless Godot never sends `RenderingServer.frame_post_draw`, so anything awaiting it hangs there.
- **A damaged save counts as empty** (2026-12-22, THE-264): a save cut short used to load as a run with no flags or items.
  `SaveGame.read` now refuses it and reads the `.bak` it replaced. A new kind of value in `GameState.to_dict` gets a row in
  `SaveGame.RUN_TYPES`.

## Trying to break it
`tools/break_probe/` has `damage.tscn` (damaged saves and settings), `soak.tscn` (round after round of scenes, printing what
memory holds; `--stay=wickwater_3d` for one place), `quit.tscn` (close the game mid-scene) and `sizes.tscn` (screen sizes).
`skip.tscn` skips every scene Cancel may
skip (moments and quest openings) at several moments and loads over each; run one with `-- --bot --as-gift --scene=<id>`,
as all of them take over ten minutes.
`monkey.tscn` presses random keys and pad buttons round Wickwater in any chapter and checks after every burst that Pip can
still walk; `games.tscn` does the same in every minigame and the murk fight, with the pad pulled out and an alt-tab. Run both
after adding a game, a menu or anything that takes the controls away; a new game is picked up by itself.
Each script says how to run it at the top.
