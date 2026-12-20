# Recipe: build a feature in three stages (MVP, test, polish)

The standard way to build anything bigger than one session: a set piece, a new quest kind, a cinematic, a shop. It
is a container recipe: it says how the work is cut and handed over, and points to the recipes that do each part.
Agreed with the user, 2026-12-20 (see `docs/plans/recipe-candidates.md`, section 5).

**MVP thread, then the user tests and gives feedback, then a polish thread.** Each stage is its own thread and its
own Linear issue, so a stage can be picked up by any account from the issue alone.

## Stage 1: MVP thread (Sonnet)
Goal: the whole loop works end to end, ugly. Placeholder clips, props and sounds are fine; a missing piece is not.
- Build the reusable engine or data format first (the part later features copy), then one worked example on it.
- Use placeholders on purpose and name each one (for example "barrow parented to Pip's hands, no push clip").
- Run the probe for it, or write one. Merge to main under the usual rules (import clean, probe clean).
- **Hand over**, in the issue's baton (`docs/handover/TEMPLATE.md`) and a short recipe page or section:
  1. what works, with the probe command and its result;
  2. **known gaps**, one line each, tagged `art` (clips, models, sound), `ui`, `feel` (tuning), `bug`, `data`;
  3. what the user should try, as steps ("start the race at Barrow Start, finish it, lose it");
  4. cost or frame-time measured, if it matters.
- Do not set the issue Done. The issue's Owner label goes to User for stage 2.

## Stage 2: the user tests, confirms and gives feedback
Short and by feel. Nobody builds here.
- The user plays the steps from the handover and says: yes, yes but, or no.
- Feedback goes on the issue as comments, one point each, sorted into the same tags as the gaps (`art`, `ui`, `feel`,
  `bug`, `data`). Voice or chat is fine; the coordinator or the next thread writes it down. Anything not on the
  issue is not feedback yet (CLAUDE.md, "One home per fact").
- A change of direction (not a gap) is logged in `docs/DECISIONS.md` with the user's yes before stage 3.
- The user marks the gaps that matter now and the ones that wait. The waiting ones become Backlog issues.

## Stage 3: polish and quality-of-life thread (Sonnet; Opus only for a tricky design call)
Goal: the user's list, in order, then a finished look.
- Work the marked gaps: real animation and assets (high-stakes rig and LFS changes still need the user's yes), UI,
  tuning, controller and keyboard parity, audio, quick restart or skip, saves and loading.
- Replace placeholders without changing the engine's data format; if the format must change, say so in the baton.
- Finish with a probe run, a screenshot or clip the user can judge, and the issue back to the user for the final look.
- Done = the user says so. Then set Done, and write the gotchas into the feature's own recipe.

## How the stages carry on the board
- One issue per stage, named `<feature>: MVP`, `<feature>: polish`, so the board shows where it is. The polish issue
  is created when the MVP merges, in Backlog, linked from the MVP issue; the user's feedback fills it.
- The baton comment on each issue (edited in place) holds: state, probe command, gaps list, what is next. Stage 3
  starts by reading stage 1's baton and the stage 2 comments, nothing else.
- Claim, sign and merge as in CLAUDE.md. The claim comment names the stage.

## How it nests the other recipes
Stage 1 and 3 call the recipe for the thing being built; this recipe only schedules them.
- Race or other timed set piece: the course engine (planned, `docs/plans/recipe-candidates.md`, row 1). MVP = engine
  plus one course with placeholder clips; polish = push animation, rival variants, HUD finish.
- A quest: `quests.md` ("Clone a quest"). MVP = words, flags, probe; polish = music swell, toasts, per-pickup lines.
- A cinematic: `cutscenes.md` (in-engine) or `cinematics-tracked.md`. MVP = cutscene text with camera marks and
  placeholder lines; polish = timing, sound, tracked shot if it earns one.
- A minigame: `minigame-spots.md`. MVP = playable, leave and flag work; polish = feel, art, music.
- Any new tool or recipe: the MVP stage writes the first version of its recipe; polish adds the gotchas.

## When to skip it
A change under one session (a data tweak, a line, a probe fix) needs no stages: do it and set it Done. If a feature
has no placeholders to swap, it has no stage 3. Do not stage work that is only data.
