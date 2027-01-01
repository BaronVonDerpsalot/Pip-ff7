# Writing taste: what the user likes, by kind of writing

Read this before writing or changing any words the player sees, along with the speaker's entry in
`docs/plans/voice-sheet.md`. That sheet says how each character talks; this page says what makes a line land with the user.
Insults and one-line jokes have their own page, `.claude/skills/market-insults/SKILL.md`, and it stays their home.

**A verdict on a line that is already in the game is about taste. It is not an order to change the line.** List it as a
candidate in your report and leave the text alone until the user asks. He doesn't want the parts before The Divide changed.

## What we know so far
Batch 1, 31 Dec 2026: 28 of 29 cards judged. Of 22 single lines, 17 were hits, 5 need work and none missed, so it says
what works far better than what fails. The labels are explained under "Turning a batch into lessons". Each kind keeps its
own lessons, and one moves between kinds only when both have evidence for it.

### Jokes
- **He said so (as a "maybe"): simple creatures get simple reactions.** On the blob's "He looked both ways. He knew.": "I think maybe
  blobs shouldn't be so eloquent in their fart reactions... They're simple creatures, so more slapstick/simple reactions
  are better. "My eyes", "it burns" "bleurrrrrgh" etc" (`b1-stink`).
  He then wrote fourteen for them: "Not want", "Please no", "Why so spicy?", "Kill me!", "Too. Many. Vegetables!", "Help.", "Mistake.",
  "Aaaaaaarrrrghhhh!", "Bleurrrrrgh!", "Emotional damage", "I'm dying", "You are the worst", "Pure evil", "Send me back to hell".
  Our reading: one to five words, broken grammar, and total despair at a fart, often said flatly.
- **He said so, for one line: Pip's "An eye." wants an exclamation mark.** "Great, would benefit from an exclamation mark
  instead of a full stop at the end" (`b1-door`).
- **Hunch: stop on the picture, without a quip after it.** He picked Posy looking round at her own prickles over the version
  that adds "It was a short morning" (says less, funnier, the other tries too hard: `b1-balloons`). The Archduke's "It's a
  very big one", which follows a pause that was already the joke, came back as strong start, weak end (`b1-titles`).
- **Hunch: a joke can be just sweet.** Pip admiring the street through the shop window: "Just cute", and a hit (`b1-shop`).
- Insults and one-liners: the `market-insults` skill.

### Tender and sad
- **Pattern: small and plain, and nobody explains the feeling.** All four singles hit, each with the reason "Got me": the bed
  (`b1-bed`), the lamp (`b1-lamp`), "I'm a lamp" (`b1-cold`), the wrong notes (`b1-piano`). What they share is our reading:
  somebody does or says one small kind thing, in everyday words.
- **Hunch: a joke may carry the feeling, but not dodge it.** "I'm a lamp" was helped by its joke (`b1-cold`). When Tad could
  joke his way out of "You got hurt because of me", the user picked the sincere answer, for more feeling (`b1-crash`).

- **He said so: give it time.** Tad's care for Pip should be "more poignant, more thoughtful, and perhaps slower burning", with the camera
  lingering on him "as he thinks, and marvels at pip and firefly's endurance", and "a frog in his throat, or a sad sigh" (2027-01-01). The slowness is
  in the silences, not in more words: how is in `divide-quest.md`, "His quiet moments".
- **He said so, for one line: a plain answer beats a clever one.** To "When did you last have a rest?", Firefly's "...What day is it?" became "I can't
  remember" (2027-01-01).

### Menace
- **Pattern: quiet, short and unexplained.** Three hits: the general's "Him." (the calm of it, `b1-him`), the neighbours in
  their doorways (the calm of it, and funny, then not: `b1-window`), Tad's folded map (left to the imagination, `b1-map`). In
  the pair, the bare order "Bring. Him. Back." beat an added chain, which said too much (`b1-chain`).

### Story scenes
- **Hunch: when the player needs a fact, say it plainly.** The straight explanation of the murk beat "It found the door open",
  for being clearer (`b1-murk`). Tolliver's soup, a hit, was tapped as clear too (`b1-soup`).
- **Hunch: let a confession show the feeling under it.** Dilly and the ferry (`b1-ferry`).
- **He said so: a word has to be true to what has just been said.** Pip's "It's LOADS", about only knowing that she's warm:
  "It's not loads, which is obvious, so it has to be enough. Either for a reason, or simply because it's enough" (`b1-warm`).

### Everyday chatter
- **He said so: somebody with a job talks about it first.** "they should talk to you about their job first" (2027-01-01, `lines/town_work.txt`).
- **Hunch: one short, odd thing that is easy to picture.** The missing step (`b1-step`), the husband in lost property
  (`b1-husband`) and the waving brother (`b1-brother`) all hit. Two were tapped as easy to picture, one as short.
- **Hunch: it has to be clear at once what a word points to.** The ox's "You were standing in it", meaning his breath: "Don't
  fully understand" (`b1-ox`).
- The two bell jokes were close: he picked the new one, only just (`b1-bell`).

### Signs and instructions
- **Hunch: the sign sets it up, and Pip's reaction makes it.** The rope (`b1-rope`) and the deer (`b1-deer`).
- **Hunch: a quest log can be playful if it still says where to go.** He picked "The plan is you" over the plain version, with
  no reason given (`b1-pots`). Firefly's damp frog hit for being clear at once (`b1-frog`).

### What happened to the lines
Changed on the user's yes, 31 Dec 2026: the blobs' and bloblings' reactions to farts (`lines/fights.txt`), `dv_door_14`, `posy_2`,
`dv_archduke_3`, and the murk explained in both `dv_archduke_fart` and `dv_duchess_fart`. Their new words haven't all been judged.
Two from before The Divide were changed on a yes of their own: `pr_whos_her` ("It's enough.") and `th_ox_quiet`.
Still candidates: the `tiptoe` log line in `nudges.txt`, also before The Divide, and the "Pardon" line in `divide_street.txt`, which he turned down only just.

## Where the verdicts come from
- The page: "Writing taste", https://claude.ai/artifact/Rz71htiB1xgjUQEG4Wfxnp (home account m35). One card at a time: Hit,
  Needs work or Miss, or a choice between two versions, then quick reasons and an optional note.
- Its source: `tools/writing_taste/index.html`. Republishing never touches the saved verdicts.
- The verdicts: its database, collection `verdicts`, one document a card, with the kind, the words judged, the reasons,
  the note, and whether the line is in the game or new.

## Turning a batch into lessons
1. Save the raw verdicts to `tools/writing_taste/verdicts.json` (batch 1 is there), since the other accounts can't open the page.
2. Read one kind at a time. Reasons and notes count for more than the verdict alone. A card he skipped says nothing.
3. Write each lesson under its kind as what to do, then its evidence: the lines, his words where he wrote a note, and the
   count for and against. Label it **He said so** (a note or a message), **Pattern** (at least three cards agree on the
   reason or its sense, and none disagrees) or **Hunch** (anything less). A hunch is something to test in the next batch, never a rule.
4. A reason he tapped is a label we wrote, not a quotation. Don't put it in quotation marks as his words.
5. Give the next batch new ids (`b2-…`) and `batch:2`. Aim it at the hunches, mostly with pairs that differ in one thing.
   Keep the ids already used, or their verdicts come loose.
