# Playtest helper

An on-screen readout for play sessions, so the user plays on the TV with no alt-tabbing and talks to chat as
they go. Code: `scripts/debug/playtest_helper.gd` (`PlaytestHelper`). Notes: `lines/playtest_notes.cfg`.
Off by default; Debug menu (F1, or L3 + R3 on the pad) > **Playtest helper**.

- **Readout** (top left): screen name and scene path, Pip's spot, where he came from and the last exit taken
  (`ScreenChanger.last_from/last_to/last_entry`), story flags, active quests, villagers woken, FPS, git branch and
  short commit (read from `.git`, so only in the editor or a clone), and the count and latest script error or
  warning (an `OS.add_logger` Logger).
- **Mark**: K, or RB on the pad. Drops a numbered, timestamped marker with a state snapshot and a 1280x720
  screenshot. The user says what is wrong in chat at that time. RB is skipped while the debug menu is open (it is
  the menu's x10 modifier). While somebody is talking, or just after, the same press is a note on that line instead (`dialogue-notes.md`).
- **Report**: P, or Debug menu > Write playtest report, or on quit, or turning the helper off. It is also saved
  every few seconds after a change. Written to `user://playtest/<start>/report.md` with the screenshots beside it,
  a copy in `Documents/PipPlaytest/<start>/`, and the text goes on the clipboard (P / the menu button). The
  user pastes it into the project chat; the coordinator turns marks, errors and dips into Linear issues.
  Sections: build, marks, screens in order (time spent, lowest fps, how Pip got there), frame-rate dips (under 30
  fps), errors and warnings (deduplicated, with counts), and the notes that were shown.
- **What to look for**: `lines/playtest_notes.cfg`, a Godot ConfigFile. One `[section]` per scene file name
  without `.tscn` (the name in the readout's second line); `look = [...]` bullet lines, optional `ask = "..."`.
  `[_start]` shows once, on the first screen. The box shows for 14 seconds on arrival; H hides or shows it.
  **When you ship a feature the user should try, add a section; when they have judged it, remove it.**
  Keep each line short, it is read from the sofa.
- **Keys**: K, P, H and RB are taken (list: `ui.md`, "Keys and buttons already taken"). A new trial must not take them.

## Gotchas
- 2026-12-12: the Logger's `_log_error` takes `Array[ScriptBacktrace]` (not `ScriptBackTrace`), and runs on any
  thread, so it only touches its own data behind a Mutex. A script's `push_error` names the engine's file; the
  helper reports the first script frame instead.
