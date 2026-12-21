# The playthrough bot (THE-239)

`tools/playthrough_bot/` plays the Christmas story with button presses only: it never moves Pip itself, sets a flag or calls a
story function. It walks, talks, farts, and at each chapter loads the autosave to check nothing was lost. It keeps its own
save folder (`user://bot_saves/`).

`godot --headless --fixed-fps 60 --path . res://tools/playthrough_bot/bot.tscn -- --bot --from=wickwater`

Other flags are at the top of `bot.gd` (`--from=prologue`, `--chapter=<id>`, `--until=<chapter>`, `--side`). Read the
`BOT ... FAIL` lines and the last line, `BOT RESULT`. It is slow (tens of minutes for all of Wickwater), so run it in the
background, a chapter at a time.

- **A place the bot can't reach may be the bot.** Settle it with geometry first: `tests/test_ways_through.gd` does so for
  the painted screens.
- The quicker check for saving alone is `tools/save_probe` (`recipes/saves.md`).
