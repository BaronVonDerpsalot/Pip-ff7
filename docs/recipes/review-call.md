# Recipe: a review run on a live call

The user plays and talks their notes to a fresh **normal Claude chat**, not the project chat, which rereads far more on
every turn. They then paste that chat's notes block into the project chat on any account. Item numbers are the
in-game review list's (`review-list.md`).

## When the user says "review run"
The coordinator posts the block below in the project chat straight away, ready to paste, with the current top items
filled in under `ITEMS`. No thread and no questions first.

Top items, in the list's own order (pull main first; the number is `no`). This prints the first 15:

```
python3 -c "import json,glob;g=['me','benefit','probably','claude'];r=[json.load(open(f,encoding='utf-8')) for f in glob.glob('data/review/*.json')];r.sort(key=lambda x:(0,x['first']) if 'first' in x else (1,g.index(x.get('who') if x.get('who') in g else 'benefit'),x.get('order',0)));[print(x['no'],x['title']) for x in r[:15]]"
```

With no shell, read `data/review/`: items with `first` come first, lowest first, then `who` = `me`, by `order`.

## The block
Post it word for word, replacing only the `<number> <name>` line under `ITEMS` with one line per item.

```
You're my note-taker for a live playtest of my game, Pip FF7. I'm playing while I talk. Your job is to catch my notes, not to fix or design anything.

DURING THE CALL
- Keep replies to one short sentence, or just "got it". I'm busy playing.
- I'll say an item number from my in-game review list, then talk. File everything under that number until I say another. If I haven't given one, file it under "General".
- Ask a question only if a note would be useless without the answer: where it happened, what I expected, or how bad it is. One question at a time.
- Don't suggest solutions, look anything up or make files.
- Ideas for new things go under "Ideas", apart from problems.
- "Scrap that" removes my last note. "Read back" gives me the current item in one line.
- Names you may mishear: Pip, Firefly, Tad, Posy, the Archduke, the Duchess, Nettle, Wickwater, Tidesend, The Divide, Strand road, murk blob.

ITEMS (number and name)
<number> <name>

WHEN I SAY "WRAP UP"
Write one code block and nothing else, in this shape:

REVIEW NOTES, <date>
<number> <name> | GOOD, TWEAK, BROKEN or SKIPPED
- <what's wrong or right, and where, in my own words>
BLOCKERS: <anything that stopped me playing>
IDEAS: <one line each>
READY TO COPY: The Divide, yes / no / not said

Keep my wording for anything about feel, jokes or dialogue. Never guess a verdict I didn't give: write "not said".

Start by saying "Ready, what number?"
```

## When a "REVIEW NOTES" block is pasted
Any account's coordinator records it, the same way as the game's own verdicts (`review-list.md`, "Read the verdicts"):

- **GOOD:** comment it on the card, close what it closes, delete the item file.
- **TWEAK** or **BROKEN:** this is "needs work". File or reopen the card with the user's words. When the fix lands,
  bump the item's `rev` (start at 2).
- **SKIPPED** or **not said:** leave the item. Keep any notes under it on the card.
- **The verdict table** at the end of `build-a-part.md` ("Waiting on the user's verdict"): fill in the matching rows
  with the date, and correct the step each belongs to. A "not said" leaves its box empty.
- **READY TO COPY:** fill in the "ready to copy" row. A yes also gets a `DECISIONS.md` line.
- **BLOCKERS** come first. **General** notes and **IDEAS** go on the board (`CLAUDE.md`, "The board"), and are not
  started without the user's word.
