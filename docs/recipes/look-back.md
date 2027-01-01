# Recipe: the look back before an account swap

What the main chat does at each swap so the next account starts cleverer, not just caught up. `/reflect` is for one
thread's gotchas; this looks across all the threads since the last swap. Model: whatever the main chat is on. Budget:
about ten minutes and no screenshots, because quota is nearly gone.

## When
- At **"nearly there"**, while there is quota to think with. At "swapping", only add what changed since.
- No "nearly there" that time: do it at "swapping", **after the roll-up is posted**, so a cut-off loses the lessons and
  not the handover.
- Didn't happen at all: the next account's `/pickup` does step 1 and question 2 onwards from git. It can't open the old
  account's threads, so their model and cost stay unlogged.

## 1. Gather
1. `python3 tools/status/lookback.py --since <date of the newest look back in docs/model-log.md>`: what he passed and
   sent back, by the thread that made it, with `AGAIN` on anything sent back more than once. About 20 seconds.
2. For each thread with a verdict but no row, and any that went notably well or badly, `get_session` with its id (the
   claude-code-remote connector): `session_context` has the model and `effort_level`, `external_metadata.usage.cost_usd`
   the estimated cost. About 1,000 tokens each, so skip the rest. It isn't there while a thread is mid-turn. The main
   chat hasn't the tool? A running thread does this step.
3. Add a row for each to `docs/model-log.md`.

## 2. Ask
1. **Was each job on the right model and effort?** Compare passed, sent back and cost with jobs of the same kind. Look
   for both mistakes: a cheap model whose work was redone, and a dear one on something routine. A first version coming
   back is normal and proves little by itself.
2. **Why did things come back?** The brief left it out, the work missed it, or he only knew once he saw it. Only the
   middle one says anything about the model. The first is the coordinator's to fix.
   Then check the two habits in `staged-build.md`, "Show it before building it" and "A stranger first": of the first
   versions judged since, did those that had them come back less than those that didn't? Before them, 16 of 25 items
   came back (1 January, evening review). Count fixes apart, and skipped steps too. No better after three look backs:
   say so to the user.
3. **What did he have to say twice?** That is a rule or a recipe line nobody wrote, or wrote where nobody looks.
4. **What cost more than it should have?** Threads that ran too long, two doing the same thing, a wait, a red test that
   wasn't the job's fault.
5. **Were threads dropped at the right time?** The cut-offs in `coordinating.md`, "Grouping work" (an hour's quiet,
   200,000 tokens cold, 300,000 warm) are a first go. From step 1's `usage`, work out what share of the cost was `cache_write_tokens` for
   the dear threads: high on one that was woken cold or kept past 300,000 says drop sooner. A fresh thread that
   relearned or broke what the old one knew says later, or better notes. Move a cut-off only when several threads agree,
   and tell the user.
6. **Did the last look back's lessons get used?** If one didn't, move it to where it would have been read, or drop it.
   Don't write it again louder.

## 3. Write
- **At most three new lessons**, each from something that happened, each where it will be read at the moment it matters:
  model and effort in `docs/model-log.md`, "What it says so far"; how to brief, group or run work in `planning.md` or
  `coordinating.md`; the rest in its recipe. Nothing private. Nothing worth it this time is a fine answer.
- **Rewrite "What it says so far", don't add to it.** Seven lines at most, with the numbers behind them. A line newer
  work disagrees with goes.
- **Changing a default is the user's call.** If the evidence points that way, put the change in the roll-up's "Needs the
  user" as one yes-or-no question with its numbers.
- Docs only, so merge at once. Then tell the user in up to five lines: what was learned, what changes next time, and
  any question.

## Gotchas
- **A passed item and a dropped one look the same** (2027-01-01): `lookback.py` counts any item that left the list as
  passed; item 285 had only been split into three. When a number looks too kind, read the commit that removed it.
- **The credit goes to the last thread that worked on the item** (2027-01-01): if a small fix came after the big build,
  the fix gets the verdict. Read the "work:" lines before blaming anybody.
- **A cloud clone is shallow** (2027-01-01): the work behind a verdict was missing from it, so the script fetches three
  weeks of history first.
