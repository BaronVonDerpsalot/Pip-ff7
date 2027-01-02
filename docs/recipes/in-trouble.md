# Recipe: people in trouble, and several quests at once in a town (THE-383)

Somebody in a town of Tidesend shouts as Pip comes near (a babble from their side, the words in a bubble at the edge of the screen), waves a
red spotted handkerchief over their head, and close up a green spotted one hangs over them. Helped, they wear it round their neck. Why:
`docs/plans/side-quests.md`. The first is Posy (`posy-shop.md`).

| What | Where |
|---|---|
| Shouts, bubble, handkerchief, green mark | `scripts/towns/in_trouble.gd` (`InTrouble`), one in every `TownFolk` as `trouble` |
| The cloth, held or worn | `scripts/towns/hanky.gdshader`; the worn one is `KitOutfit`'s `neckerchief` |
| Which quest is followed, marks, arrow, trail | `scripts/towns/town_guide.gd` (`TownGuide`) |
| The ways through a town, tide and ferry included | `scripts/towns/town_paths.gd` (`TownPaths`) |
| The slip of paper under the minimap | `scripts/quest_strip.gd` (`QuestStrip`), shown by `TownMapHud` |
| The quests themselves | `lines/quests.txt`, with `town:`; the Quests page is `scripts/quest_log_view.gd` |

## Put somebody in trouble
1. Stand them with `person(id, ...)`, facing the way Pip comes. Give them a clip that keeps facing him (`cheer`): `idle` looks round and turns its back.
2. Write their shouts as one conversation, two to four short lines.
3. `trouble.add(id, "<shouts>", <has he asked?>, <has he helped?>, "<quest>")`. Both questions are Callables, read every frame from what the
   town already keeps, so there is nothing more to save.
4. Their quest in `lines/quests.txt`: `town: <town>`, no `starts:`. It goes on the list only if Pip has asked and then walks off.
   Leave the quest out for the tiny ones.
5. Run `godot --headless --fixed-fps 60 --path . res://scenes/grey/the_divide.tscn -- --check=trouble`. Pictures: `scratch/in_trouble/scenes.tscn`.

## The three on the Strand and the three on the Quay (THE-494)
`scripts/towns/strand_helping.gd` and `quay_helping.gd`, one child each of the town's quest: who they are, what they stand in, their scenes,
marks and check. What is kept is in the quest's `KEPT`. Their words are at the end of `lines/strand.txt` and `lines/quay.txt`. Copy one of the
two for the next district. Check: `-- --check=helping` on `strand.tscn` or `quay.tscn`. Pictures of every scene: `scratch/helping/strand.tscn`
and `quay.tscn`, `-- --out=<dir> --only=<who>`. What Pip is given to wear is made by script in `scripts/pip_made.gd`.

## A town's quests
- `town:<town>:<key>` in a step looks at what the town keeps (`GameState.towns`) or a talk heard there; `a+b` wants both, `a/b` either.
- `later: hidden` keeps the steps he hasn't reached off the page.
- The one followed is his pick on the Quests page, else the main one, else the newest. The strip names two more.

## Gotchas
- **A Dictionary's `has` is no Callable** (2026-12-30): `heard.has.bind("x")` fails when it runs. Use a small lambda.
- **None of the bought waves lifts the hand over the head for long** (2026-12-30): `_arm_up` turns the arm bones after the clip, every frame.
- **Changing `n["clip"]` alone shows nothing** (2026-12-30): set `n["on"] = ""` too, or they go on with the old one.
- **The ways are worked out a little each frame** (2026-12-30): about 400 frames after arriving or a change of tide, and until then the old trail, or none, shows.
- **Nobody can be talked to before they have been drawn** (2027-01-02): `near` wants a visible body, so a check puts `cam` by them and waits a few frames.
- **`frame_two` can pick a bad side for somebody in, under or against a thing** (2027-01-02): set `folk.view` in the talk and put Pip where the picture wants him.
- **The handkerchief covers whatever else is in their hands** (2027-01-02): `waves = false` for somebody who holds a thing, and for a creature with no skeleton (the goose).
- **Several town checks can run at once** (2026-12-30): four headless ones side by side take about 40 s. Pictures want the machine to themselves.
