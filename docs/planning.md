# Planning and coordinating

Rules for every agent on Pip FF7, in each of the user's three accounts. `CLAUDE.md` comes first; this adds how the work is run. **If you plan, coordinate or start other threads** (a claude.ai Project, a project coordinator, Cowork), also read `docs/coordinating.md`. A thread doing one job doesn't need it. The three accounts are identical: no split of tasks, access or knowledge between them (DECISIONS, 2026-12-13 and 2026-12-16).

## Which account am I
The three accounts are **m35**, **wgv** and **hsm**. Claims, batons and sign-offs carry the nickname, e.g. `— Code, wgv`, so the user knows which app to open.
- **Find yours:** look at the display name shown on the user's messages, or on the account. Leave out the owner's names; what's left, in lower case, is the nickname.
- **If the name doesn't show one of the three:** check this account's memory, then ask the user once and save the answer to memory. Never guess, because a wrong nickname sends him to the wrong app.
- **Letters:** until 2026-12-21 the accounts signed with letters. A is m35, B is wgv, C is hsm. Older notes keep them, and so do the Linear Handoff labels.

## Rules for running the work

### Models and effort
Sonnet for code since 2026-12-22 (DECISIONS), until the user says otherwise. Name your pick, model and effort, when you start a piece of work or a helper (a thread, a session, a subagent), so the user can overrule it. Before you pick, read `model-log.md`, "What it says so far": how past picks turned out, by kind of job.
- **Sonnet 5.6, medium effort, the default for code:** features with a clear plan, firmware, data and wiring, fixes, docs. Also routine work: a written recipe with nothing to judge, board passes, tidy-ups, and deleting files or branches (still high-stakes: the user's yes first). Low effort is enough for pure recipe repeats.
- **Opus 5.6, medium effort:** complex visual work (3D layout and look, scenes and cinematics), story and rich copy, fight and minigame design, planning, bugs Sonnet has had a go at and not fixed, and jobs that run for hours without the user.
- **Haiku:** quick read-only lookups, simple fetching and file copies, nothing else. Anything with decisions in it is Sonnet or up.
- **Effort:** start at medium. Go to high only where medium has fallen short on that job. Opus max stays for high-stakes work only: editing Pip's master rig in place (work on a copy instead: `CLAUDE.md`, "Commits"), LFS assets, rewriting `DECISIONS.md` or the board.
- **Why medium:** on Anthropic's launch figures (https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6), Opus 5.6 scores 56% on FrontierCode 2.0 at medium and 57.6% at xhigh, so more effort buys little on code. Sonnet 5.6 at medium (47%) beats Opus 5.5 at medium (31%).
- **Save mode** only when the user asks for it: Sonnet for everything with a recipe or a first try, Opus for hard debugging and design calls.
- His own words win: a model he names for a job, or a budget instruction he gives.

Keeping quota going while several jobs run (DECISIONS, 2026-12-21):
1. **At most four Opus jobs at once**, three or four being the usual, counting those already running. The rest wait.
2. **Routine jobs go to Sonnet 5.6**, for example Windows rebuilds, tidy-ups, hand-offs, workflow changes and small fixes whose cause is already known.
3. **Sonnet looks at screenshots first**, in every job: an Opus job hands them to a Sonnet 5.6 helper and reads only the few that need taste.
4. **No Opus job sits waiting for a test or a build.** Once the work is pushed, it notes in the baton what to check and stops, and the next `/pickup` checks the result. The checks that `CLAUDE.md` requires before a merge still happen before the merge.

### Long threads cost more
Measured on three finished threads, 25 Dec 2026 (one ordinary small job, one medium, one long):
- **Each step re-reads the whole thread so far.** Between a third and two fifths of an ordinary job's cost was that. So put related commands in one call, and don't print a file or log you only need a line of.
- **After about an hour's quiet, the next message pays to read the whole thread again.** One short reply to a thread idle for two hours cost as much as half a small job. So finish the merge, the baton and the card before you stop; for more work, a cold thread is dropped for a fresh one unless it is still small (`coordinating.md`, "Grouping work").
- **Read big files by section:** `grep -n '^#'` a recipe over 10 KB, then read the part you need. Cut wide output (`| cut -c1-300 | head -40`).
- **Load a connector tool only when `board.py` can't do the job.** Each Linear tool's description is long and stays in the thread for good.

### Images
Images cost quota: keep images you read small. Downscale or crop them (a long side of about 1024 px is usually enough) before reading, and read contact sheets or crops instead of many full-size files.

### Saving tokens in the 3D era
Six rules (DECISIONS, 2026-12-18). They sit on top of the model and image rules above.
1. Check with geometry and headless probes before reading images. A screenshot is for a look judgment the user will make himself, not for checking that things exist, fit or sit in the right place.
2. Probes print `PASS` or `FAIL` lines with the numbers behind them, so a run is judged from a few lines of text.
3. Pick the model as in "Models and effort" above.
4. Keep threads to one place: one scene or one asset class each, ending with a written recipe in `docs/recipes/` that fresh threads read instead of rediscovering. When to keep one going or drop it, and how many to run: `coordinating.md`, "Grouping work".
5. Batch paid and slow work: concept sheets together, one RunPod pod session for the whole batch, 3 seeds per asset, and one Meshy pass per batch.
6. Keep project memory lean: pointers only, history in topic files, so the index loads in full.

### Creature mood
Creature mood: the baddies must genuinely look menacing, properly "Korean horror" menacing, so write that into their concepts and captions and judge the result against it. Every other creature may be neutral, grumpy, happy, laughing or kind, but never scary. (DECISIONS, 2026-12-18)

### New meshes
Low poly is the standard for new meshes. Budgets and how to slim one: `recipes/new-models.md`. (DECISIONS, 2026-12-25)

### Dev-log moments
Standing rule for every account, DECISIONS 2026-12-18. When a session hits a notable fail, an absurd moment or a hard-won fix, it records it in the same turn. Skip routine snags (those go to `/reflect`) and never invent moments. Records count as docs-only, so merge at once.

**Line format** (one line, appended at the bottom of `docs/devlog/moments.md`, under the newest date heading):

`- YYYY-MM-DD [hsm] <one deadpan sentence, flat, no blame, no owner names; say "the user"> (<cost or fix, optional>) — <THE-n or PR #n>`

- `[hsm]` is this account's nickname, the same as in claims and batons; older lines carry its letter. A mistake made by a Claude is fine to log; deadpan means stating it as if it were weather.
- The last item is the issue or PR it happened on (`THE-12`, `#271`), or `—` if none.
- Pull first, append, push; if the push is rejected, pull and append again. Never rewrite another account's lines.

**THE-179 comment:** post the same line as a short Linear comment on THE-179, in the shape `Moment: <the line without the date>` signed `— <agent>, <nickname>`. The comment is the cross-account signal; the file is the record. If the comment can't be posted, the file line still goes in.

## Handover and wind-down
Quota can end a session mid-step, so a handover is written as you go, not only at the end.
- **The baton:** every In Progress issue carries one comment in the shape of `docs/handover/TEMPLATE.md`, edited in place whenever a checklist step finishes. Its split between "the user decided" (quoted), "working defaults" and "unverified" is the part that matters most.
- **"Nearly there":** the user says it at about 75% of the weekly quota: finish only what is open and start nothing big. From 85% until a fresh weekly quota (a reset or another account), see "One at a time". "Swapping", whenever it is said, is the wind-down below.
- **One at a time:** from 85% of the weekly quota, properly new work goes one thread at a time, and the other new work is parked with its batons current. Bug fixes carry on as normal (the user, 2027-01-01). Before each new-work thread starts, the coordinator says what is next and roughly how big it is, so the user can veto it. It goes ahead unless they say no (the coordinator's reading, not yet confirmed).
- **Reading the quota:** a session in the Claude desktop app on the PC may have the app's own `mcp__ccd_session_mgmt__get_usage` tool (load it with ToolSearch). It returns the 5-hour and weekly percentages and reset times for the account that session runs on. Where it exists, check it before starting a big job and between jobs, and apply the thresholds above without waiting to be told. Say which account and when you read it, and don't apply one account's numbers to another. Its `plan` name has been reported wrong, so go by the percentages. Anthropic doesn't document the tool and we haven't seen it in our own sessions yet. Cloud threads can't read the quota.
- **"Breather" (the five-hour limit):** the user says it at about 85% of the five-hour limit, with the reset time if they can see it. Each job is checked before it downs tools: a small one, or one near its end, runs to the finish and merges. The rest push, merge what the merge rules allow, bring their batons up to date and stop at a tidy point. Issues stay claimed: no release, roll-up or handover. The coordinator schedules a message to itself for just after the reset (asking for the time if not given), then restarts the threads that were working. To keep going instead, the user swaps accounts, and "swapping" works as usual. If the limit hits with no warning, the coordinator checks what stopped and restarts it once the user writes after the reset.
- **Nothing left behind:** the handover lists whatever exists only in the account being left (its notes, its project files, builds, choices settled there that aren't in the repo) and moves it where every account can reach it. Private things, such as the phone signing key and licensed music, go to the PC's private `kept-assets/`, never into the public repo or onto the board. With the PC off, the handover says what is waiting and where. `/pickup` checks that list.
- **Wind-down:** when the user says "wind down", "I'm out", "swapping" or similar, or a session sees its quota about to run out (85% alone means "One at a time", not this), every thread at once: pushes its branch, merges what the merge rules allow (CLAUDE.md, "Commits"), opens a draft for the rest with the reason in the baton, finalises its baton, and releases its issue. Five minutes, no new work.
- **The look back before a swap:** the main chat runs `recipes/look-back.md` at "nearly there", or after the roll-up at "swapping": were the models and effort right, why did work come back, what did the user say twice, what cost too much, were threads dropped at the right time, and did the last lessons get used. Project notes stay in one account, so lessons go into the repo, minus anything private. About ten minutes, and the one exception to the wind-down's "no new work".
- **A recommendation:** the wind-down roll-up says what the last coordinator recommends doing next, with the reasons, marked as a recommendation and not a decision.
- **Releasing:** on every issue whose work has stopped with something left, comment `Released <date, time UTC>: free for any account` and set it back to Todo. If merging a PR moved the issue to In Review with work still left, set it back the same way. Released work can be taken at once, without the 12-hour wait.
- **Merging:** threads merge their own PRs into main once the import is clean and their probes pass; the user reviews on main afterwards (DECISIONS, 2026-12-19). List anything risky or look-changing in the report. High-stakes changes (CLAUDE.md, "Commits") still wait for his yes.
- Decisions the user makes in chat are logged in the same turn (`DECISIONS.md`); the baton's "the user decided" field catches any that slipped.
- **Roll-ups and regular hand-offs:** the coordinator's job (`coordinating.md`, "Roll-ups and hand-offs").

### The review list
- Any job that makes something to see or hear adds its item to the in-game review list in the same PR (`recipes/review-list.md`), so the list fills itself on every account. Game changes only; docs and tooling don't go on it.
- `tools/review/check_review.py` flags game changes that add no item; `/pickup` runs it and fills the gaps. Nothing to judge is said with `Review: none (why)` in the commit message.
- `/pickup` reads his verdicts from `Pip FF7/review-results/results.md` when the PC is reachable, and acts on them as the recipe says.
- After every batch of verdicts, pasted notes or in-game, tidy the list for next time without being asked: what wasn't reached stays in, what's being fixed waits off it (`recipes/review-call.md`, "Then tidy the list for next time").

### Reflect
- Every merge that changes the game updates a recipe or says `Recipe: none (why)` (`CLAUDE.md`, "Commits"). That is separate from `/reflect`.
- Run `/reflect` when a piece of work finishes only if it hit something new: a new tool, service or pipeline, a refusal or workaround, a redo, a correction from the user, or a gotcha not already in `docs/recipes/`. Skip it after clean recipe re-runs and report-only work.
- Recipe gotchas and wins go straight in, and each is listed in the next summary so the user can veto it. Anything touching `DECISIONS.md` or `CLAUDE.md` needs his yes first.
- Where several threads finish together, collect their gotchas in one place and write them once (`recipes/board-and-tools.md`, "collect reflects from several sessions").

## Doing the work
- **Phone builds:** only at certain milestones and when the user asks, never after every job (the user, 2026-12-28). My reading of the milestones, which they haven't named: a district finished, a big new feature playable from start to finish, or a batch of linked jobs all merged. One thread makes the build for the whole batch.
- When a decision is made: pull, search `DECISIONS.md` for the subject (`grep -in <word> docs/DECISIONS.md | cut -c1-300`) and read its last few lines, never the whole file (about 37,000 tokens), append the line, update the one doc it changes, and push straight away. If the push is rejected, pull and append again; never force-push.
- Update the board in the same turn something changes, then tell the user what you changed in a short list.
- Board changes go through `tools/status/board.py` where it covers them (`recipes/board-and-tools.md`, "board.py").
- When a milestone's ◆ comes up for sign-off, run `/housekeeping` (in a claude.ai Project, follow `.claude/skills/housekeeping/SKILL.md` by hand) and list anything that disagrees.
- Flag it when something the user says contradicts the brief or a logged decision.

## In coordinating.md
"Your role", "Reaching the repo", "Where things live", "Where work runs", "Grouping work", "Reporting", "Roll-ups and hand-offs", "Asking another account", "Review packs", "Working with the user" and "The instructions" are in `docs/coordinating.md`.

## Instructions version
Pip FF7 rules v2027-01-01. The block each project carries is in `docs/coordinating.md`, "The instructions"; keep the two versions the same.
