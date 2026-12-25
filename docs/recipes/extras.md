# Recipe: Extras (the dev log, the private film and the QR code)

Title screen, **Extras** (`scenes/extras.tscn`, `scripts/extras_menu.gd`): the headbutting dev log (`devlog-credits.md`), the glossary's untold shelf (`glossary.md`), a
film for Christine, a video Christmas present, and a QR code. At the end of the ending Pip hands over a sealed reel tin and holds the code up to the
screen (`== reel` and `== code` in `lines/ending.txt`; delete a block to drop that moment).

## Pip shows them (PipPresents)
Picking the film or the code opens `scripts/extras/pip_presents.gd` over the menu: the running order, the buttons and the
bubbles. The marsh, the props and Pip's moves are `pip_show_place.gd`, a night on the ending's road (`EndingPlace`). The words
are `lines/extras.txt`.

- **The film:** a bedsheet, a projector with Firefly for a bulb, a 3-2-1, and the camera goes in until the film has the whole
  screen. Its first frame waits until then, so nothing is missed. Talk skips the opening, and pauses: back on the grass with Pip.
  The night crickets stop while a video has the screen and come back with the grass: under a film they are heard as a whine.
- **The code:** he lugs the card in and holds it still. The card is flat white, unblurred and square on, for phones; after
  changing anything near it, scan a screenshot (`cv2.QRCodeDetector`).
- **Look at it:** `tools/extras_probe/probe.tscn` saves pictures of every part, with stand-in files or none.
- **Gotcha: `Quality.register` hangs the tilt-shift on the scene's root, not on the set** (2026-12-24). A set opened over a menu
  leaves the blur behind when it closes, and blurs any words not on a layer above `TiltShift3D.LAYER`.
- **Gotcha: `set_anchors_preset` in `_ready` keeps the size it has, which is nothing** (2026-12-24): children vanish without an
  error. Use `set_anchors_and_offsets_preset` once a control is in the tree.

## The private files
The repo and the update release are public, so these two are **never committed and never inside the game**. They are
loose files beside the .exe (`scripts/private_film.gd`). The video present is a third, `christmas_present.mp4` (or
`.ogv`), handled exactly like the film.

1. Put `christine.mp4` (or .mov, .mkv, .webm, .ogv) and `christine_qr.png` in `Pip FF7/private/`, next to the repo.
2. Run `tools/build/build.bat`. It converts the film to `christine.ogv` (needs ffmpeg: `winget install ffmpeg`) and copies
   both into `builds/windows-gift/` and `builds/windows/`.
3. Give her the whole `windows-gift` folder, not just the .exe.

`private/bluebell_figure.glb` works the same way: if it is there, the build copies it and it stands in the bluebells in place of
the game's own figure (`scripts/bluebell_glade.gd`). Without it, or in the web build, the game's own is used.
She also rides in the back of the biplane at the very end of the dev log (`scripts/devlog/pilot.gd`); without the file the seat is empty.

Run from the project, the game reads them straight from `private/` (the film only as `.ogv`).

- In her copy the video present, the dev log and the QR code are in Extras from the start. The film and the lore shelf wait
  until the ending has been watched (`PrivateFilm.ending_watched`, a file in `user://`, not in the save), so the film isn't
  given away. A test build always has every row.
- With no file, a test build shows a blank card or a blank bedsheet. Her copy (export feature `gift`) hides the entry and the ending moment.
- They can follow later: drop `christine.ogv` or `christine_qr.png` beside her .exe and the next start finds it. No update
  or rebuild, and an update never carries or removes them.
- The web build has neither.
