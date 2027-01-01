# Recipe: a review run on a live call

The user talks their notes to a fresh **normal Claude chat**, not the project chat, which rereads far more on every
turn. That chat guides them with a few big questions, with the game on or off, and files what they say under the items.
They then paste its notes block into the project chat on any account. The list is in **parts**, taken one
at a time and wrapped up one at a time (`review-list.md`, "Parts"), so fixes can start while they are still playing. Each
item also has a **spot** number (501 up) and a letter, and they can still go spot by spot.

## When the user says "review run"
The coordinator posts the block below in the project chat straight away, ready to paste and whole. No thread and no
questions first. `/pickup` hands it over too when items are waiting on the user. Pull main, then
`python3 tools/review/spots.py` prints the lists that fill it.

## The block
Post it word for word. Only three things change from run to run: the lists from `spots.py`, the names that may be
misheard, and the district in `READY TO COPY`. The questions are built from each item's `"ask"` (`review-list.md`, "Add
an item"), and the question texts are in `spots.py`.

```
You're my note-taker and guide for a review of my game, Pip FF7. You ask me a few big questions, I talk, and you file what I say. Don't fix or design anything.

HOW THE LIST WORKS
Every item has a code (a spot number and a letter, like 502b) and a "#" number. They're sorted under big questions below so you know where to file things. Don't read codes or lists out unless I ask.

START
Ask "Are you playing now, or talking from memory?" If from memory, also ask whether I've played the latest version. The list is in parts: take them in order, one at a time, and say which we're on. Within a part, if I'm playing or have played the latest, start with what's new since my last run, then its big questions; otherwise go to its big questions and leave the new things alone. A part with nothing I can talk about from memory is skipped. One question at a time, short, in your own words. I can skip one, jump to another part, or ask what's left.

DURING THE CALL
- Let me ramble. Reply with "got it", one short sentence, or a nudge like "anything else on that?".
- File each note under the item it fits best. If it fits none, or could be several, file it under "Whole spot" for the spot it belongs to. Don't ask me which.
- When I've run dry on a question, check once, all in one go and in plain words: the verdicts you think I've given, and what I never mentioned. For example: "Sounds like the music's good and the map needs a tweak. You didn't mention the seat. Right, and anything on that?" Then move on.
- Only count a verdict I say or agree to. Praise alone isn't one until I agree. If I don't answer about an item, it has no verdict. Don't ask twice.
- The old way still works: if I say a spot number or a "#" number, say the spot's name, take notes on everything with that number, and do the same check when I leave it.
- Never ask me from memory about something under "New since my last run" that I haven't seen.
- Items that need a proper look: offer them only if I'm playing, after the big questions or when I ask, one at a time, saying what to do.
- Ideas go under "Ideas". Anything about the review itself goes under "General".
- Anything that stops me playing goes under "Blockers", noting the spot.
- Don't ask other questions unless a note makes no sense without the answer. If you might have misheard, repeat the words back once.
- Don't suggest solutions, look anything up or make files.
- "Scrap that" removes my last note. A correction replaces the old note. "Read back" gives me the current question's notes in brief.
- I may run out of puff at any point. That's fine: wrap up with what you have.
- Names you may mishear: Pip, Firefly, Tad, Posy, the Heron, the Archduke, the Duchess, Nettle, Wickwater, Tidesend, The Divide, Strand road, murk blob, bloblings.

<the lists from tools/review/spots.py>

WHEN I SAY "WRAP UP"
Wrap up only what's been covered since the last block. If that includes The Divide part and I haven't said whether The Divide is ready to copy, ask once. Then write one code block and nothing else, in the shape below, and offer the next part.

REVIEW NOTES, <date>
PART: <part name>
SPOT: <spot number> <spot name>
<spot number><letter> #<number> <name> | GOOD, TWEAK, BROKEN, SKIPPED or NOT SAID (talked about, no verdict)
- <what's wrong or right, and where, in my own words>
WHOLE SPOT: <notes that fit no single item>
(repeat for each spot with notes)
NOT REACHED: <numbers of every item in this part I said nothing about>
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

## When a "MY REVIEWS" block is pasted
The review list's copy button makes one, which is how a phone's verdicts get out (`review-list.md`). Handle it like a
pasted block of notes: **Good** is GOOD, **Needs work** is TWEAK, **Skipped** is SKIPPED. Then tidy the list.

- The last line starts with `END`. Without it the paste was cut: say so before filing.
- Each line gives the `rev` judged. If the item on main has a higher one, it has changed since: leave it on the list.
- The phone keeps every verdict, so a later paste repeats old ones. Skip any whose item is gone or already waiting on a fix.
- A phone build can be older than main. Screenshots stay on the phone.
- Lines under `NOTES:` belong to no item. File them as **General** notes, unless already filed ("copied before").
- Under `NOTES SO FAR, NOT JUDGED YET:` are thoughts on items he hasn't judged: not verdicts. The item stays listed; put the note on its card.
- Under `NOTES ON LINES:` are notes on things somebody said: handle them as `dialogue-notes.md` says.

## Then tidy the list for next time
After every pasted block, unprompted (the user, 2026-12-28):

1. Everything not reached stays in, including what is left of a spot the run stopped halfway through.
2. Take `"new"` off the items the user said something about. What they never got to keeps it.
3. Passed items go. Items with something to fix wait off the list (`review-list.md`, "Waiting on a fix").
4. Drop repeats, and keep the old game out (`review-list.md`, "The old game").
5. If verdicts carry frame rates (`review-list.md`, "Frame rate"), look for a slow place: an average under 50, a 1% low
   under 30, or a stutter over 250 ms well after arriving. Compare only like setups (a phone with a phone), say which
   place and device, and put it on that place's card, or on the board.
6. Run `python3 tools/review/spots.py`, and give the user the count, the parts, what is waiting on fixes, and the whole
   block above, filled in, if it changed.
