# Menus and dialogue

How the pause menu, the dialogue box and their look fit together. Code: `scripts/ui/` (`game_menu.gd`,
`ui_window.gd`, `ui_style.gd`, `ui_cursor.gd`), `scripts/dialogue_box.gd`, `scripts/inventory.gd`. Saving goes
through the save slots (`recipes/saves.md`).

- **One look, one file.** Every window draws from the theme `assets/ui/ui_theme.tres` (`UIStyle`): font, font
  size, text colours (type `UIPalette`) and the window's gradient, edge and corner (type `UIWindow`). To try a
  font, open the theme in the editor and set Default Font; while the game runs, `UIStyle.set_font(font)` swaps it
  everywhere (the font shortlist tool does this). Fonts: Alegreya for dialogue and narration (the theme's default), Fredoka for menus, buttons and minigame scores (`UIStyle.menu_theme()` for windows, `UIStyle.menu_font_on(label)` for a plain Label). Both are OFL, licences beside the fonts.
  `tools/ui/make_ui_theme.gd` wrote the first version and would overwrite editor changes: don't re-run it.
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
  `lines/menu.cfg` (items, fart abilities, the party sheet, place names); Quests opens the quest log
  (`QuestLogPanel`). What a run carries is in
  `GameState`, so it saves. Save works only beside a node in the group `save_point` (the save toad).
- **Wind and gas**: every fart on a screen takes Wind as well as gas (`[wind]` in `lines/menu.cfg`,
  `Inventory.wind_allows` and `spend_wind_on`). At 0 Wind only a toot comes out, for free. Talking to the save
  toad refills it.
- **Demo**: `tools/ui/ui_demo.tscn` is the marsh with the save toad by Pip and a mole whose lines have choices
  (`tools/ui/ui_demo.txt`).
