---
name: pickup
description: Start-of-session brief for Pip FF7 on any of the user's Claude accounts. Runs the in-flight script, reads this account's Handoff inbox and the batons on In Progress issues, brings this project's instructions up to date, checks stale artifacts, says in one short page what is in play, then restarts the released work. Use at the start of every session, when the user hops accounts, says /pickup, "what's in flight", "where are we", "catch me up", or before answering any status question.
---

# Pickup

Know what's in flight before doing anything, without the user pasting anything across. Generate the brief; never write it into a file (status lives only on the board). Model: Haiku or Sonnet is plenty.

In a claude.ai Project with no shell, follow these steps by hand with the GitHub and Linear tools you have.

**Review verdicts:** if the PC folder is reachable, read `Pip FF7/review-results/results.md` and act on it (`docs/recipes/review-list.md`). With a clone, also run `python3 tools/review/check_review.py` after fetching and add an item for anything it flags.

## 1. Run the script
`python3 tools/status/inflight.py` from the repo root (pull first). It prints open PRs with their kind (docs-only, tools-only, game, high-stakes), stacks, age and handover files; recent DECISIONS lines; the instructions version in `planning.md`; RunPod state; and, if it can reach Linear, the cards being worked on, released and lapsed, the Handoff inbox, polish debt and the newest roll-up. Read its output, not raw API calls.

## 2. Instructions version
Compare the `Pip FF7 rules v…` line in your own instructions with the block in `docs/coordinating.md`, "The instructions", **on `origin/main`** (never a branch). Same version: nothing to do. The user's standing yes to update without asking is in `DECISIONS.md`, 2027-01-01.

**Repo newer: update this project yourself.**
1. A session with `get_project_settings` and `update_project_settings` (a Project's main chat) reads the current instructions, then writes the repo's block in their place.
2. Keep the names line (the last line) exactly as this project has it. It never goes into the repo, a PR, a commit or the board.
3. Check every line you would remove or change. A line that was never in any version of the repo's block (`git log -p docs/coordinating.md`) belongs to this project: don't drop it, stop and ask.
4. If the new block loosens a limit or drops a rule, it needs a `DECISIONS.md` line showing the user said yes to that. None: don't update, ask.
5. Pass the removed or changed lines word for word, as the tool asks, then read the settings back to check.

**A thread can't reach the settings:** send the main chat one message saying the instructions are vX, `main` has vY, and to run this step. **No main chat or tool** (Cowork, a plain Code session, or the update is refused): give the user the full block to paste, without printing it anywhere public.

**This project newer than `main`,** or the same version with different text: don't overwrite. Say which lines differ.

Each account can only change its own project, so the others catch up at their own `/pickup`. The brief's first line says what happened, e.g. "Instructions updated from vX to vY: <what changed, one line>."

## 3. Linear
**If the script printed its Linear section, steps 3 and 3b are done: don't open the connector or read each card's comments.** Read one card only when you are about to take it (`python3 tools/status/board.py show THE-12`). Its "Built, waiting on the user" cards are for him, not you. The list below is for when the script can't reach Linear.
Which account this is: `docs/planning.md`, "Which account am I".
- **Handoff inbox:** `list_issues` with `team: "THE"`, `label:` `For A` on m35, `For B` on wgv, `For C` on hsm, open states. Each is a request from another account: do it if it's in scope, or say why not on the issue.
- **Batons:** `list_issues` with `team: "THE"`, `state: "In Progress"`. For each, `list_comments` and find the comment that starts `Baton`. A `Released` comment newer than the claim means it is free now. No baton or claim for 12 hours means the claim has lapsed: say so, and the issue may be picked up after reading what's there.
- **Owner User:** anything waiting on the user, listed under "Needs you".
- **Latest roll-up:** `get_status_updates` on the Pip FF7 project; read the newest roll-up first. It says what to start, in order, what waits on the user, and what the last coordinator was keeping track of. Check its "Only in the old account" list: fetch what was moved, and say under "Needs you" what still waits (`docs/planning.md`, "Nothing left behind").

- **Look back:** read `docs/model-log.md`, "What it says so far", before naming models in step 5. If the roll-up says the look back wasn't done, do the part git can answer once the work is running (`docs/recipes/look-back.md`, "When").

## 3b. Polish debt
`list_issues` with `team: "THE"`, `label: "polish-due"`, open states. List each with its age and its kind; name any
older than 7 days first. Always give the count, and say if it is past the cap in `docs/recipes/staged-build.md`
("Enforcement"), which is a polite nag and stops nothing. Also
remind yourself: before building anything over one session, read `docs/recipes/INDEX.md` and `staged-build.md`.

## 3c. Crash logs
If the user's PC folder is reachable, read any new files in `game-logs/` beside the repo and handle them as `docs/recipes/crash-logs.md` ("Collecting them") says: errors, crashes and freezes from his play sessions. If the PC isn't reachable, or there is nothing new, skip it without a word.

## 3d. Checks left waiting
If a baton or the roll-up names a test or build still to check on pushed work, check it (a Sonnet job) and report a failure under "Needs you" or start the fix in step 5.

## 4. The brief
Send this before any chores. One short message, in this order, nothing else:
1. **Needs you:** instructions updated (one line) or an update that needs him, the roll-up's questions for the user, Owner User issues, **polish debt** (the count, always; the oldest; past the cap or not).
2. **Broke while playing:** each new error, crash or freeze from step 3c, one line each, with what you'll do. Leave it out if there are none.
3. **Starting now:** the jobs step 5 is about to start, each with its model.
4. **Still claimed elsewhere:** In Progress issues another account hasn't released, one line each.
5. **Inbox:** Handoff items for this account and what you'll do with each.
6. **Money:** RunPod balance and anything running.

When review items are waiting on the user, end the brief with the review call block from `docs/recipes/review-call.md`,
filled in and ready to paste.

## 4b. Questions for the last account
After reading the roll-up, batons and docs, draft any questions you still have for the previous account's main chat, as one short block the user can paste there. Only what you couldn't find in the repo or on the board, as many as it really needs, the ones that block work first. Say so if you have none. Answers that matter beyond the moment go into the repo. Carry on with work the questions don't affect.

## 5. Start the work
Only when the user hopped accounts, typed `/pickup` or asked you to carry on. If you ran this just to answer a status question, stop at the brief.
- Take the first three or four jobs from the roll-up's "Start these, in order" list and start them without asking: one thread each in a Project, with the model it names and a pointer to the card's baton. A session that can't start threads takes the first job itself.
- Skip a job, and say so in a line, if it is under "Don't start without the user's word", it waits on the user or on unfinished work, or its card is still claimed (In Progress with no `Released` comment newer than the claim, and a baton or comment under 12 hours old).
- Keep to four Opus jobs at once, counting those already running, and give routine jobs to Sonnet 5.6 whatever the list names (`docs/planning.md`, "Models and effort").
- Claim each card as it starts (`CLAUDE.md`, "The board").
- Take on the roll-up's "What the coordinator keeps an eye on" list as your own.
- No such list in the newest roll-up: propose the first jobs from the active plan and wait for a yes.

## 6. Chores, once the work is running
**Artifacts this account owns.** For each artifact whose home is this account (`recipes/board-and-tools.md`, "Artifacts"), compare its live version date with the last main commit that touched its source. If main is newer, republish it now (CLAUDE.md, "Commits").

Map board backup (THE-155): if this account is the board's home, `db_list` its `board` collection (and `queue`) with `as_file` true, then run `python3 tools/map_board/export_backup.py <board dump> [<queue dump>]`. It writes a new `docs/backups/map-board-<date>/` only if the data changed; commit and merge it (docs only).

**Sweep what should already be merged.** Docs-only and tools-only PRs from the script's list get merged now under CLAUDE.md "Commits" (squash, oldest first; a stack bottom-up; if two PRs carry the same work, merge the newer and close the older). Game PRs: probe and merge, or leave them for a thread and say so. Never high-stakes ones without the user's yes.

Mention a chore afterwards only if it changed something the user would notice.
