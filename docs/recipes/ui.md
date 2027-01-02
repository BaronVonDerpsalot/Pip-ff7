# Menus and dialogue

How the pause menu, the dialogue box and their look fit together. Code: `scripts/ui/` (`game_menu.gd`,
`ui_window.gd`, `ui_style.gd`, `ui_cursor.gd`), `scripts/dialogue_box.gd`, `scripts/inventory.gd`. Saving goes
through the save slots (`recipes/saves.md`).

- **One look, one file.** Every window draws from the theme `assets/ui/ui_theme.tres` (`UIStyle`): font, font
  size, text colours (type `UIPalette`) and the window's glass and wood (type `UIWindow`). To try a
  font, open the theme in the editor and set Default Font; while the game runs, `UIStyle.set_font(font)` swaps it
  everywhere (the font shortlist tool does this). Fonts: Alegreya for dialogue and narration (the theme's default), Alegreya Sans for menus, buttons and minigame scores (`UIStyle.menu_theme()` for windows, `UIStyle.menu_font_on(label)` for a plain Label; DECISIONS, 2026-12-29), Fredoka for boards and labels that stand in the world (`UIStyle.board_font()`), and the place names' lettering for headings (`UIStyle.sign_font("place")`; a "name" label of 40 or more gets it by itself). All are OFL, licences beside the fonts.
  `tools/ui/make_ui_theme.gd` wrote the first version and would overwrite editor changes: don't re-run it.
- **Lantern window** (2026-12-29, THE-402): blue glass in a wooden frame, roped at the corners from 620 x 220 up, nailed below that. `LanternPane` draws it behind both
  `UIWindow` and `BattleWindow`; the frame stands up to 19 px outside the window's rect, so leave about 40 px between windows. `LanternBits` has what hangs on
  them: `note` (paper), `board` (a dark plank for one line; `BattleWindow.as_board()`), `portrait` (a barrel lid) and `gauge`. The picked row is a `LitArm`: laid
  over the row, last, it reads the screen and turns pale words to ink, so it needs a dark window behind the row. It isn't for text straight over scenery (the title uses only the glove).
  Pictures of it all: `scratch/ui_looks/capture.tscn` and `rest.tscn`.
- **Smaller pieces** (2027-01-01, THE-404): a box in the corner of the screen is `LanternBits.card()` (keep it 40 px
  from the edges), a speaker's name `LanternBits.name_plate(label)`, and `UIWindow.hang()` puts a window near the top of
  the screen on ropes. A Container lays out internal Control children too, so put anything behind one inside a Node2D
  first. Pictures of the windows that were the last to change: `scratch/ui_looks/old.tscn`.
- **New windows** are `UIWindow` (a PanelContainer): add children as usual. Pointers are `UICursor`, drawn
  rather than typed so a font without the glyph still works.
- **Dialogue lines** keep the slice format (`lines/slice.txt`), plus choices: lines starting `>` straight after
  a line. `> Text -> other_conversation` goes on with that conversation in the same file; `> Text` alone
  carries on. The box emits `chose(index, conversation)`. `tests/test_ui.gd` checks every target exists.
- **Speaker tags** (2026-12-10): `Mole [worried, scared]: text` is speaker Mole, portrait expression `worried`,
  babble mood `scared`; `Pip [happy]:` gives only an expression. Both are optional and the babble falls back to
  the speaker's default mood.
- **Portraits**: the box and the menu look for `res://assets/portraits/<speaker in snake_case>_<expression>.png`
  (`mole_worried.png`), then `<speaker>.png` (`mole.png`), and show a lettered placeholder until one exists. Square pictures fit best.
- **Pause menu** (`PauseMenu` autoload): `menu` (Start, Tab) opens it on a Screen when no conversation or
  screen change is going on; `cancel` (B, Escape, Backspace) backs out. Its words and numbers are data in
  `lines/menu.cfg` (items, fart abilities, the party sheet, place names); Quests opens the quest log, Glossary the lore (`glossary.md`)
  (`QuestLogPanel`). What a run carries is in
  `GameState`, so it saves. On a painted screen Save works only beside a node in the group `save_point` (the save toad).
  In the 3D world (a scene with `save_spot()`, `recipes/saves.md`) Save works anywhere, Esc and the pad's View open the menu
  as Tab does, and Start opens it at once; Select (View) is the map's (`map.md`).
  The last row, Title screen, autosaves and goes to the title, where Quit is. While `fights=false` in `lines/menu.cfg`, levels,
  hit points and battle farts stay out of it, and Status shows `[about.pip]` instead (2026-12-23, THE-298).
- **Wind and gas**: every fart on a screen takes Wind as well as gas (`[wind]` in `lines/menu.cfg`,
  `Inventory.wind_allows` and `spend_wind_on`). At 0 Wind only a toot comes out, for free. Talking to the save
  toad refills it.
- **Demo**: `tools/ui/ui_demo.tscn` is the marsh with the save toad by Pip and a mole whose lines have choices
  (`tools/ui/ui_demo.txt`).

## How every menu moves, points and clicks
The title, pause, options and save menus share four parts (THE-253, 2026-12-22). Use them in any new menu:
- `MenuNav` turns arrows, D-pad and stick into single steps, repeating while held. Call `nav.feed(event)` first, then `MenuNav.is_pick` and `is_back`, and `nav.rest()` when the menu opens or gets the player back.
- `MenuPicker` is the lit arm and glove over the picked row (`point_at(row)`, `flash()`, `refuse()`). Leave `HAND_ROOM` free at the left of each row, and name a picture in the row in its meta `picture`, or it is inked too.
- `ButtonHints` names the buttons at the foot, for the pad or the keyboard, whichever was touched last. Enter/A and Esc/B work whatever is remapped.
- `MenuSound` plays MOVE, PICK, BACK and NO: the private click if this copy has it, else CC0 sounds from the repo, on the Effects bus.
- For a TV: text no smaller than 34, and nothing that matters outside x 54 to 1866, y 40 to 1040.
- Check with `tools/ui/menu_probe/probe.tscn` (75 s; `-- --shots=<folder>` for pictures). Its two stick checks can fail with pictures on in the cloud, where frames are slow; believe the headless run. The probe backs up and restores `user://settings.cfg`.
- **One push of the stick skipped several rows** (2026-12-22): `event.is_action_pressed("move_up")` is true for every stick event past the deadzone, not once a push. Read menus through `MenuNav`. The dialogue box's choices, the quest log and the map still read it straight.

## Keys and buttons already taken
A new trial or feature must not reuse these (checked 2026-12-10 and 2026-12-12; grep `project.godot` and `InputEventKey` before relying on the list). Game code reads actions; these are the keys behind the trials, many added at run time.
- F keys are all taken: F1 (debug menu), F2, F3, F4, F5 (title screen), F6, F9, F10, F11, F12. F5 to F8 are also the editor's while a game runs.
- Letters: Q fart, E talk, F walk area, C creep, G fart system, L weather, R and Tab combat spike, M moves trial (toggle), Z jump, X grab, J quest log, N quest notes, O full map, K mark, P playtest report, Y "what now?", H hide the playtest note, V review list, U hide the review card, B sprint on/off (also a trial toggle in the 3D marsh). Esc is options and the debug menu's Back. Space and Enter talk. Keypad 1 3 7 9 and 4 6 8 2 drive the fancy-world trial.
- Pad: A talk, X fart, B jump, Y "what now?" (Firefly; the moves trial's scene uses it for grab), LB sprint on/off (hold to run away, in a fight), L3 run, RB mark (a note on a line while somebody is talking, `dialogue-notes.md`), L3 + R3 debug unlock.

## Debug menu
`DebugMenu` (F1, or L3 + R3 on the pad; then Select opens it and R3 slides it away). On the pad it, Options' Debug row, the review list and "Skip (debug)" stay hidden until L3 + R3 (`DebugMenu.shown()`; gate new debug buttons on it). It is a translucent right sidebar and stays in every build until launch through one flag, `DebugMenu.KEEP_IN_RELEASE` in `scripts/debug/debug_menu.gd` (DECISIONS, 2026-12-12). Tips for auto-listed settings live in `scripts/debug/debug_tips.gd`: add one when you add an export to Pip, ScreenFX, Weather, music or fart power. Number rows poll the held direction in `_process` (a held stick sends no echoes); Shift or R1 is x10, Ctrl or L1 x0.1, or type digits and Enter. The Pip page always lists, and says "No Pip on this scene" on minigames, title and labs. Vector2 exports get X and Y rows. Pad feel is untested from the cloud.

## Gotchas

- 2027-01-01: Tidesend has no `_apply_light`, so the debug menu's Time of day has to go through the scene's `set_hour()` there. A new kind of scene needs one or the other.
- 2027-01-01: `town_folk.dress()` turns a swirl off, so a portrait renderer calls `show_swirl(true)` after dressing and waits a few frames (`tools/portraits/divide_folk.gd`).
