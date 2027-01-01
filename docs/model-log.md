# Which model did which job, and how it went

Read the first section before picking a model for a job. The rules themselves are in `planning.md`, "Models and effort"; this is the evidence, and it changes no default: only the user does that. Kept up by the look back at each account swap (`recipes/look-back.md`).

## What it says so far
Newest look back: 2027-01-01T19:30, m35 (31 Dec and 1 Jan, 23 threads, all at medium effort), topped up at 20:10 UTC with two more threads and no new verdicts. "Sent back" means the user asked for a fix. Small numbers, and the jobs weren't equally hard, so these are hints.

- **Fixes from his review notes: Sonnet holds up.** Four threads, 12 items passed and 9 sent back, about $19 in all. Opus on similar fixes: three threads, 3 passed and 5 sent back, about $38, on harder jobs (story scenes, district loading).
- **A first version gets sent back whoever builds it.** Opus: four threads, 2 passed and 11 sent back. Sonnet: one thread, 0 and 6. So plan a second round, and keep the first one small.
- **Puzzles, fights and teaching the player: Opus, as the rule already says.** The Swamp Wood went to Sonnet and all six items came back, several for design: the stump puzzle couldn't be understood, the posts weren't explained, and he never needed Firefly. Opus then redid the Firefly part for about $4. Whether Opus would have got the whole wood right first time isn't shown.
- **One showy effect per thread is cheap on Opus:** farts, the nebula pool and Firefly's light cost $4 to $7 each, with 2 passed and 1 sent back.
- **Sent back twice means change something.** Swirl eyes (273), the night sky (291), "Crazy, not stupid" (314) and the walk up to The Divide (312) each came back a second time. Before a third go, reread his exact words and name what the last fix missed; if it was a bug Sonnet couldn't crack, it goes to Opus.
- **Effort: nothing learned yet.** Every thread ran at medium, so there is nothing to compare.

## The jobs
One row per thread that had a verdict, or went notably well or badly. No verdicts here: `python3 tools/status/lookback.py` works them out from git, so one that lands after a swap still finds its row. Cost is the session's own estimate at API prices, not a bill, and includes everything the thread did. Over 40 rows, delete the oldest once the section above covers them.

| Date | Thread | Job | Kind | Model, effort | Cost | Account |
|---|---|---|---|---|---|---|
| 2026-12-31 | session_01PnrRrF4SnBUgQshUEX5632 | Small faults from the reviews | fixes | Sonnet 5.6, medium | $4.0 | m35 |
| 2026-12-31 | session_01PnrRrF7iycdFeznDRPx3PQ | The Divide's run-through bugs | fixes | Sonnet 5.6, medium | $3.3 | m35 |
| 2026-12-31 | session_01PnrRrK2hxqthTGbr4Gij39 | Finding your way | fixes | Sonnet 5.6, medium | $3.2 | m35 |
| 2026-12-31 | session_01PnrRrGNWkiJbamVEv94diT | The Divide's story scenes | fixes, story | Opus 5.6, medium | $12.6 | m35 |
| 2026-12-31 | session_01PnrRrGdbcUEK1PqRkXZcKa | Tidesend walkable in grey | first version | Opus 5.6, medium | $27.4 | m35 |
| 2026-12-31 | session_01PnrRrJEJgopgg4eDzNtHw6 | Tidesend on one map | first version | Opus 5.6, medium | $15.1 | m35 |
| 2026-12-31 | session_01PnrRrFJuvQvthq7TFmj3tS | The insult market, both goes | first version, then a rework | Opus 5.6, medium | $12.8 | m35 |
| 2027-01-01 | session_01PnrRrFJ6KhqCzF7U45Z6NU | The Swamp Wood | first version | Sonnet 5.6, medium | $8.4 | m35 |
| 2027-01-01 | session_01PnrRrH8JWq4R5BhU53j8wv | The Strand, and Day 2's ending | first version | Opus 5.6, medium | $40.4 | m35 |
| 2027-01-01 | session_01PnrRrKLbyw6oQM3qAzP3Gj | Stuck and broken spots | fixes | Sonnet 5.6, medium | $6.3 | m35 |
| 2027-01-01 | session_01PnrRrKG2AYakmYbnomprD3 | New Year's small faults | fixes | Sonnet 5.6, medium | $8.3 | m35 |
| 2027-01-01 | session_01PnrRrJiaYpzGgwxLwnWTT7 | District loading | fixes, hard | Opus 5.6, medium | $16.9 | m35 |
| 2027-01-01 | session_01PnrRrHsmvgK5aoEyoULmZk | Slower story beats | fixes, story | Opus 5.6, medium | $8.2 | m35 |
| 2027-01-01 | session_01PnrRrK2ovAtJUGxB7FzLbL | Cypress stealth, tense | rework | Opus 5.6, medium | $9.2 | m35 |
| 2027-01-01 | session_01PnrRrGPzJgHaRVzNNoK24S | Farts bend light and grass | one effect | Opus 5.6, medium | $4.8 | m35 |
| 2027-01-01 | session_01PnrRrHMpMm6dT3dxu59AU9 | Nebula pool | one effect | Opus 5.6, medium | $6.5 | m35 |
| 2027-01-01 | session_01PnrRrFhgeLWtBHLx161NWd | Firefly's light | one effect | Opus 5.6, medium | $4.3 | m35 |
| 2027-01-01 | session_01PnrRrJ2hgcH1bGTzDk66nT | Rooms behind windows | one effect | Opus 5.6, medium | $8.7 | m35 |
| 2027-01-01 | session_01PnrRrHRi2ABYmVpaviTMHh | Puddles that reflect | one effect | Opus 5.6, medium | $9.2 | m35 |
| 2027-01-01 | session_01PnrRrGThHuNqhHsTf8mDbp | Sand, mud and sea | one effect | Opus 5.6, medium | $10.3 | m35 |
| 2027-01-01 | session_01PnrRrKUpbE4WV8VAdCpJoR | The giant in the cliff | first version | Opus 5.6, medium | $19.4 | m35 |
| 2027-01-01 | session_01PnrRrHQZZ1ADqje9x6x2y8 | New Year's Day review faults | fixes | Sonnet 5.6, medium | $9.0 | m35 |
| 2027-01-01 | session_01PnrRrFF8UXZSY3d56sWTeM | Firefly's tricks, taught | rework | Opus 5.6, medium | $4.1 | m35 |
| 2027-01-01 | session_01PnrRrG96rVttmGfh78dAoU | Climb and sprint animations | rework | Opus 5.6, medium | $3.9 | m35 |
| 2027-01-01 | session_01PnrRrJAie4W9CvDGwJvw82 | Camp scene, and the finale part built | rework, then first version | Opus 5.6, medium | $9.2 | m35 |
| 2027-01-01 | session_01QtXT7jLJTZMR3k41PNdsx4 | Strand buildings, Trial B: the plan and the rough picture (a Sonnet thread builds it) | plan | Opus 5.6, medium | at the look back | wgv |
| 2027-01-01 | session_01QtXT7j4aQcMriE4NSv9BdZ | Trial A: hats on the Strand and gear polish | small, clear features and fixes | Sonnet 5.6, low | not read | wgv |
| 2027-01-01 | session_01QtXT7g2KPjdLaD6xF5tkhg | Strand buildings, Trial B: built from the plan | build from a plan | Sonnet 5.6, medium | not read | wgv |
