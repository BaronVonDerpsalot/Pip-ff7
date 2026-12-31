# The story spine: one file that sets the order

`lines/story.txt` is the only place that says what comes before what in the story. Code: `scripts/story_spine.gd`
(`StorySpine`). Decision: DECISIONS 2026-12-20 (THE-213). The format is explained at the top of the file.
What goes in each chapter, and how quests, cinematics and barks share the story's weight: `story-weaving.md`.

## How it works
- A **chapter** is a block in `lines/story.txt`. Chapters open in file order: one opens when the one before it is done
  and its own `opens:` checks pass. Opening sets the flag `ch:<id>`; finishing sets `ch:<id>_done`. They are ordinary story
  flags, so they save and load with the run.
- A chapter is **done** when its `main:` quests are done (`finish: all`, or `finish: any` for the tutorial pair) and its
  `done:` checks pass. A chapter with neither is an **empty slot**: done the moment it opens, so the story keeps moving
  until its content is built.
- **Main quests come in pairs, at most two live.** A quest says `kind: main` and `chapter: <id>` in `lines/quests.txt`;
  it can't start before that chapter is open. When a chapter finishes, any main quest of it still open drops to side
  (the log shows Main above Side). Side quests (no `kind`) are free.
- **Everything else only reads the flags.** A check `ch:<id>` or `ch:<id>_done` works anywhere a QuestLog check does, and a
  leading `!` negates it (`!ch:wk_tutorial` is true until the chapter opens):
  - a talk: `case: !ch:wk_tutorial | wk_bulratha_not_now res://lines/wickwater.txt` as the first `case:` of the giver
    in `lines/story_3d.txt` (the "not now" line, which sets no flag, so the quest can't start early);
  - a cutscene trigger: `when: ch:wk_festival` in its `== trigger` block;
  - a routine or template: `when: ch:wk_visitors` in `lines/routines.txt` (read each time the squares are bound);
  - a quest's own `starts:` or step checks.
- **Whoever Pip has just helped says who is next** (DECISIONS 2026-12-23), not Firefly: `then: <conversation> | <checks> |
  <conversation> [file]` on the giver in `lines/story_3d.txt` goes on with those lines in the same box when the checks pass
  (first match wins, any number). Two quests that must both be done need two each: "that leaves the other one" and "that's
  the lot". Firefly only knows what she has seen or been told. `--chain` checks each one.
- Where nobody is there to say it, the chapter has a `link: <conversation> [file]` (THE-235): a short talk that opens by
  itself about a second after the chapter does, once per save (flag `linked:<id>`), before any trigger can fire. The
  same reason goes in the quest's `about:` and its nudge (`lines/nudges.txt`).
- **A way out of the region can wait for the story**: in the hand file's `exits`, `needs: <checks>` and
  `shut: <conversation> [file]` (Talk plays it until the checks pass). Wickwater's far road needs `flag:wickwater_done`.
- `time: dusk` on a chapter holds the light there while it is the current one (`StorySpine.held_time()`,
  `_sync_story_light` in `district_3d.gd`).
- **The day passes with the quests** (THE-289): until the first chapter with a `time:`, the light creeps from morning to
  golden. `StorySpine.day_progress()` works it out from the quests done, so nothing extra is saved: each main quest is a
  big step (about 20 seconds of light moving), each side quest a small one, and golden comes with one main quest to go. A new
  quest listed under `main:` or `side:` in those chapters counts by itself. The looks are `morning`, `day`, `afternoon` and
  `golden` in `LIGHTS` (`market_square_3d.gd`), mixed by `scripts/day_clock.gd`. In code, `"day"` means "wherever the day has
  got to", and `_look_now` holds the values showing. The lamps start to come on after `afternoon`.
- Barks read chapters through a set's `when` (`scripts/street_talk.gd`, `_fits`), for example `!ch:wk_visitors` in
  `data/lantern_market/barks.json`.

## Add a chapter, or a quest to a chapter
1. Quest built and in `lines/quests.txt`? Give it `kind: main` and `chapter: <id>` (main) or nothing (side).
2. In `lines/story.txt` move its id from `planned:` to `main:` (or list it under `side:`). At most two main quests a
   chapter. A brand-new chapter goes where it belongs in file order; its `opens:` only needs extra checks beyond "the
   one before is done".
3. Give its giver a "not now" `case:` line (see above) so Pip can't start it early.
4. Run the probe. It also fails if a named quest or cutscene doesn't exist, so a typo shows up at once.

## Check
- `godot --headless --path . res://scenes/wickwater_3d.tscn -- --spine` prints `PASS spine: <n> chapters` or `FAIL spine:`
  lines. It plays every chapter in order on a scratch run: nothing opens early, nothing stalls, never more than two
  main quests live, and chapters survive a save and load.
- `godot --headless --fixed-fps 60 --path . res://scenes/wickwater_3d.tscn -- --chain` plays the main chain for real, from
  the welcome to the open road, with nothing jumped: `PROBE RESULT PASS`, about 3 minutes. `--fixed-fps 60` runs the clock
  as fast as the machine can, so it speeds up `--story` too.
- `tests/test_story_spine.gd` runs the same probe plus a small sample (`tests/story_sample*.txt`) for the pair rules.
- The debug menu has **Story chapters**: "Jump to chapter" opens one, marks the earlier ones done and closes the later
  ones. Quests aren't touched. Jumping to an empty slot runs on to the next chapter that waits on something.

## Gotchas
- (2026-12-21) A probe that jumps chapters must call `_skip_story_triggers()`, which also turns the link talks off
  (`Story3D.links_on`); otherwise one opens in the middle of the probe and holds Pip.
- A `flag:` check reads a last part that is a number as a count (`flag:band_parts:3`); anything else is part of the name
  (`flag:linked:wk_arrive`).
- A chapter that waits on a flag no code sets yet (`done: flag:festival_over`) blocks everything after it. That's
  intended; whoever builds the festival sets the flag.
