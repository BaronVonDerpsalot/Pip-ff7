# Recipe: a quota sweep (spend spare quota fast, with helpers)

One thread, many read-only helpers, and nothing left half-built if the quota runs out. For when the user wants
spare quota turned into something useful before a reset, or asks for "the bug hunt method".

## Before starting
It will usually run on an account that has been away a few days, so assume everything you remember is stale.
- Run `/pickup` and read `main` fresh, including `docs/DECISIONS.md` since this account last worked.
- Don't sweep or touch work another account has claimed and is still changing: the findings go out of date as you
  write them.

## Safe things only
A sweep may read the repo and the board, and write its own record (below). Nothing else, unless the user asks
for it in so many words:
- no edits, commits, merges or fixes, however small or obvious;
- no spending (RunPod, Meshy, anything billed);
- no deleting, no moving cards, no claiming or closing issues;
- nothing on the user's PC, and nothing sent to anybody.

## The shape
1. **Read only.** Helpers change no files. A cut-off then costs a report, never a broken branch.
2. **Slice the job.** One helper per slice (a commit, a system, a district, a document), plus one for where the
   slices meet. Name the files or commits, so no helper spends its budget finding them.
3. **Wave one, all at once.** Launch in one go. Post a short interim list in the thread as soon as they're back.
4. **Wave two tries to disprove.** Give fresh helpers the top findings and ask for HOLDS or FALSE, the deciding
   line and the smallest fix. Spare one for a second look at the riskiest slice.
5. **One list, worst first**, duplicates merged, short enough to read on a phone. Say which items had a second
   opinion, and that nothing was played unless it was. Fixes are a separate job, after the reset.
6. **Write it up**, as below. A list that lives only in a thread is invisible to the other accounts.

## The record
One Linear document per sweep in the Pip FF7 project, "Sweep YYYY-MM-DD, <what>" (a document, because new issues
may be refused at the free limit). Create it before wave one and add to it after each wave, so a cut-off still
leaves a record. It holds:
- the account, the commit of `main` that was read, and the type of sweep;
- what was done: waves, helpers, model and effort, rough time and tokens;
- the findings, worst first, each with `file:line` and whether it had a second opinion;
- what was changed (normally "nothing"), and what wasn't looked at.

If a finding belongs to an existing card, put a one-line link to the document there. The last message in the
thread links the document.

## Every helper's brief says
- read only, change nothing, and the repo's path;
- a hard time limit as a clock time, with `date -u` to check it;
- at most five findings, worst first, each with `file:line`, what the player sees, and CONFIRMED (traced) or
  SUSPECTED; no praise.

## Models and limits
- Name the model and effort, as `docs/planning.md`, "Models and effort", says. Opus at medium where it takes
  judgement; Sonnet for checks against a list; Haiku only for fetching.
- That page allows at most four Opus jobs at once. The first run had five, one too many.
- Late in the week it's "One at a time" (`planning.md`, "Handover and wind-down"): a sweep is one thread. Say
  what it is and how big before starting, so the user can veto it.
- Helpers only when the user asks for this.

## Briefs by type
| Sweep | One helper per | Ask for | Wave two |
|---|---|---|---|
| Bugs | merged change, plus their interactions | crashes, stale state, pad against keyboard, save and load | disprove the top ones |
| Soft locks | minigame, quest or room | every way to get stuck or be unable to win: spent items, caught mid-action, leaving half-way | trace the route a player would take |
| Story contradictions | region or character | two lines that can't both be true, with both quoted, checked against the canon recipes | is it a joke, or explained elsewhere? |
| Docs against the game | recipe or plan | sentences the code no longer agrees with | read the code again; report, don't edit |
| Difficulty | fight, minigame or level | the numbers, where it spikes or goes flat | work one through by hand or with its autopilot |
| Idea piles | theme or district | ideas with a one-line cost each | each helper tries to kill a batch; keep what survives |

Only the bug sweep has been run. The other rows are untried: correct them when one is.

## When not to use it
- **Building anything.** Parallel writers collide, and a cut-off leaves it half done.
- **One narrow question, or a bug whose cause is known.** One thread is far cheaper.
- **Anything judged by eye, ear or feel.** Code reading can't see it (`visual-sweep.md`, `game-critic.md`).
- **When quota is scarce and the next job matters more.** This is built to spend it.

## The first run (2026-12-31, last night's five merges)
- Eight helpers (five, then three), all Opus at medium, about 6 minutes from the user's message to the final list.
- Helper tokens as reported: about 735,000 in wave one and 350,000 in wave two, 1.09 million together. Single
  helpers took 20 seconds to 2 minutes and 97,000 to 161,000 tokens. The share of weekly quota couldn't be seen
  from the thread.
- Ten items came out, no crashes. Wave two checked four and all four held; it cut the severity of two and gave
  each a small fix. Items 5 to 10 had one opinion only.
- **Findings don't arrive one by one.** Helpers launched together came back together, so nothing was posted until
  the whole wave was in. If a cut-off is close, use smaller waves.
- The worst bug was found by two helpers separately, which is a good sign and a reason to overlap slices a little.
