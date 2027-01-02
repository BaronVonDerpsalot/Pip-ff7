# The playthrough bot (THE-239)

`tools/playthrough_bot/` plays the Christmas story with button presses only: it never moves Pip itself, sets a flag or calls a
story function. It walks, talks, farts, and at each chapter loads the autosave to check nothing was lost. It keeps its own
save folder (`user://bot_saves/`).

`godot --headless --fixed-fps 60 --path . res://tools/playthrough_bot/bot.tscn -- --bot --from=wickwater`

The Prologue without the fakeout, the same way, in half a minute: `--from=marsh`. The fakeout itself gets stuck headless:
run `--from=prologue` under `xvfb-run -a godot --rendering-method gl_compatibility --audio-driver Dummy --resolution 320x180`
instead, and stop it once `the fakeout took` is printed (the 3D marsh is very slow to draw in software).

`--side` adds Wickwater's ice cream, bunting and treaty quests to the tutorial chapter. The marsh ones aren't in it.
`--jump=<chapter>` starts at a chapter with the earlier ones marked done, no save needed, so several stretches run side by side
(e.g. `--jump=wk_festival_prep --until=wk_visitors` beside `--jump=wk_visitors`), each with its own `XDG_DATA_HOME`.
Other flags are at the top of `bot.gd` (`--from=prologue`, `--chapter=<id>`, `--until=<chapter>`, `--side`). Read the
`BOT ... FAIL` lines and the last line, `BOT RESULT`. One run through all of Wickwater takes about 16 minutes;
`python3 tools/run_tests.py --bot` plays it in stretches side by side in six, and GitHub does that every night (`ci.md`).

### In the packaged game (THE-307)
The build leaves `tools/` out, so work in a copy of the repo in `/tmp`: copy `bot.gd` and `start.gd` to `scripts/zz_bot/`, and
`bot.tscn` without its uid, and point the `res://tools/playthrough_bot` paths there. Import, export "Windows Gift", put the Linux
release template beside the .exe as `pip` with `pip.pck` linked to the .exe, and run
`./pip --headless --fixed-fps 60 -- --open-scene=res://scripts/zz_bot/bot.tscn --bot --from=wickwater`. Never commit the copy.

- **"Talk beside X does nothing" for everyone was the bot** (2026-12-23): Pip says hello before a talk opens, and the bot looked
  too soon. It now counts the hello (`_greeting`) as busy.
- **A visitor in plain sight who never woke was the game** (2026-12-24): NpcTurns and VisitorGroups both read `here:` and both
  moved the visitors out of the way, so one could keep the other's "nowhere" as their place. It depended on which looked
  first, so most runs passed. Swirl-eyed people now belong to VisitorGroups alone (`tests/test_visitors_arrive.gd`).
- **A release build's prints vanish when it is killed or crashes on closing** (2026-12-24): start it with `stdbuf -oL`.
- **`Parameter "material" is null` comes from a body made and freed in the same frame** (2026-12-23): setting a KitCreature's
  build property after `add_child` builds it twice, and the first one dies before it is drawn. Set everything first. The
  error has no script lines; find the culprit by noting `SceneTree.node_added` with `get_stack()` and listing what is
  already gone a frame later (run the editor binary with `-d`, or `get_stack()` is empty).
- **Talk goes to whoever is nearest.** A thing beside a villager (the washing-line bunting, 2.2 m from the second
  post-runner) needs Pip closer to it than to them, so the bot steps in closer on each try (2026-12-22).
- **A place the bot can't reach may be the bot.** Settle it with geometry first: `tests/test_ways_through.gd` does so for
  the painted screens.
- The quicker check for saving alone is `tools/save_probe` (`recipes/saves.md`).

## Playing the marsh badly on purpose (THE-241)
`marsh_stress.gd`, run with `-- --bot --stress` (add `--case=<name>` for one, and run the cases side by side with a different
`XDG_DATA_HOME` each): running for the way out, turning back at once, holding fart into a scene, the menu in the middle of
one, loading halfway, every button at once, the credits from Options, and the marsh's minigames. A new painted screen with
scenes on it gets a row in `MARSH`.

- **Gotcha** (2026-12-22): "save and load keeps the run" failed at the lily pad pool with nothing wrong. A minigame's host stands
  on a Prologue screen only after its scenes are over, so loading there brought in a frog Pip then "met". The bot now fails
  only on something lost or changed, and prints each difference: what it was, what the save held and what loaded.
- **Gotcha** (2026-12-22): headless runs go several times faster than the clock, so anything timed with `Time.get_ticks_msec`
  (a minigame host ignores Talk for its first 0.6 s) looks broken. Give it real time with `OS.delay_msec`.
- **Gotcha** (2026-12-22): in Wickwater the streets of two districts are joined only by their open ends lying close together.
  A route made from streets with a square at both ends finds no way between districts, and the bot then walks blind.

## Playing Wickwater badly on purpose (THE-239)
`-- --bot --nasty --chapter=<id> --until=<next id>` presses random buttons and the menu in the middle of every talk and
cutscene, and loads the newest save at odd moments, twice a chapter at most. `--seed=<n>` gives a different set. An ordinary run
leaves a save per chapter in `bot_saves/`: copy the `chapter_*.cfg` files into a fresh `XDG_DATA_HOME` for each chapter and
run four side by side, a few minutes each. With `--from=wickwater` instead of `--chapter` it covers the arrival.

- **Gotcha** (2026-12-22): after `--nasty` loads a save, the old district is freed. Anything in the bot that kept it across an `await`
  crashes Godot outright, with only `bot.gd` in the backtrace: compare with `_scene()` after waiting.
- **Gotcha** (2026-12-22): a gate out of the region answers Talk within 3.4 m of its middle, so the bot must stand under it.
- **A `--nasty` "Talk beside X does nothing" can be the bot** (2026-12-24): after a load it may press Talk before X's
  chunk is built (`npc_position` is `INF`), or go back to steps the save already holds (tadpoles found and returned).
  Print the flags and `npc_position` at the FAIL before suspecting the game, and run the chapter without `--nasty`.
- A load may cost several steps, because the district autosaves at most every ten seconds. The bot goes back to the first step the
  save doesn't hold; that is not a lost save.

## Playing The Divide
`godot --headless --fixed-fps 60 --path . res://tools/playthrough_bot/divide.tscn` presses buttons from the causeway to the morning after
and round everybody's later lines, about two minutes a run. `--early` finds the handles before the winch house, `--saves` saves and loads
after every step, `--sign=0..2` picks Cuthbert's sign. Give each run a fresh `XDG_DATA_HOME`, or it carries on from the last one's save.
It logs every line in the order a player meets it (`LINE`), so it is also the way to read the story through. What the first run found:
`docs/plans/divide-run-through-2026-12-30.md`.

- **Gotcha** (2026-12-30): the quest's own `--check` puts Pip where each step happens, so it passes even where he can't walk there.
- **Gotcha** (2026-12-30): `STUCK` is him caught on something, then finding his own way round, as a person would. It keeps to
  the same trail as the map's, so a `STUCK` is often the trail's fault. "Talk is for 'maudie'" means the bot stood nearer somebody else, not a bug.

## A newcomer
`newcomer.tscn` beside it goes only by what the screen says, from the morning after Day 1: the strip, the trail and its arrow.
`-- --bot --leg=<district>` walks there from The Divide (`--at=<district>` starts elsewhere, or there already), and `--quest` plays the Strand's or the
Quay's quest once he is there. Use `--fixed-fps 60`, headless, and a fresh `XDG_DATA_HOME`. The Strand takes about 80 seconds; the Quay stops at the tower,
which he can't climb (`quay.tscn -- --check=climb` does). Roads with fights stop him too: he can't fight.
- Read `LOST` (the strip names a place and there is no trail: confusing), `QUIET` (over 15 s with nothing said, met or offered: dull) and `STUCK`, which names
  what he is against.
- **Gotcha** (2027-01-02): a headless run is faster than the next district is built, so he waits at an edge until it is there.
- `scratch/newcomer/roads.tscn` prints how long the road is between any two districts at each tide; `solid.tscn` draws what is solid round a spot.
