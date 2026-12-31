# Review pack

A live review with a collaborator who talks back, without a long thread to keep reading. The coordinator packs what
is awaiting review into one brief. The user pastes it into a fresh, ordinary chat, tests while that chat answers
and takes notes, then pastes one compact block back. The coordinator turns the block into Linear issues and threads.

## When it runs
The user never types a command. The coordinator starts this recipe on natural phrases: "let's review", "I want to go
through what's changed", "check the recent work with me", "what needs my eyes", "time to test", "I'll play it now".
If unsure whether he means a review, ask in one line.

## 1. Build the brief (coordinator)
Collect everything awaiting the user's eye: the in-game review list's open items (`data/review/`, `recipes/review-list.md`),
Linear issues with Owner label User or In Review, open PRs and
unmerged branches, new builds (`../builds/`, `recipes/delivery.md`), and scenes with a `lines/playtest_notes.cfg`
section (`recipes/playtest-helper.md`). Skip items he has already judged. Cap at about 8 items; more go in a
second pack. Items that depend on each other go in the order to test them. Number them R1, R2...

Output the brief as one block he can copy, in this shape (keep it under about 600 words, no images, links instead):

```
REVIEW BRIEF, <date>. Game: Pip FF7 (Godot 4.7, a personal game; the user plays on a PC and TV with a pad).
Setup: <one line: pull main / branch X, or build path and how to run it>. Playtest helper (F1 > Playtest helper):
K marks a moment, P writes a report; paste it into this chat if used.

R1 <title> (<Linear id>, <PR link or build>)
 Get there: <branch or build; scene path; the route or debug-menu steps>
 Context: <two sentences: what it is and why it changed>
 Look for: <3-5 short checks, by eye or by feel>
 Judge: <the decision wanted, e.g. keep / redo / tweak what>
R2 ...
```

Say plainly which items are by-eye (art, feel) and so need his verdict, and which are only smoke checks.

## 2. Prompt for the fresh chat (paste after the brief)
The coordinator gives him this with the brief, as one paste:

```
You are my review partner for a game I'm testing. Above is the review brief. Rules:
- Go one item at a time, in order. For each, give the get-there steps and the look-for list, then wait.
- I'll type rough notes as I play. Answer briefly and only when useful: ask what I saw, suggest what to try
  next, help me reproduce something. Don't write long replies, don't re-explain the brief.
- If I say "skip", move on. If I say "back to R2", go back. If I say "recap", give a five-line status.
- Ask for repro steps when a bug is vague (where, what I pressed, what I expected, what happened).
- Keep a running list of my verdicts, bugs and asks. Don't invent facts about the game; if the brief doesn't say,
  ask me.
- When I say "done", "wrap up" or "that's it", output ONLY the block below, in a code block, nothing else.

REVIEW RESULT <date>
R<n> | <keep | redo | tweak | blocked | not tested> | <one line why>
BUGS
B<n> | R<n> | <one-line title> | repro: <steps> | expected: <..> | saw: <..> | severity: <blocker|annoying|nit>
ASKS
A<n> | <R<n> or general> | <what I want next, one line>
NOTES
<anything else worth keeping, one line each; "none" if empty>
```

## 3. Process the returned block (coordinator)
Verdicts on in-game review list items also tidy that list, as `review-call.md`, "Then tidy the list for next time", says.

1. Per R line: `keep` sets the Linear issue Done (comment what he saw, sign `— Planning, <nickname>`); `redo` or `tweak`
   keeps it open with Owner Code (or the right owner) and the tweak in a comment; `blocked` gets the question
   and Owner User; `not tested` stays as is and goes into the next pack.
2. Per bug: one Linear issue (title, repro, expected, saw, severity) in the active milestone, Owner Code. A bug in
   something the user just judged `keep` is still filed. Check for a duplicate first.
3. Per ask: a Linear issue in the active milestone, or if it is outside it, a Backlog issue (CLAUDE.md "Staying
   on course").
4. NOTES: a decision-like note goes to `DECISIONS.md` only with his yes; gotchas go into the matching recipe.
5. Group by Area label and start one thread per group for Code-owned issues (`coordinating.md`, "Grouping work").
6. Reply with one short grouped summary: Needs you, Done, Filed, Started. If the block is malformed or partial,
   use what is clear and ask about the rest.

## Gotchas
- 2026-12-14: written from the user's idea, not yet run end to end. Fix this recipe after the first real review.
