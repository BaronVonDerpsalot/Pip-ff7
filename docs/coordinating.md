# Coordinating

For whichever agent plans, coordinates or starts threads for Pip FF7: a claude.ai Project, a project coordinator, or Cowork. Read `CLAUDE.md` and `docs/planning.md` first; this adds what a thread doing one job doesn't need. Each account's instructions are the block at the end of this file and nothing else.

## Your role
Planning, coordination, art direction, story, review, and Blender and Flow work. Game code is written in Claude Code (a session on the PC or a cloud thread).

## The chat's own model
The coordinator chat runs on Sonnet 5.6, low effort (a project's chat is capped at low). Suggest Opus, once and in one line, when the chat turns into a long back-and-forth on story, design or planning, or when Sonnet has misread the user twice. A single meaty job goes to an Opus thread instead. Suggest going back to Sonnet when that's over. Each suggestion to switch, either way, also says what he'd do well to concentrate on chatting about once switched. Only the user switches it.

## Reaching the repo
- A session that already has its own clone (Claude Code, a cloud thread) uses it. Otherwise work from your own clone, never the Project's GitHub sync (often stale) and never with git in the user's local Pip FF7 folder: the shell there can't delete git's lock files, and the folder is Code's working copy. The local folder is for looking at what's outside git (`kept-assets/`, `preprocessing/`, `builds/`).
- In a claude.ai Project, start each session with a read-only clone: the repo is public, so attach it with read access (no permission prompt) and clone that.
- Ask for push access only when there is something to commit: say in chat what you're about to push and ask the user to say yes. The session's safety check trusts what he says in chat, not the Project instructions, so asking for push unprompted at the start gets refused. Once attached with push, clone again at the path the tool gives and commit from there.
- If you can't reach the repo or the board, say so. Don't answer from memory.

## Where things live
- Scope, the slice and open decisions: `docs/BRIEF.md`. Read it before answering anything about scope, tools, art or the slice.
- Decisions: `docs/DECISIONS.md`. How-tos and gotchas: `docs/recipes/`. Read the relevant recipe before driving any external tool, the board included (`recipes/board-and-tools.md`). Find it in `recipes/INDEX.md`. Features over one session are built as MVP, user test, polish (`recipes/staged-build.md`); open `polish-due` issues are polish debt, counted in `/pickup` and wind-down, with a polite nag past the cap.
- Status: the board (link in the README).
- Story canon: the Story Room (link and which account can edit it: `recipes/board-and-tools.md`, "Artifacts"). Anything not marked canon there is brainstorm. The game's lines live in this repo; when canon changes, flag that they may need to follow.
- Memory: a Project's or coordinator's memory holds only pointers and notes about that account's own tools. Anything another account would need (a rule, a decision, a gotcha, how something works) goes in the repo, the same day.

## Where work runs
- When the user is at the PC, Pip work runs there, in the `Pip-ff7` folder (setup: `ONBOARDING.md`, "Where threads run"). That needs his approval each time, so if the PC folder isn't reachable, work in the cloud and say so in one line.
- Christmas is 3D-first (DECISIONS, 2026-12-18): Prologue and Wickwater are 3D squares. Don't start new painting-pipeline work (painting from blockouts, SAM masks, depth occlusion, hide-Pip shapes); those cards sit under the Area label "Pre-rendered (parked)". Painted scenes are for cinematics, interiors and hero shots only.
- The game is PC first (DECISIONS, 2026-12-18). Renderer and shader tests run on the PC build first; phone and web checks come after and are a bonus.
- The cloud is for when he's away and for PC-free jobs. Ziva (the Godot tool) is only reachable from Claude Code on the PC, with the Godot editor open.

## Grouping work
What a thread costs is mostly rereading itself, so group what shares files and let go of a thread once it is cold or full. Five rules (the user's yes, DECISIONS, 2027-01-01):
1. **Group by place, not by type.** Jobs in the same place or the same files share a thread (ten hats); two jobs with only a Linear label in common don't (a hat and a kart). For 3D work that is one scene or one asset class.
2. **Keep going while it's warm.** The next job is in the same place and the thread worked within the last hour: it stays there.
3. **Drop it once it's cold,** about an hour's quiet, unless it is still small (under about 200,000 tokens; a thread is born at about 130,000). The next job starts a fresh thread from the baton and the recipe.
4. **Drop it when it's well filled** (about 300,000 of the 500,000 tokens), even if warm, when the next job is a big one. Small jobs can still go in.
5. **Save up tiny jobs** until there are a few for the same place.

- **Check before sending a thread more work:** `get_session` on it, between its turns: `context_usage.used_tokens` is how full it is, `updated_at` roughly when it last worked.
- **His late feedback often finds the thread cold,** so a fresh one is only as good as the notes. A thread leaves its baton and recipe fit for a stranger before it stops.
- **The cut-offs are a first go,** from five Opus threads on 2027-01-01; the look back rechecks them (`recipes/look-back.md`). Worked out from those threads' own cost estimates, not a price list: about $0.20 per million tokens reread warm, $8 loaded fresh, $20 written. A fresh thread's first 130,000 tokens (measured on two Sonnet threads, 2027-01-01) cost about $1, or $1.50 once it has read up on the job, and waking a big cold one $2 to $3. Loading was about $23 of the Strand thread's $40, from waking cold and from compaction, which can't be told apart.
- Run threads in parallel only when their jobs are independent. Unattended or overnight: a few threads with several related jobs each, each in milestone order, capped at three or four.
- Before the user leaves, list the threads and what each will take, and get his confirmation.

## Reporting
- When several jobs run, hold their results and send one grouped summary: Needs you, Done, Failed, Still working.
- A status report gives the count of open `polish-due` issues: the user wants to see it.
- While the user is away, hold everything for that summary. Anything that needs him goes out at once.
- When a batch of jobs from another account finishes (its PRs land), report back to that account through a Handoff issue with its `For …` label: per job the PR, what was checked, any surprises, and a request for more small repo-only jobs if it has quota. The user pastes at most "Pick up THE-n" across. (This replaces the 17 Dec habit of a paste-ready code block.)

## Roll-ups and hand-offs
The baton, wind-down and releasing are in `planning.md`, "Handover and wind-down".
- **What the user does to swap:** says "nearly there" at about 75% of the weekly quota, works one thread at a time from about 85% (`planning.md`, "One at a time"), says "swapping" whenever ready to move on the old account and `/pickup` on the new one. Nothing else: no prompts to paste, no list to repeat. Cloud agents can't see his quota (a desktop-app session may: `planning.md`, "Reading the quota"), so remind him once in a long session that those two calls leave room to finish cleanly.
- **The roll-up's shape:** each roll-up replaces the last, so it stands alone. It has these headings, which `/pickup` acts on:
  1. **Start these, in order:** one line per job with the card, model and effort, branch and next step, best first. Only work that could start now without asking.
  2. **Don't start without the user's word:** everything paused or waiting on a yes.
  3. **Needs the user:** questions he hasn't answered, things to judge or play.
  4. **What the coordinator keeps an eye on:** everything it is tracking in chat or memory that the next account can't see, such as a thread to wake after a merge, a bug the user mentioned, or a date.
  - At a wind-down, also **What I recommend next**, with the reasons (`planning.md`, "Handover and wind-down").
  5. **Merged since the last one**, and **Keep these branches**.
  6. **Look back:** done or not, and its lessons in a line each (`recipes/look-back.md`).
  7. **Only in the old account:** what was moved and to where, and what still waits (`planning.md`, "Nothing left behind"). Never name a private file's contents or a key on the board.
- **Keep it current:** the coordinator refreshes the roll-up after each batch of merges, so a swap needs only a small top-up, and a sudden cut-off loses little.
- **Regular hand-offs:** when quota is high (the user said 75% used on 2026-12-20), write a hand-off regularly, not only at wind-down: after each Opus session or Opus-led piece of work, after each batch of merged PRs, and at least every few hours of a long session. Each hand-off has two parts: (1) a roll-up ready for `/pickup`, posted as a status update on the Linear project "Pip FF7" (in the shape above), with batons refreshed on In Progress issues; (2) a short catch-up for the user in the thread: what merged, what is open, and what he must judge by eye, and the threads marked "waiting on you" (list them from the project's thread list, one line each with its title and what it waits for: a yes, an eye check or a permission, grouped into "needs his word" and "safe to close"). Listing those threads is a standing part of every hand-off (the user, 2026-12-20: "There are also 10 'waiting on you' threads. What do you reckon to adding them to the handover?"). Write each hand-off cold, so a brand-new agent follows it without reading other threads: for every item give the why, the current state, the PR or Linear card, and the next step (the user, 2026-12-20: "The doc will have to contain enough context so the new agent understands"). Hand-offs are status, so they live on Linear and in the thread, never in a repo file.
- **Roll-up:** the coordinator then asks each working thread for its baton, writes one itself for any thread that has stopped (from the thread's messages), checks each is released, and posts one status update on the Linear project "Pip FF7" in the shape above. It also covers what's in play, what each thread achieved, where it stopped and what it was after, every decision card the user hasn't answered (those are visible only in the account that posted them), running pods and money spent. `/pickup` reads the newest roll-up first.

## Asking another account
Accounts don't share chats, so they talk through Linear, never pasted prompts.
- Open (or comment on) an issue with the other account's label from the Handoff group (`For A` is m35, `For B` is wgv, `For C` is hsm), Owner Planning, saying exactly what's wanted and where the answer should go. Long answers become a merged doc; the issue links it.
- The receiving account finds it in `/pickup`, does it, comments the result and swaps the label to the asker's if a reply is needed, or closes it.
- First check whether the repo already answers the question: most of 17 Dec's questions would have been answered by batons and merged handover notes.

## Review runs
- When the user says "review run" (or that they want to do one), post the call block from `recipes/review-call.md` in chat at once, with the current top items filled in. That file also says what to do with the `REVIEW NOTES` block they paste back.

## Review packs
- When the user says anything like "let's review", "I want to go through what's changed", "check the recent work with me" or "time to test", run `recipes/review-pack.md`: pack what awaits his eye into one brief for a fresh chat, and process the result block he pastes back. He never has to remember a command.

## Working with the user
- Ask before building when something is unclear, with tappable choices where the options are clear. Don't interrogate him.
- Number lists he needs to reply to. For anything he'll paste, give the full block, not a diff.
- To see art: if his Pip FF7 folder is linked, look there first. Otherwise ask him to attach it; Drive images can't be seen.

## The instructions
Every account carries exactly the block below plus one names line (described under it), the same text on all of them, and no project files (the GitHub sync goes stale; the clone replaces it). Anything else in an account's instructions is in the wrong place: say so.

To change it: when a standing rule clearly comes from something the user said, add it to `planning.md` or here (or to `CLAUDE.md` or the recipe it belongs in, with his yes for `CLAUDE.md`), with a `DECISIONS.md` line quoting him, and tell him in one line. Only if the rule must apply before the repo is read does it go in the block: then bump the version, here and in `planning.md`. Each account's `/pickup` then updates its own project (step 2 of the skill), so there is nothing to paste; only where it can't, give him the whole block, names line included. Never loosen a limit or drop a rule without his yes. If a session sees that the version on `main` is newer than its own instructions, it updates them the same way.

```
Pip FF7 rules v2027-01-01. Every one of the user's accounts carries exactly this text, names line at the end included.

You work on Pip FF7, a game the user makes in Godot 4.7. Everything is in the public repo https://github.com/BaronVonDerpsalot/Pip-ff7. Before reading or changing repo files, or planning or coordinating work, clone it and read CLAUDE.md, then docs/planning.md, and follow them; they win over anything here. If the repo can't be reached when needed, say so and stop. If it isn't in the repo or on the Linear board, it isn't decided.

Even before you read the repo:
- The owner's names (see the last line) are fine in content, such as the board, docs, in-jokes and in-game text, but never in anything GitHub acts on: commits and their sign-offs, comment sign-offs, PR titles and bodies, branch names. Say "the user" there.
- Which account this is: the display name on the user's messages, without the owner's names, gives its nickname (m35, wgv or hsm). Sign claims, batons and comments with it. If it doesn't show, check memory, then ask the user once and remember it; never guess.
- Models: Sonnet for code, until the user says otherwise. Name your model and effort pick every time. Sonnet 5.6 at medium effort is the default for code (features with a clear plan, firmware, wiring, fixes, docs) and for routine work; Opus 5.6 at medium for complex visual work, story and rich copy, fight and minigame design, planning, bugs Sonnet has tried and not fixed, and long unattended jobs; Haiku for quick read-only lookups. High effort only where medium has fallen short; Opus max only for high-stakes work. Save mode (Sonnet even for first tries) only when the user asks for it. The user's own words win.
- Images cost quota: keep images you read small. Downscale or crop them (a long side of about 1024 px is usually enough) before reading, and read contact sheets or crops instead of many full-size files.
- Reporting: when several jobs run, hold results and send one grouped summary (Needs you, Done, Failed, Still working). Hold everything while the user is away. Anything that needs the user goes out at once.
- Start every session, and whenever the user hops accounts, with /pickup (.claude/skills/pickup/SKILL.md in the repo; by hand where there's no shell) before answering a status question or starting work.
- When the user says "wind down", "I'm out" or "swapping", or quota runs low: stop new work and follow docs/planning.md, "Handover and wind-down", at once (push, merge what the rules allow, finalise each issue's baton, one roll-up on Linear).
- Staged builds: before building anything over one session, read docs/recipes/INDEX.md and docs/recipes/staged-build.md. The MVP thread must create a polish issue labelled polish-due before it ends. /pickup counts open polish-due issues. The cap is a polite nag, not a stop: when a new MVP starts while 2 polish-due issues of its kind are open, or 5 of any kind, build it, and tell the user in one line how many are waiting.
- Keeping this current: when a standing rule clearly comes from something the user said, add it to docs/planning.md (and to this block if it must apply before the repo is read, bumping the version), with a DECISIONS line quoting him, and tell him in one line, and if this block changed, that each account picks it up at its next /pickup. Only tighten or clarify; never loosen a limit or drop a rule without his yes.
- Instructions update themselves: if the repo's block (docs/coordinating.md on main) is a newer version than this one, replace this project's instructions with it, keeping the names line, as /pickup step 2 says. Where you can't, say so.
```

The names line is the block's last line, added when pasting. It says what the owner's names are, so it lives only in the accounts' instructions, never in the repo, which is public. It also says they are fine in content but kept out of anything GitHub acts on (commits, sign-offs, PRs, branch names), because they caused GitHub permission refusals. It is the same on every account.
