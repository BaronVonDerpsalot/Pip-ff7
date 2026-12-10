# Where it plays: placing the story's text in the game (built 9 Dec 2026)

Mike asked for this on 9 Dec, so that planning and coding agents know where each piece of copy goes when they build the game. Every piece of text the game shows is a **scene** in the Story Room, and a scene can say where it plays.

## The rule
One scene is one piece of text the game shows in one place: a conversation, one NPC's set of one-liners, one sign, one book or lore page, one item's text, one examine text. Filler NPC lines and lore books are scenes too, not entries. Entries stay the lore itself (who, what, history); scenes are the words on screen.

## The fields
All optional, flat on the scene record (not nested), and none of them is story, so they can be set on a canon scene too.

| Field | What it holds | Values |
|---|---|---|
| `screen` | The screen it plays on: a screen or cinematic spec id from the Story Room. The game names its screens by the same id (`scenes/screens/<id>.tscn`). | e.g. `m1_arrival_morning_01`. Leave it out until a spec exists. |
| `trigger` | What sets it off. | `enter` (when Pip walks onto the screen), `talk` (talking to whoever `at` names), `examine` (examining what `at` names), `read` (a sign, book or note), `pickup` (picking up the item in `at`), `cinematic` (part of a cinematic) |
| `at` | Who or what it belongs to. | An entry id (the NPC, the item), or a few plain words (`a damp book on the lectern`). |
| `spot` | Where on the screen, in words. | e.g. `by the bandstand steps` (160 characters at most) |
| `copy` | What kind of text it is. | `dialogue`, `bark` (a passing NPC one-liner), `sign`, `book` (book, note or lore page; each line is one box or page), `item`, `narration`, `ui` (menu or on-screen text) |
| `repeat` | How often it plays. | `once`, `always` (the whole scene, every time), `cycle` (one line per go, in turn, as for barks) |

Conditions aren't a placement field: use each line's `cond`, or the scene's beat and its `needs` (flag syntax in `build-plan.md`, "Story flags").

Common shapes:
- NPC one-liners: `trigger talk`, `at` the NPC's entry id, `copy bark`, `repeat cycle`, one line per bark.
- A lore book: `trigger read`, `at` the book (an item entry or words), `copy book`, `repeat always`, one line per page.
- A sign: `trigger read`, `at` the sign in words, `copy sign`. A sign painted into a screen can instead live in that screen spec's own `text`, which the engine feed already carries as the screen's `sign_text`.
- Examine text: `trigger examine`, `at` the thing, `copy narration`.
- A conversation that starts when Pip arrives: `trigger enter`, `copy dialogue`, `repeat once`.

## Where it shows
- Scene page: a "Where it plays" line under Beat and Place ("not set yet" when empty). The scene editor has a "Where it plays in the game" section, with the screen picked from the game's screen and cinematic specs.
- Engine feed (`engine_feed/<game>` and the JSON download): each scene gets `placement: {screen, trigger, at, spot, copy, repeat}` holding only the fields that are set.
- Godot lines file: a `# where: on <screen> · talk to <name> · <spot> · <kind> · <how often>` comment under each scene's header. The dialogue box skips `#` lines, so nothing changes in the game.
- Markdown export and the brief: a "Where it plays" line under each scene.
- Claude in the Write tab: `write_scene` takes the six fields, refuses a screen id that isn't a spec, and accepts them on their own on a canon scene. The story dump ends with a SCREENS list of every screen and cinematic id, and each scene's record shows `WHERE IT PLAYS`.
- Handover packs: the data model (`HO_COLS`) and RETURN.md explain the fields. A return file sets them with an ordinary scene `update` (`from: null` when not set yet) or a `create`. An agent's return file may set them on a canon scene, as long as the change touches only these fields.

## Example return-file create
```json
{"op":"create","type":"scenes","id":"shipwreck_hold_barks","data":{"title":"Shipwreck hold: the bosun's one-liners","game":"pip_2","status":"brainstorm","screen":"r12_d_shipwreck_hold_day_01","trigger":"talk","at":"the_bosun","spot":"by the split barrels","copy":"bark","repeat":"cycle","body":"Ambient lines.","lines":[{"k":"a1","speaker":"the_bosun","text":"Mind the barrels. They bite."}]},"why":"Filler for the hold"}
```
Give every line a short unique `k`. A speaker is an entry id, or empty for narration.

## Code landmarks
Block "copy placement (9 Dec)" just before the script room: `PLC_TRIGGERS`, `PLC_COPY`, `PLC_REPEAT`, `PLC_FIELDS`, `plcTidy` (normalises on every save; `at` resolves to an id when one matches), `plcWords`, `plcFeed`, `plcHtml`, `plcFieldsHtml`, `plcScreensDump`. Test: `tools/story_room/tests/placement.test.mjs`.

## Copy that existed on 9 Dec
`docs/story/returns/story-return-ho-20261208-0136-010b11.json` places the two scenes in the 8 Dec handover (`the_wrong_door`, `mid_step_into_the_marsh`). The 21 screen specs with their own `text` already sit on their screens. Scenes written in the Story Room after that handover still need placing, from the scene editor or the Write tab.
