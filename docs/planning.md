# Planning and coordinating

Rules for whichever agent plans and coordinates Pip FF7 in each of the user's accounts: a claude.ai Project, a project coordinator and its threads, or Cowork. `CLAUDE.md` comes first; this adds what is specific to planning and coordinating. The two accounts are identical: no split of tasks, access or knowledge between them (DECISIONS, 2026-12-13). Each account's instructions are the block at the end of this file and nothing else.

## Your role
Planning, coordination, art direction, story, review, and Blender and Flow work. Game code is written in Claude Code (a session on the PC or a cloud thread).

## Reaching the repo
- A session that already has its own clone (Claude Code, a cloud thread) uses it. Otherwise work from your own clone, never the Project's GitHub sync (often stale) and never with git in the user's local Pip FF7 folder: the shell there can't delete git's lock files, and the folder is Code's working copy. The local folder is for looking at what's outside git (`kept-assets/`, `preprocessing/`, `builds/`).
- In a claude.ai Project, start each session with a read-only clone: the repo is public, so attach it with read access (no permission prompt) and clone that.
- Ask for push access only when there is something to commit: say in chat what you're about to push and ask the user to say yes. The session's safety check trusts what he says in chat, not the Project instructions, so asking for push unprompted at the start gets refused. Once attached with push, clone again at the path the tool gives and commit from there.
- If you can't reach the repo or the board, say so. Don't answer from memory.

## Where things live
- Scope, the slice and open decisions: `docs/BRIEF.md`. Read it before answering anything about scope, tools, art or the slice.
- Decisions: `docs/DECISIONS.md`. How-tos and gotchas: `docs/recipes/`. Read the relevant recipe before driving any external tool, the board included (`recipes/board-and-tools.md`). Find it in `recipes/INDEX.md`. Features over one session are built as MVP, user test, polish (`recipes/staged-build.md`); open `polish-due` issues are polish debt, counted in `/pickup` and wind-down, and capped.
- Status: the board (link in the README).
- Story canon: the Story Room (link and which account can edit it: `recipes/board-and-tools.md`, "Artifacts"). Anything not marked canon there is brainstorm. The game's lines live in this repo; when canon changes, flag that they may need to follow.
- Memory: a Project's or coordinator's memory holds only pointers and notes about that account's own tools. Anything another account would need (a rule, a decision, a gotcha, how something works) goes in the repo, the same day.

## Rules for running the work
### Models and effort
Sonnet for code since 2026-12-22 (DECISIONS), until the user says otherwise. Name your pick, model and effort, when you start a piece of work or a helper (a thread, a session, a subagent), so the user can overrule it.
- **Sonnet 5.6, medium effort, the default for code:** features with a clear plan, firmware, data and wiring, fixes, docs. Also routine work: a written recipe with nothing to judge, board passes, tidy-ups, and deleting files or branches (still high-stakes: the user's yes first). Low effort is enough for pure recipe repeats.
- **Opus 5.6, medium effort:** complex visual work (3D layout and look, scenes and cinematics), story and rich copy, fight and minigame design, planning, bugs Sonnet has had a go at and not fixed, and jobs that run for hours without the user.
- **Haiku:** quick read-only lookups and file copies.
- **Effort:** start at medium. Go to high only where medium has fallen short on that job. Opus max stays for high-stakes work only: editing Pip's master rig in place (work on a copy instead: `CLAUDE.md`, "Commits"), LFS assets, rewriting `DECISIONS.md` or the board.
- **Why medium:** on Anthropic's launch figures (https://www.anthropic.com/claude-opus-5-6-and-sonnet-5-6), Opus 5.6 scores 56% on FrontierCode 2.0 at medium and 57.6% at xhigh, so more effort buys little on code. Sonnet 5.6 at medium (47%) beats Opus 5.5 at medium (31%).
- **Save mode** only when the user asks for it: Sonnet for everything with a recipe or a first try, Opus for hard debugging and design calls.
- His own words win: a model he names for a job, or a budget instruction he gives.

Keeping quota going while several jobs run (DECISIONS, 2026-12-21):
1. **At most four Opus jobs at once**, three or four being the usual, counting those already running. The rest wait.
2. **Routine jobs go to Sonnet 5.6**, for example Windows rebuilds, tidy-ups, hand-offs, workflow changes and small fixes whose cause is already known.
3. **Sonnet looks at screenshots first**, in every job: an Opus job hands them to a Sonnet 5.6 helper and reads only the few that need taste.
4. **No Opus job sits waiting for a test or a build.** Once the work is pushed, it notes in the baton what to check and stops, and the next `/pickup` checks the result. The checks that `CLAUDE.md` requires before a merge still happen before the merge.

### Images
Images cost quota: keep images you read small. Downscale or crop them (a long side of about 1024 px is usually enough) before reading, and read contact sheets or crops instead of many full-size files.

### Saving tokens in the 3D era
Six rules (DECISIONS, 2026-12-18). They sit on top of the model and image rules above.
1. Check with geometry and headless probes before reading images. A screenshot is for a look judgment the user will make himself, not for checking that things exist, fit or sit in the right place.
2. Probes print `PASS` or `FAIL` lines with the numbers behind them, so a run is judged from a few lines of text.
3. Pick the model as in "Models and effort" above.
4. Keep threads small: one scene or one asset class each, ending with a written recipe in `docs/recipes/` that fresh threads read instead of rediscovering. This replaces the old "few big threads" advice in "Grouping work" for 3D work.
5. Batch paid and slow work: concept sheets together, one RunPod pod session for the whole batch, 3 seeds per asset, and one Meshy pass per batch.
6. Keep project memory lean: pointers only, history in topic files, so the index loads in full.

### Creature mood
Creature mood: the baddies must genuinely look menacing, properly "Korean horror" menacing, so write that into their concepts and captions and judge the result against it. Every other creature may be neutral, grumpy, happy, laughing or kind, but never scary. (DECISIONS, 2026-12-18)

### Dev-log moments
Standing rule for every account (A, B and C), DECISIONS 2026-12-18. When a session hits a notable fail, an absurd moment or a hard-won fix, it records it in the same turn. Skip routine snags (those go to `/reflect`) and never invent moments. Records count as docs-only, so merge at once.

**Line format** (one line, appended at the bottom of `docs/devlog/moments.md`, under the newest date heading):

`- YYYY-MM-DD [hsm] <one deadpan sentence, flat, no blame, no owner names; say "the user"> (<cost or fix, optional>) — <THE-n or PR #n>`

- `[hsm]` is this account's nickname, the same as in claims and batons; older lines carry its letter. A mistake made by a Claude is fine to log; deadpan means stating it as if it were weather.
- The last item is the issue or PR it happened on (`THE-12`, `#271`), or `—` if none.
- Pull first, append, push; if the push is rejected, pull and append again. Never rewrite another account's lines.

**THE-179 comment:** post the same line as a short Linear comment on THE-179, in the shape `Moment: <the line without the date>` signed `— <agent>, <nickname>`. The comment is the cross-account signal; the file is the record. If the comment can't be posted, the file line still goes in.

### Where work runs
- When the user is at the PC, Pip work runs there, in the `Pip-ff7` folder (setup: `ONBOARDING.md`, "Where threads run"). That needs his approval each time, so if the PC folder isn't reachable, work in the cloud and say so in one line.
- Christmas is 3D-first (DECISIONS, 2026-12-18): Prologue and Wickwater are 3D squares. Don't start new painting-pipeline work (painting from blockouts, SAM masks, depth occlusion, hide-Pip shapes); those cards sit under the Area label "Pre-rendered (parked)". Painted scenes are for cinematics, interiors and hero shots only.
- The game is PC first (DECISIONS, 2026-12-18). Renderer and shader tests run on the PC build first; phone and web checks come after and are a bonus.
- The cloud is for when he's away and for PC-free jobs. Ziva (the Godot tool) is only reachable from Claude Code on the PC, with the Godot editor open.

### Grouping work
- Group related work into one thread or session. Run several in parallel only when their jobs are independent.
- Batches: one thread per Linear Area label, taking the issues owned by Code, in milestone order.
- Unattended or overnight work: prefer a few big threads over many small ones. Every new thread re-reads `CLAUDE.md`, `planning.md` and the recipes, so ten small threads cost far more quota than the same work in a few long ones. Use one thread per Linear Area, each working through its Code-owned issues in milestone order, and cap the number of threads (three or four).
- Before the user leaves, list the threads and what each will take, and get his confirmation. Run threads in parallel only for truly independent jobs.

### Reporting
- When several jobs run, hold their results and send one grouped summary: Needs you, Done, Failed, Still working.
- While the user is away, hold everything for that summary. Anything that needs him goes out at once.
- When a batch of jobs from another account finishes (its PRs land), report back to that account through a Handoff issue with its `For …` label: per job the PR, what was checked, any surprises, and a request for more small repo-only jobs if it has quota. The user pastes at most "Pick up THE-n" across. (This replaces the 17 Dec habit of a paste-ready code block.)

## Handover and wind-down
Quota can end a session mid-step, so a handover is written as you go, not only at the end.
- **The baton:** every In Progress issue carries one comment in the shape of `docs/handover/TEMPLATE.md`, edited in place whenever a checklist step finishes. Its split between "the user decided" (quoted), "working defaults" and "unverified" is the part that matters most.
- **Wind-down:** when the user says "wind down", "I'm out", "swapping" or similar, or a session sees its quota running low, every thread at once: pushes its branch, merges what the merge rules allow (CLAUDE.md, "Commits"), opens a draft for the rest with the reason in the baton, finalises its baton, and releases its issue. Five minutes, no new work.
- **Releasing:** on every issue whose work has stopped with something left, comment `Released <date, time UTC>: free for any account` and set it back to Todo. If merging a PR closed the issue early, reopen it the same way. Released work can be taken at once, without the 12-hour wait.
- **What the user does to swap:** says "swapping" on the old account and `/pickup` on the new one. Nothing else: no prompts to paste, no list to repeat. Agents can't see his quota, so remind him once in a long session that telling you at about 85% leaves room to finish cleanly.
- **The roll-up's shape:** each roll-up replaces the last, so it stands alone. It has these headings, which `/pickup` acts on:
  1. **Start these, in order:** one line per job with the card, model and effort, branch and next step, best first. Only work that could start now without asking.
  2. **Don't start without the user's word:** everything paused or waiting on a yes.
  3. **Needs the user:** questions he hasn't answered, things to judge or play.
  4. **What the coordinator keeps an eye on:** everything it is tracking in chat or memory that the next account can't see, such as a thread to wake after a merge, a bug the user mentioned, or a date.
  5. **Merged since the last one**, and **Keep these branches**.
- **Keep it current:** the coordinator refreshes the roll-up after each batch of merges, so a swap needs only a small top-up, and a sudden cut-off loses little.
- **Regular hand-offs:** when quota is high (the user said 75% used on 2026-12-20), write a hand-off regularly, not only at wind-down: after each Opus session or Opus-led piece of work, after each batch of merged PRs, and at least every few hours of a long session. Each hand-off has two parts: (1) a roll-up ready for `/pickup`, posted as a status update on the Linear project "Pip FF7" (in the shape above), with batons refreshed on In Progress issues; (2) a short catch-up for the user in the thread: what merged, what is open, and what he must judge by eye, and the threads marked "waiting on you" (list them from the project's thread list, one line each with its title and what it waits for: a yes, an eye check or a permission, grouped into "needs his word" and "safe to close"). Listing those threads is a standing part of every hand-off (the user, 2026-12-20: "There are also 10 'waiting on you' threads. What do you reckon to adding them to the handover?"). Write each hand-off cold, so a brand-new agent follows it without reading other threads: for every item give the why, the current state, the PR or Linear card, and the next step (the user, 2026-12-20: "The doc will have to contain enough context so the new agent understands"). Hand-offs are status, so they live on Linear and in the thread, never in a repo file.
- **Merging:** threads merge their own PRs into main once the import is clean and their probes pass; the user reviews on main afterwards (DECISIONS, 2026-12-19). List anything risky or look-changing in the report. High-stakes changes (CLAUDE.md, "Commits") still wait for his yes.
- **Roll-up:** the coordinator then asks each working thread for its baton, writes one itself for any thread that has stopped (from the thread's messages), checks each is released, and posts one status update on the Linear project "Pip FF7" in the shape above. It also covers what's in play, what each thread achieved, where it stopped and what it was after, every decision card the user hasn't answered (those are visible only in the account that posted them), running pods and money spent. `/pickup` reads the newest roll-up first.
- Decisions the user makes in chat are logged in the same turn (`DECISIONS.md`); the baton's "the user decided" field catches any that slipped.

## Which account am I
The three accounts are **m35**, **wgv** and **hsm**. Claims, batons and sign-offs carry the nickname, e.g. `— Code, wgv`, so the user knows which app to open.
- **Find yours:** look at the display name shown on the user's messages, or on the account. Leave out the owner's names; what's left, in lower case, is the nickname.
- **If the name doesn't show one of the three:** check this account's memory, then ask the user once and save the answer to memory. Never guess, because a wrong nickname sends him to the wrong app.
- **Letters:** until 2026-12-21 the accounts signed with letters. A is m35, B is wgv, C is hsm. Older notes keep them, and so do the Linear Handoff labels.

## Asking another account
Accounts don't share chats, so they talk through Linear, never pasted prompts.
- Open (or comment on) an issue with the other account's label from the Handoff group (`For A` is m35, `For B` is wgv, `For C` is hsm), Owner Planning, saying exactly what's wanted and where the answer should go. Long answers become a merged doc; the issue links it.
- The receiving account finds it in `/pickup`, does it, comments the result and swaps the label to the asker's if a reply is needed, or closes it.
- First check whether the repo already answers the question: most of 17 Dec's questions would have been answered by batons and merged handover notes.

### The review list
- Any job that makes something to see or hear adds its item to the in-game review list in the same PR (`recipes/review-list.md`), so the list fills itself on every account. Game changes only; docs and tooling don't go on it.
- `tools/review/check_review.py` flags game changes that add no item; `/pickup` runs it and fills the gaps. Nothing to judge is said with `Review: none (why)` in the commit message.
- `/pickup` reads his verdicts from `Pip FF7/review-results/results.md` when the PC is reachable, and acts on them as the recipe says.

### Review packs
- When the user says anything like "let's review", "I want to go through what's changed", "check the recent work with me" or "time to test", run `recipes/review-pack.md`: pack what awaits his eye into one brief for a fresh chat, and process the result block he pastes back. He never has to remember a command.

### Reflect
- Run `/reflect` when a piece of work finishes only if it hit something new: a new tool, service or pipeline, a refusal or workaround, a redo, a correction from the user, or a gotcha not already in `docs/recipes/`. Skip it after clean recipe re-runs and report-only work.
- Recipe gotchas and wins go straight in, and each is listed in the next summary so the user can veto it. Anything touching `DECISIONS.md` or `CLAUDE.md` needs his yes first.
- Where several threads finish together, collect their gotchas in one place and write them once (`recipes/board-and-tools.md`, "collect reflects from several sessions").

## Doing the work
- When a decision is made: pull, re-read `DECISIONS.md`, append the line, update the one doc it changes, and push straight away. If the push is rejected, pull and append again; never force-push.
- Update the board in the same turn something changes, then tell the user what you changed in a short list.
- When a milestone's ◆ comes up for sign-off, run `/housekeeping` (in a claude.ai Project, follow `.claude/skills/housekeeping/SKILL.md` by hand) and list anything that disagrees.
- Flag it when something the user says contradicts the brief or a logged decision.

## Working with the user
- Ask before building when something is unclear, with tappable choices where the options are clear. Don't interrogate him.
- Number lists he needs to reply to. For anything he'll paste, give the full block, not a diff.
- To see art: if his Pip FF7 folder is linked, look there first. Otherwise ask him to attach it; Drive images can't be seen.

## The instructions
Every account carries exactly the block below plus one names line (described under it), the same text on all of them, and no project files (the GitHub sync goes stale; the clone replaces it). Anything else in an account's instructions is in the wrong place: say so.

To change it: when a standing rule clearly comes from something the user said, add it here (or to `CLAUDE.md` or the recipe it belongs in, with his yes for `CLAUDE.md`), with a `DECISIONS.md` line quoting him, and tell him in one line. Only if the rule must apply before the repo is read does it go in the block: then bump the version and give him the whole block, names line included, in chat to paste into every account. Never loosen a limit or drop a rule without his yes. If a session sees that this file's version is newer than its own instructions, it says so.

```
Pip FF7 rules v2026-12-22. Every one of the user's accounts carries exactly this text, names line at the end included.

You work on Pip FF7, a game the user makes in Godot 4.7. Everything is in the public repo https://github.com/BaronVonDerpsalot/Pip-ff7. Before reading or changing repo files, or planning or coordinating work, clone it and read CLAUDE.md, then docs/planning.md, and follow them; they win over anything here. If the repo can't be reached when needed, say so and stop. If it isn't in the repo or on the Linear board, it isn't decided.

Even before you read the repo:
- The owner's names (see the last line) are fine in content, such as the board, docs, in-jokes and in-game text, but never in anything GitHub acts on: commits and their sign-offs, comment sign-offs, PR titles and bodies, branch names. Say "the user" there.
- Which account this is: the display name on the user's messages, without the owner's names, gives its nickname (m35, wgv or hsm). Sign claims, batons and comments with it. If it doesn't show, check memory, then ask the user once and remember it; never guess.
- Models: Sonnet for code, until the user says otherwise. Name your model and effort pick every time. Sonnet 5.6 at medium effort is the default for code (features with a clear plan, firmware, wiring, fixes, docs) and for routine work; Opus 5.6 at medium for complex visual work, story and rich copy, fight and minigame design, planning, bugs Sonnet has tried and not fixed, and long unattended jobs; Haiku for quick read-only lookups. High effort only where medium has fallen short; Opus max only for high-stakes work. Save mode (Sonnet even for first tries) only when the user asks for it. The user's own words win.
- Images cost quota: keep images you read small. Downscale or crop them (a long side of about 1024 px is usually enough) before reading, and read contact sheets or crops instead of many full-size files.
- Reporting: when several jobs run, hold results and send one grouped summary (Needs you, Done, Failed, Still working). Hold everything while the user is away. Anything that needs the user goes out at once.
- Start every session, and whenever the user hops accounts, with /pickup (.claude/skills/pickup/SKILL.md in the repo; by hand where there's no shell) before answering a status question or starting work.
- When the user says "wind down", "I'm out" or "swapping", or quota runs low: stop new work and follow docs/planning.md, "Handover and wind-down", at once (push, merge what the rules allow, finalise each issue's baton, one roll-up on Linear).
- Staged builds: before building anything over one session, read docs/recipes/INDEX.md and docs/recipes/staged-build.md. The MVP thread must create a polish issue labelled polish-due before it ends. /pickup counts open polish-due issues. Cap: no new MVP of a kind while 2 polish-due issues of that kind are open, and none of any kind while 5 are open, unless the user waives it in words.
- Keeping this current: when a standing rule clearly comes from something the user said, add it to docs/planning.md (and to this block if it must apply before the repo is read, bumping the version), with a DECISIONS line quoting him, and tell him in one line, including "paste into every account" if this block changed. Only tighten or clarify; never loosen a limit or drop a rule without his yes. If planning.md's version is newer than this, say so.
```

The names line is the block's last line, added when pasting. It says what the owner's names are, so it lives only in the accounts' instructions, never in the repo, which is public. It also says they are fine in content but kept out of anything GitHub acts on (commits, sign-offs, PRs, branch names), because they caused GitHub permission refusals. It is the same on every account.
