# Recipe: her canon (Nanny Thrupp's story, and what the answers change)

Nanny Thrupp, a very old toad on a soap box in the Market Square, tells the story of King Mothrag. She has forgotten the
biggest bits, so she asks Pip, and whatever the player says is how it went: here, and in later games. It also introduces
Mothrag, the Spool and the moth to somebody who has never heard of them, before anybody else leans on them.

**Two answers each, as far apart as black and white, and one is always the Story Room's own** (the user, 2026-12-24).
Nobody says it's a choice, a test or canon, and no answer is wrong: the rules in `docs/plans/canon-questions.md` hold here
too. These questions aren't on that list, and none of them settles one that is.

| Question | Story Room's | The other | What changes |
| --- | --- | --- | --- |
| Was the King good or bad? | `tale_king_hero`: he sang the moth to sleep | `tale_king_villain`: it was his spoon, on purpose | The empty plinth in the market gets a proud statue, or a toppled one covered in fruit |
| Where did everyone go? | `tale_folk_asleep`: asleep in the Spool | `tale_folk_us`: they're Wickwater | `spool_reel` or `spool_home`, by the bandstand |
| Where's the moth now? | `tale_moth_due`: asleep, a fourth night due | `tale_moth_hill`: it was sorry, and it's that hill | After dark, something enormous crosses the stars; or the hill north-west of the market has a face, and breathes |
| What's Tidesend like? Firefly asks, in `road_lights` | `tale_tidesend_town`: a proper town by the sea | `tale_tidesend_crab`: on a giant crab's back, never where you left it | It shows at the end of the far road, and in the ending |

`tale_told` is set at the end whether the story was watched or skipped. **A skipped story leaves the answers unset**, so
every line that uses one needs a plain version for when neither flag is there. Nanny offers the story again, and a new
answer replaces the old one. The glossary's "The night the lights went out" keeps the version that was picked.

**She has answered all four: `../plans/her-answers.md`.** What she picked is written down with her answers to the other questions: `canon-questions.md`, "Read what she picked".

## Where things are
- The story: `mothrag_tale` in `lines/cutscenes.txt`. The talks round it: `lines/nanny_thrupp.txt`.
- The toy theatre inside Pip's head: `scripts/tale_set.gd` (`room on tale`). The King is always a frog with wings: nobody ever
  saw him, so it's Pip's guess, and it matches the carver's.
- The hill, what crosses the stars, and Tidesend far off: `scripts/tale_sky.gd`. A scene can ask for the crossing with `sky moth`.
- What stands in the village: `scripts/tale_marks.gd`, placed as `{"t": "tale", "what": …}` in the square's hand file.

## Add a question
1. In a cutscene, put `> What Pip says -> a_flag` under the line that asks, one row per answer. The picked flag is set and the
   others are cleared.
2. Put what follows each answer between `if a_flag` and `end`.
3. Show it: `case:` and `here:` in `lines/story_3d.txt`, `more: flag:…` in the glossary, or a mark in `tale_marks.gd`.
4. Film every answer: `--pick=1,2,1` picks the first, second and first answers in a probe.

## Gotchas
- 2026-12-24: a quick reader can press on before a set's animation has finished. Anything that moves the moth takes it off
  whatever had it before (`_move_moth`), and nothing awaits a tween that can be cut short, because it never says it's done.
