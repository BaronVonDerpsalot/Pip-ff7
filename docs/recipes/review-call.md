# Recipe: a review run on a live call

The user plays and talks their notes to a fresh **normal Claude chat**, not the project chat, which rereads far more on
every turn. They then paste that chat's notes block into the project chat on any account. The list is in **spots**, each
with a number (501 up) and its items lettered under it (`review-list.md`). The user says one spot number and works down
the letters.

## When the user says "review run"
The coordinator posts the block below in the project chat straight away, ready to paste, with the current spots filled
in under `SPOTS AND ITEMS`. No thread and no questions first. `/pickup` hands it over too when items are waiting on
the user. Pull main, then `python3 tools/review/spots.py` prints those lines.

## The block
Post it word for word. Only three things change from run to run: the spots and items under `SPOTS AND ITEMS`, the
names that may be misheard, and the district in `READY TO COPY`.

```
You're my note-taker for a live playtest of my game, Pip FF7. I'm playing while I talk. Catch my notes; don't fix or design anything.

HOW THE LIST WORKS
My review list is grouped into spots. Each spot has a number (501 and up) and its items are letters under it: 501a, 501b. I'll open a spot by saying its number or name, or the "#" number of any item in it. Either way I mean the whole spot, so collect notes for all its items. A letter or a "#" number with a verdict, like "b is good", means that one item. Working out which letter each note belongs to is your job.

START
Say "Ready, which spot?" I can take the spots in any order.

DURING THE CALL
- When I open a spot, say its name and its letters. Nothing else.
- Reply to notes with "got it" or one short sentence.
- File each note under the item at that spot it fits best. If it fits none, or could be several, file it under "Whole spot". Don't ask me which.
- If I clearly talk about an item from another spot, file it there without changing spot.
- A verdict goes to the item I was just talking about. If I give one for the whole spot, it covers only the items I've talked about there.
- When I leave a spot, read out the letters and short names of its items with no verdict, once, and ask "Verdict on any of those?" Accept no answer.
- Ideas go under "Ideas". Anything about the review tool itself goes under "General".
- Anything that stops me playing goes under "Blockers", noting the spot.
- Don't ask other questions unless a note makes no sense without the answer. If you might have misheard, repeat the words back once.
- Don't suggest solutions, look anything up or make files.
- "Scrap that" removes my last note. A correction replaces the old note. "Read back" gives me the current spot's notes in brief.
- Names you may mishear: Pip, Firefly, Tad, Posy, the Heron, the Archduke, the Duchess, Nettle, Wickwater, Tidesend, The Divide, Strand road, murk blob, bloblings.

SPOTS AND ITEMS
<spot number> <spot name>
  <letter>  #<number> <name>

WHEN I SAY "WRAP UP"
If I haven't said whether The Divide is ready to copy, ask once. Then write one code block and nothing else, in this shape:

REVIEW NOTES, <date>
SPOT: <spot number> <spot name>
<spot number><letter> #<number> <name> | GOOD, TWEAK, BROKEN, SKIPPED or NOT SAID (talked about, no verdict)
- <what's wrong or right, and where, in my own words>
WHOLE SPOT: <notes that fit no single item>
(repeat for each spot I visited)
NOT REACHED: <numbers of every other item>
GENERAL: <notes not tied to a spot>
BLOCKERS: <anything that stopped me playing, and at which spot>
IDEAS: <one line each>
READY TO COPY: The Divide, yes / no / not said

Keep my wording for anything about feel, jokes or dialogue. Never guess a verdict I didn't give.
```

## When a "REVIEW NOTES" block is pasted
Any account's coordinator records it, the same way as the game's own verdicts (`review-list.md`, "Read the verdicts"),
then tidies the list for next time (below). No need to be asked: the user reviews until they run out of puff, pastes the
notes, and the next run picks up where they stopped.

Go by each line's `#` number: that is the item file's `no`. Letters can move once an item is deleted. A verdict passes
that item and no other at the spot.

**The old game is left alone** (`review-list.md`, "The old game"): a new note is about The Divide and after, unless it
says it is about something earlier.

- **GOOD:** comment it on the card, close what it closes, delete the item file.
- **TWEAK** or **BROKEN:** this is "needs work". File or reopen the card with the user's words, and take the item off
  the list until the fix lands (`review-list.md`, "Waiting on a fix").
- **SKIPPED**, **NOT SAID** or **NOT REACHED:** leave the item. Keep any notes under it on the card.
- **WHOLE SPOT:** notes on a `SPOT:` that fit no one item. None of them is a verdict. File what needs work on the
  card it plainly belongs to, or on the board as for **General**.
- **The verdict table** at the end of `build-a-part.md` ("Waiting on the user's verdict"): fill in the matching rows
  with the date, and correct the step each belongs to. A "not said" or "not reached" leaves its box empty.
- **READY TO COPY:** fill in the "ready to copy" row. A yes also gets a `DECISIONS.md` line.
- **BLOCKERS** come first. **General** notes and **IDEAS** go on the board (`CLAUDE.md`, "The board"), and are not
  started without the user's word.

## Then tidy the list for next time
After every pasted block, unprompted (the user, 2026-12-28):

1. Everything not reached stays in, including what is left of a spot the run stopped halfway through.
2. Passed items go. Items with something to fix wait off the list (`review-list.md`, "Waiting on a fix").
3. Drop repeats, and keep the old game out (`review-list.md`, "The old game").
4. Run `python3 tools/review/spots.py`, and give the user the count, the spots, what is waiting on fixes, and the whole
   block above, filled in, if it changed.
