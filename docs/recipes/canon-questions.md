# Questions whose answers become canon

A character asks Pip something, the player picks what he says, and the pick is kept. Which questions, in what order, and the
rules for writing them: `docs/plans/canon-questions.md`. Code: `scripts/canon.gd`. Words: `lines/canon.txt`.

King Mothrag's story, whose answers change things in the village, is a cutscene and keeps its answers its own way: `her-canon.md`.
Its answers go on the same page below.

## Read what she picked
- **Her computer:** `the_minutes.txt`, in `%APPDATA%\Godot\app_userdata\Pip FF7\` (paste that into the Explorer address bar).
  Date, question, answer, newest at the bottom. It is only ever added to, so a new game doesn't wipe it. If a question is there
  twice, she played it twice; ask the user which counts.
- **In the user's private sheet,** from any device that has been set up for it, her phone included: `answer-sync.md`.
- **In the game:** the next time Pip talks to Twitch after her form, she reads it back (once a save).
- **In the save:** story flags `canon:<question>`.
- The user confirms a pick before it counts. Then it goes in `../plans/her-answers.md`, and to the Story Room as a return file (`../story/RETURN.md`).

## Add a question
1. Write it in `lines/canon.txt`. The answers go under the line that asks:
   ```
   Twitch: Did you take any?
   > ALL of it. -> cn_crate_all + cn_sword | canon:crate=all
   ```
   `-> reply + next` plays both, one after the other, so every answer gets its own reply and the next question is written once.
   Tags are short, lower case, no spaces, and never change once shipped: saves hold them.
2. Get it said. Tacked on to a talk: `then:` in `lines/story_3d.txt` (as Twitch). By itself on the road: a trigger with
   `quiet: <seconds>`, which waits until nothing has happened for that long and Pip isn't in a game or a carry (as Firefly).
   Never `moment: yes`: skipping would lose the question.
3. Give it a way back in if it was missed: a `case:` with `!canon:<question>`.
4. Run `only=canon`, `only=ui`, then `res://scratch/canon/shot.tscn -- --canon` (it plays them all; `--shot=<dir>` for pictures).
   Change the count in `tests/test_canon.gd`.

## Use an answer
- A check, anywhere checks go: `canon:crate=all` (that answer, here or on another of her devices), `canon:crate` (any, in this save), `!canon:crate` (not asked yet).
- Her words in a line: `"{canon:crate}"`. If it hasn't been asked, that whole line is left out, so the talk must work without it.

## Gotchas
- An answer can't be taken in its first half second, so the press that hurried the question along doesn't pick the top one.
- `quiet` triggers are off when `links_on` is off (probes and pictures).
