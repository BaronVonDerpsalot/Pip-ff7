# Writing taste: what the user likes, by kind of writing

Read this before writing or changing any words the player sees, along with the speaker's entry in
`docs/plans/voice-sheet.md`. That sheet says how each character talks; this page says what makes a line land with the user.
Insults and one-line jokes have their own page, `.claude/skills/market-insults/SKILL.md`, and it stays their home.

**A verdict on a line that is already in the game is about taste. It is not an order to change the line.** List it as a
candidate in your report and leave the text alone until the user asks. He doesn't want the parts before The Divide changed.

## What we know so far
Nothing yet: the first batch (29 cards, 31 Dec 2026) hasn't been judged. Each kind keeps its own lessons, so that a taste
in insults isn't applied to a sad scene. A lesson moves between kinds only when both kinds have evidence for it.

| Kind | Lessons |
|---|---|
| Jokes | None from this page yet. For insults and one-liners: the `market-insults` skill |
| Tender and sad | None yet |
| Menace | None yet |
| Story scenes | None yet |
| Everyday chatter | None yet |
| Signs and instructions | None yet |

## Where the verdicts come from
- The page: "Writing taste", https://claude.ai/artifact/Rz71htiB1xgjUQEG4Wfxnp (home account m35). One card at a time: Hit,
  Needs work or Miss, or a choice between two versions, then quick reasons and an optional note.
- Its source: `tools/writing_taste/index.html`. Republishing never touches the saved verdicts.
- The verdicts: its database, collection `verdicts`, one document a card, with the kind, the words judged, the reasons,
  the note, and whether the line is in the game or new.

## Turning a batch into lessons
1. Save the raw verdicts to `tools/writing_taste/verdicts.json`, since the other accounts can't open the page.
2. Read one kind at a time. Reasons and notes count for more than the verdict alone. A card he skipped says nothing.
3. Write each lesson under its kind as what to do, then its evidence: the lines, his words where he wrote a note, and the
   count for and against. Label it **He said so** (a note or a message), **Pattern** (at least three cards agree and none
   disagrees) or **Hunch** (anything less). A hunch is something to test in the next batch, never a rule.
4. A reason he tapped is a label we wrote, not a quotation. Don't put it in quotation marks as his words.
5. Give the next batch new ids (`b2-…`) and `batch:2`. Aim it at the hunches, mostly with pairs that differ in one thing.
   Keep the ids already used, or their verdicts come loose.
