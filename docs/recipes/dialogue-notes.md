# Recipe: a note on a line, while playing

The user's way to say what is wrong with a line's delivery without leaving the game. THE-371.
Code: `scripts/debug/dialogue_notes.gd` (`DialogueNotes`).

## Using it (the user)
- Unlock once per run with **L3 + R3** (close the menu that opens), or have the playtest helper on. On the keyboard nothing needs unlocking.
- While somebody is talking, or up to 20 seconds after: **RB** (pad) or **K**. The game stops.
- **Up / down** picks what is wrong, **left / right** picks which of the last lines it was, **talk** saves and the game carries
  on where it was. **B** or **Esc** backs out. **Tab** (or the bottom row) types a few words; **Enter** saves.
- Speech bubbles count as lines too. Race banners in karting don't, and RB stays the drift button there.
- On a phone, **Note** shows at the top left while there is a line to note. Never in Christine's copy.
- A phone's notes stay on the phone, in the app's own `game-notes/`: the review list's **Copy my reviews** puts them on the clipboard to paste into the chat.

## Going through the notes (Claude)
"Go through the notes" covers these: `game-notes/<start>-lines.jsonl` beside the repo, in the companion's format
(`companion.md`). Each note has `tag` (the verdict), `text` (typed words) and `moment.line` with `file`, `line`,
`conversation`, `who`, `mood` and `expression`, plus `moment.talk` (the lines around it, the noted one flagged), place,
chapter, quests and `shot`. A line made up as the game runs (a name or score filled in) has no `file`: search for its
`conversation`. Read `dialogue.md` in project memory before rewriting a line.

## Probe
```
xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/dialogue_notes_probe/probe.tscn -- --companion-dir=/tmp/notes
```
