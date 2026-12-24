# Glossary: the lore in the pause menu

Pause menu, **Glossary** (THE-324): who Pip has met, the factions, the world, and an Extras shelf of lore the game never tells.
Entries open as Christine meets people and hears things; up to three "???" a shelf stand for what is left. The Extras shelf waits for
the title's Extras (in her copy, the end of the game) and opens from there too, as "Lore nobody told Pip".

**All the words are in one file, `lines/glossary.txt`.** Its top lists every field. Adding or changing an entry needs no code.

## Add or change an entry
1. **Find it or place it.** `grep -n "^== \|^name:" lines/glossary.txt` lists them. Entries show in file order; keep a `group:` together.
2. **Write it**, copying the shape of a neighbour:
   ```
   == fennick
   name: Fennick Glissade
   shelf: people
   group: Wickwater
   who: A kingfisher in a tailcoat, and the bandleader
   picture: fennick
   when: met:fennick_glissade
   source: fennick_glissade, lines/wickwater.txt
   His symphony is eleven hours long, and nobody has ever heard it past the overture.
   more: flag:band_tuned | Hour two is now possible.
   ```
   A plain line is a paragraph. Several `when:` lines: any one opens it. `more:` adds a paragraph once its check passes.
3. **Choose the check.** Somebody met: `met:<npc id>` from `lines/story_3d.txt`. Something heard: the flag that talk `sets:`. A
   Prologue scene: `beat:<id>`; a cutscene: `seen:<name>`. Extras take no `when:`.
4. **Give a named character a still.** Look in `assets/portraits/` first. If there isn't one, add a row to `GLOSSARY` in
   `tools/portraits/faces.gd`, run it as its top says with `only=<name>`, and put the picture in `assets/portraits/glossary/`.
5. **Check it:** `godot --headless --path . res://tests/run_tests.tscn -- only=glossary`. It names any entry with a missing still, a
   check nothing sets, or more words than its page holds.

## What may go in
- Only what is decided: `canon` in `docs/story/data.json`, or already said in the game. Put the ids in `source:`, so a change in the
  Story Room can be found here (`grep -n "source:.*<id>" lines/glossary.txt`). `maybe` and `brainstorm` records wait.
- **Never a `truth` field.** Those are the Story Room's hidden answers. Give the claims and let them argue. King Mothrag is only explained by what the player answered (`more: flag:tale_…`, `her-canon.md`).
- Nothing before it has happened: put it in a `more:`. Nothing about who the murk answers to, who the woman is, Bessie, or lands
  Pip hasn't reached (rules: `docs/plans/voice-sheet.md`).
- Voice: people warm and funny, in two or three short paragraphs; the old lore grand and played straight.

Left out on purpose (2026-12-23): the Heron Kings (`maybe`; too close to Fennimore-Slough), and the coin, scale and key of the Spool,
which Pip may one day find.

Code: `scripts/glossary.gd` reads the file, `scripts/glossary_panel.gd` draws it. What is open is worked out from the run's flags
each time, so nothing is saved and old saves open with everything they have earned.

## Gotchas
- **`flag:` can't read a flag with a colon in its name** (2026-12-23): `flag:beat:x` reads as "flag `beat`, 0 times" and always passes.
  Use `beat:` and `seen:`, which only the glossary knows.
- **`(d["list"] as PackedStringArray).append(x)` appends to a copy** (2026-12-23): packed arrays inside a dictionary come out by value. Use an Array.
