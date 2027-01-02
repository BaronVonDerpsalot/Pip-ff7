# The world's rules: what is always true, and what an update must keep
Agreed with the user on 2027-01-02 (DECISIONS). They catch what nobody would think to look for: Pip asleep in one line of two thousand, or an update
that sends a player back a chapter. The story's own logic (conditions, days, wandering about) is `tidesend-days.md`.

| Run | What it reads | Seconds |
|---|---|---|
| `python3 tools/world_rules/check.py` | every line, who wears whose livery, the chapters. Also in `tests/test_world_rules.gd`, with a planted mistake of each kind | 1 |
| `python3 tools/run_tests.py old_saves` | a Christmas save from every chapter, opened in this version, and any real ones in `../kept-assets/old-saves/` | 8 |
| `python3 tools/run_tests.py --probes world-rules` | The Divide, the Strand and the Quay, standing: nobody under water at any tide, no scene or fart over a talk | 75 |
| `python3 tools/world_rules/check.py --list` | things to look at, which fail nothing | 1 |

## How strict each one is
- **Stops an update to Christine** (`update.py patch` asks by itself): a saved chapter, quest, item or answer that is gone, a new chapter put before one she
  may have done, a save that doesn't open, and pebbles the main story can't do without. `tools/world_rules/given.json` is what she has. `update.py send`
  rewrites it, and it is committed then, never before. Until the first update it is the Christmas build's.
- **Fails until it is fixed or the user allows it:** Pip asleep, reading, or counting (in Tidesend); Tad calling him anything but Young Master Pip; a line that says
  where the sea is and can be said at any tide; a fart in a scene on the `serious` list; the cousins' people out of their colours, or a stranger in them.
- **Only listed:** jokes told more than once a region, people with nothing new to say once the district has changed, Christine's answers nobody brings up.

## Allowing one
All the lists are in `tools/world_rules/rules.json`. `allowed` takes a talk and the reason. `asked` is for one that is waiting for the user's answer, and goes when
it comes. `fart_on_purpose` is for a fart in a serious scene, and only on the user's own yes. An excuse that is no longer needed fails too, so the lists stay short.

## A new district
- Its name in `tidesend`, its talks' prefix in `tide_towns` if the sea moves there, its serious scenes in `serious`.
- A stranger's line about the sea has the tide in its name (`qy_passing_high_1`); a named person's goes through the town's `stale()`.
- New chapters go at the end of `lines/story.txt`. An item, quest or answer she may already have is never renamed or taken out.

## Not checked by a tool
Skipping a scene ends the same as watching it: the `moments` probe does that for Wickwater's big scenes, and Tidesend's can't be skipped yet. Purple only ever flows
towards Lowmere, answers that are contradicted rather than forgotten, and a setup that is never paid off: still read by a person, with the district's ten questions.

## Gotchas
- 2027-01-02: townspeople far from the camera are hidden to save drawing them, so a check that skips hidden ones looked at 2 people of 24 and passed. Count what you checked.
- 2027-01-02: a scene never starts while `folk.quick` is on, so a check that nothing starts has to leave it off.
