# Recipe: crash logs

The game saves what went wrong while the user plays, with nothing to switch on (THE-237, `scripts/debug/crash_log.gd`). It runs in the editor and in debug builds, and is off in headless runs.

## What is saved, and where
Files go to `../game-logs/`, beside the repo and outside git. On the user's PC that is inside the project's approved folder. A debug build with no repo around it uses `user://game-logs/`.
- **One text file per play session**, named by start time, made only if something went wrong. Each entry has the time, the scene, Pip's spot, the script lines that led there and the last 25 printed lines. The newest 80 files are kept.
- `SCRIPT ERROR`, `SHADER ERROR`, `ERROR`: the red lines from the editor. A repeated error is written once, with a count if the game closes normally. Warnings are left out.
- `CRASH`: the engine's own crash trace.
- `FROZEN`: no new frame for 8 seconds, then `MOVING AGAIN` with the length if it recovers. "The Godot editor stopped it on the error above" is not a hang: the debugger stops the game on a script error, which leaves the window frozen until Continue (F12) or Stop (F8).
- `ended-without-closing.txt`: one line for each session that never closed. The editor's Stop button does that too, so a line here only matters if the user says the game vanished.

## Collecting them
`/pickup` does this at the start of every session (DECISIONS, 2026-12-21).
1. On the user's PC, list `game-logs/` with the folder tools (or a Remote Control session) and read the session files not yet in `game-logs/done/`.
2. Group the same error across files, drop those already fixed on main (compare the `build:` line), and check the board before filing anything new.
3. Move the files you've dealt with to `game-logs/done/`. Never delete them.

The logs never go into git, a PR or an issue whole. The user's home folder is written as `~`, but quote only the lines that matter.

## Checking it still works
`tools/crash_log_probe/probe.tscn` fails on purpose: `--fail=error`, `thread`, `shader`, `freeze` or `crash`, with `--crash-log-dir=<folder>`. The command is at the top of `probe.gd`. Any run can pass `-- --no-crash-log`; agents' own windowed runs on the PC should, so their failures don't mix with the user's.

## Gotchas
- **A script that won't parse isn't named under the editor** (2026-12-21): Godot stops in the debugger before it logs a parse error, so only a `FROZEN` entry with "No error came first" appears. An import of the same build shows the error.
- **An error is on disk before the debugger stops the game** (2026-12-21): Godot tells its loggers first, then breaks, so writing and flushing at once survives the Stop button. Don't batch the writes.
- **Watch for freezes with `Engine.get_process_frames()` from a thread** (2026-12-21): it keeps running while the main loop hangs or sits in the debugger. Counting the thread's own naps, not the clock, keeps a sleeping laptop from looking like a freeze.
