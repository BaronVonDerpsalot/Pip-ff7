# Recipe: the game critic

A standing reviewer that builds nothing. After each batch of fixes lands on main it goes through the fakeout, the Prologue and Wickwater, and ranks what falls flattest, with a fix for each. Any account can run it. The board issue "Standing game critic" holds the reviews, newest comment last, and the baton.

## The run
`tools/critic/critic.gd` plays the game through the real buttons in a throwaway copy, reads dialogue at a human pace, saves 960x540 stills and writes `log.tsv`. It changes nothing in the repo.

1. Get Godot 4.7.2 and, for Forward+ in the cloud, `mesa-vulkan-drivers` (`godot-cloud.md`, "cloud threads can get Godot from GitHub" and "the cloud can run Forward+ in software"). Set `GODOT=<binary>` if it isn't at `/tmp/gd/`.
2. `tools/critic/run.sh prep` copies the repo to `/tmp/critic/game` and imports it (about 4 minutes from clean).
3. `tools/critic/run.sh fast <leg>` gives timings only. `RENDERER=forward_plus tools/critic/run.sh leg <leg>` adds pictures. Output: `/tmp/critic/out/<leg>[-fast]/`. `--max=<seconds>` caps the game time.

| Leg | What it covers | Proven 21 Dec |
|---|---|---|
| `opening` | Title, fakeout, 3D marsh bowl | Yes, with pictures |
| `marsh` | The four painted marsh screens, the squirrel chase | Yes, with pictures |
| `overworld` | The Prologue's 3D land to Wickwater's gate | Yes, with pictures |
| `wickwater` | The main quest on foot, chapter by chapter | Yes, as `fast`: about 41 game minutes, 25 minutes to run beside other legs. `--from=<chapter> --to=<chapter>` does part of it, so three parts can run side by side; add `--states=<out dir of an earlier run>` to carry on from that run's save instead of a jump |
| `sights` | 13 main places, two stills each, 1.5 s apart | 12 of 13 places; the run then hit its one-hour limit in the cloud (about 1.5 to 3 minutes a place), so give it longer |
| `presses` | Each button: before, just after, a second after, and sounds started | Yes. The Lantern Market's welcome scene cuts in at `move_up`, so read `camera_left` and `menu` with care |
| `reach` | Can Pip get within Talk of every story villager and item? Run it as `fast` | Yes, all but `toad_stomper`, who only stands there in the finale |

`log.tsv` columns: game seconds, kind, detail. `DEAD` is 8 seconds or more with no new talk, bark, prompt or place. `SOUND` and `SILENCE` say what is playing, `STUCK` is where the player bot gave up, `NO_ANSWER` is Talk doing nothing.

## The review
1. Read the logs: dead stretches, silences, stuck spots, unanswered presses.
2. Tile the stills into contact sheets (about 1,000 px wide). A Sonnet helper may flag plain faults across the bulk; the critic, on Opus, judges the sheets and the shortlisted moments, and does the ranking.
3. Judge in the order of "What polish means here" in `docs/plans/christmas-plan.md`, by whether Christine would notice.
4. Check each finding against the open board issues and that plan. If it is planned already, name the issue instead of raising it again.
5. Post one comment on the critic issue, then the short version to the user: the top five in plain words with a fix each, what got better or worse since last time, then the full list.
6. Say which findings were seen and which are guesses. Timing feel, music, jokes and pad feel are the user's to judge. Be blunt: the user knows AI is too kind to its own work.

## Gotchas
- 2026-12-21: `--fixed-fps 30` still runs physics at 60 a second, so a clock adding 1/30 per physics step runs double. The critic adds the step's own delta.
- 2026-12-21: drawing is off between stills (`RenderingServer.render_loop_enabled`), which makes the software renderer bearable. Loading and pop-in seen here say nothing about the user's PC.
- 2026-12-21: to check it on a new leg, run it alone: four at once starve Wickwater's loading.
- 2026-12-21: the bot walks well-chosen routes without hesitating, so its dead stretches are the least a real player would have.
- 2026-12-21: the bot can circle a villager for ever, because he keeps moving and so never counts as stuck. Each stretch now has a time limit, and `up_to` stops him where Talk would work. `STUCK` near a festival trigger or the bandstand is the bot aiming at a solid middle, not a fault in the game.
- 2026-12-21: await a press before taking a still. The still pauses the game, so a fart let go during it counted as a long charge and never woke the frog.
- 2026-12-21: main moves during a review. Before writing it up, pull, `prep` a second copy with `WORK=/tmp/critic2`, and replay whatever changed: the Prologue was rewritten and repainted while the first review ran.
- 2026-12-21: a leg that starts in the town has no music, because the marsh's music is what carries on into it. Say which you mean.
- 2026-12-22: the wide squares' roads wind now, so a straight line between two places gets the bot lost. `_route` and `_local_path` in `critic.gd` are the playthrough bot's; if the map changes again, copy from there.
- 2026-12-22: a villager at x or z of 50,000 or more has been put away until their turn. It isn't a place to walk to, and `STUCK` there is the bot's fault.
- 2026-12-22: the marsh with pictures in Forward+ makes about one still a minute in the cloud. Run it `fast`, and photograph the few moments that matter with a small autoload probe.
- 2026-12-22: count the `BARK` lines (`grep BARK log.tsv | cut -f3 | sort | uniq -c | sort -rn`). Repeats don't show in stills and were the worst thing in review 2.
- 2026-12-22: check a fix on the numbers that found it, over a whole leg. The first go at the repeats passed its tests and a quick look, and still said one line 10 times.
