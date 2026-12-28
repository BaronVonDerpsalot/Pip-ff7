# Recipe: a review run on a live call

The user plays and talks their notes to a fresh **normal Claude chat**, not the project chat, which rereads far more on
every turn. They then paste that chat's notes block into the project chat on any account. The user goes by the stop
names and numbers on screen (`review-list.md`). Any one number opens its whole stop, so the block never asks them for
each item's own.

## When the user says "review run"
The coordinator posts the block below in the project chat straight away, ready to paste, with the current stops filled
in under `STOPS AND ITEMS`. No thread and no questions first. `/pickup` hands it over too when items are waiting on
the user.

This prints the first four stops with their items, in the order the game shows them, which is plenty for one call
(pull main first; the number is `no`, the heading is the stop's name on screen):

```
python3 -c "import json,glob,re;n=dict(re.findall(r'\t\x22(\w+)\x22: \x22(.*)\x22,',open('scripts/review/review_list.gd',encoding='utf-8').read()));g=['me','benefit','probably','claude'];r=[json.load(open(f,encoding='utf-8')) for f in sorted(glob.glob('data/review/*.json'))];r.sort(key=lambda x:(0,x['first']) if 'first' in x else (1,g.index(x.get('who') if x.get('who') in g else 'benefit'),x.get('order',0)));k=lambda x:x.get('stop') if x.get('stop') in n else 'other';[print(n.get(s,'Not sorted yet'),*[str(x['no'])+' '+x['title'] for x in r if k(x)==s],sep='\n',end='\n\n') for s in list(dict.fromkeys(map(k,r)))[:4]]"
```

With no shell, read `data/review/`: items with `first` come first, lowest first, then `who` = `me`, by `order`; keep
items with the same `stop` together, under its name from `ReviewList.STOPS`.

## The block
Post it word for word. Only three things change from run to run: the stops and items under `STOPS AND ITEMS`, the
names that may be misheard, and the district in `READY TO COPY`.

```
You're my note-taker for a live playtest of my game, Pip FF7. I'm playing while I talk. Catch my notes; don't fix or design anything.

HOW THE LIST WORKS
My review list is grouped into stops (a place, a fight or a subject), each with several numbered items. I'll open a stop by saying its name or any one of its numbers, usually the first. Either way I mean the whole stop, so collect notes for all its items. A number only means that single item when I give a verdict with it, like "236 is good", or say "just 236". Working out which item each note belongs to is your job.

START
Say "Ready, which stop?" I can take the stops in any order.

DURING THE CALL
- When I open a stop, say its name and how many items it has. Nothing else.
- Reply to notes with "got it" or one short sentence.
- File each note under the item at that stop it fits best. If it fits none, or could be several, file it under "Whole stop". Don't ask me which.
- If I clearly talk about an item from another stop, file it there without changing stop.
- A verdict goes to the item I was just talking about. If I give one for the whole stop, it covers only the items I've talked about there.
- When I leave a stop, read out the short names of its items with no verdict, once, and ask "Verdict on any of those?" Accept no answer.
- Ideas go under "Ideas". Anything about the review tool itself goes under "General".
- Anything that stops me playing goes under "Blockers", noting the stop.
- Don't ask other questions unless a note makes no sense without the answer. If you might have misheard, repeat the words back once.
- Don't suggest solutions, look anything up or make files.
- "Scrap that" removes my last note. A correction replaces the old note. "Read back" gives me the current stop's notes in brief.
- Names you may mishear: Pip, Firefly, Tad, Posy, the Heron, the Archduke, the Duchess, Nettle, Wickwater, Tidesend, The Divide, Strand road, murk blob, bloblings.

STOPS AND ITEMS
<stop name>
<number> <name>

WHEN I SAY "WRAP UP"
If I haven't said whether The Divide is ready to copy, ask once. Then write one code block and nothing else, in this shape:

REVIEW NOTES, <date>
STOP: <stop name>
<number> <name> | GOOD, TWEAK, BROKEN, SKIPPED or NOT SAID (talked about, no verdict)
- <what's wrong or right, and where, in my own words>
WHOLE STOP: <notes that fit no single item>
(repeat for each stop I visited)
NOT REACHED: <numbers of every other item>
GENERAL: <notes not tied to a stop>
BLOCKERS: <anything that stopped me playing, and at which stop>
IDEAS: <one line each>
READY TO COPY: The Divide, yes / no / not said

Keep my wording for anything about feel, jokes or dialogue. Never guess a verdict I didn't give.
```

## When a "REVIEW NOTES" block is pasted
Any account's coordinator records it, the same way as the game's own verdicts (`review-list.md`, "Read the verdicts"):

A number the user says opens its whole stop, and means that one item only with a verdict or "just". So a verdict on a
number passes that item and no other at the stop.

- **GOOD:** comment it on the card, close what it closes, delete the item file.
- **TWEAK** or **BROKEN:** this is "needs work". File or reopen the card with the user's words. When the fix lands,
  bump the item's `rev` (start at 2).
- **SKIPPED**, **NOT SAID** or **NOT REACHED:** leave the item. Keep any notes under it on the card.
- **WHOLE STOP:** notes on a `STOP:` that fit no one item. None of them is a verdict. File what needs work on the
  card it plainly belongs to, or on the board as for **General**.
- **The verdict table** at the end of `build-a-part.md` ("Waiting on the user's verdict"): fill in the matching rows
  with the date, and correct the step each belongs to. A "not said" or "not reached" leaves its box empty.
- **READY TO COPY:** fill in the "ready to copy" row. A yes also gets a `DECISIONS.md` line.
- **BLOCKERS** come first. **General** notes and **IDEAS** go on the board (`CLAUDE.md`, "The board"), and are not
  started without the user's word.
