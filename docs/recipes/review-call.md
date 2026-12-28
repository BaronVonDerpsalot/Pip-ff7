# Recipe: a review run on a live call

The user plays and talks their notes to a fresh **normal Claude chat**, not the project chat, which rereads far more on
every turn. They then paste that chat's notes block into the project chat on any account. Item numbers are the
in-game review list's (`review-list.md`).

## When the user says "review run"
The coordinator posts the block below in the project chat straight away, ready to paste, with the current top items
filled in under `ITEMS`. No thread and no questions first. `/pickup` hands it over too when items are waiting on
the user.

Top items, in the order the game shows them, a stop at a time (pull main first; the number is `no`). This prints the
first three stops, which is plenty for one call:

```
python3 -c "import json,glob;g=['me','benefit','probably','claude'];r=[json.load(open(f,encoding='utf-8')) for f in sorted(glob.glob('data/review/*.json'))];r.sort(key=lambda x:(0,x['first']) if 'first' in x else (1,g.index(x.get('who') if x.get('who') in g else 'benefit'),x.get('order',0)));s=list(dict.fromkeys(x.get('stop','other') for x in r))[:3];[print(x['no'],x['title']) for k in s for x in r if x.get('stop','other')==k]"
```

With no shell, read `data/review/`: items with `first` come first, lowest first, then `who` = `me`, by `order`; keep
items with the same `stop` together.

## The block
Post it word for word (the user's prompt, agreed 2026-12-28). Only three things change from run to run: the lines
under `ITEMS`, the names that may be misheard, and the district in `READY TO COPY`.

```
You're my note-taker for a live playtest of my game, Pip FF7. I'm playing while I talk. Catch my notes; don't fix or design anything.

START
Say "Ready", then the first item's number and name. We go down the list in order until I start calling numbers myself. When we move on, say the new item's number and name.

DURING THE CALL
- Reply with "got it" or one short sentence.
- File everything under the current item until I say "next item" or another number. Ideas that come up go under "Ideas".
- Anything about the review tool itself, or not about any item, goes under "General" without changing the current item.
- Anything that stops me playing goes under "Blockers", noting which item I was on.
- Don't ask questions unless a note makes no sense without the answer. If you might have misheard, repeat the words back once.
- When I move on, if I haven't given a verdict, ask "Verdict?" once. Accept no answer.
- Don't suggest solutions, look anything up or make files.
- "Scrap that" removes my last note. A correction replaces the old note. "Read back" gives me the current item in one line.
- Names you may mishear: Pip, Firefly, Tad, Posy, the Heron, the Archduke, the Duchess, Nettle, Wickwater, Tidesend, The Divide, Strand road, murk blob, bloblings.

ITEMS
<number> <name>

WHEN I SAY "WRAP UP"
If I haven't said whether The Divide is ready to copy, ask once. Then write one code block and nothing else, in this shape:

REVIEW NOTES, <date>
<number> <name> | GOOD, TWEAK, BROKEN, SKIPPED, NOT SAID (played, no verdict) or NOT REACHED
- <what's wrong or right, and where, in my own words>
GENERAL: <notes not tied to an item>
BLOCKERS: <anything that stopped me playing, and on which item>
IDEAS: <one line each>
READY TO COPY: The Divide, yes / no / not said

Keep my wording for anything about feel, jokes or dialogue. Never guess a verdict I didn't give.
```

## When a "REVIEW NOTES" block is pasted
Any account's coordinator records it, the same way as the game's own verdicts (`review-list.md`, "Read the verdicts"):

- **GOOD:** comment it on the card, close what it closes, delete the item file.
- **TWEAK** or **BROKEN:** this is "needs work". File or reopen the card with the user's words. When the fix lands,
  bump the item's `rev` (start at 2).
- **SKIPPED**, **NOT SAID** or **NOT REACHED:** leave the item. Keep any notes under it on the card.
- **The verdict table** at the end of `build-a-part.md` ("Waiting on the user's verdict"): fill in the matching rows
  with the date, and correct the step each belongs to. A "not said" or "not reached" leaves its box empty.
- **READY TO COPY:** fill in the "ready to copy" row. A yes also gets a `DECISIONS.md` line.
- **BLOCKERS** come first. **General** notes and **IDEAS** go on the board (`CLAUDE.md`, "The board"), and are not
  started without the user's word.
