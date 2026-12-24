# Recipe: Extras (the dev log, the private film and the QR code)

Title screen, **Extras** (`scenes/extras.tscn`, `scripts/extras_menu.gd`): the headbutting dev log (`devlog-credits.md`), the glossary's untold shelf (`glossary.md`), a
film for Christine, and a QR code. At the end of the ending Pip hands over a sealed reel tin and holds the code up to the
screen (`== reel` and `== code` in `lines/ending.txt`; delete a block to drop that moment).

## The private files
The repo and the update release are public, so these two are **never committed and never inside the game**. They are
loose files beside the .exe (`scripts/private_film.gd`).

1. Put `christine.mp4` (or .mov, .mkv, .webm, .ogv) and `christine_qr.png` in `Pip FF7/private/`, next to the repo.
2. Run `tools/build/build.bat`. It converts the film to `christine.ogv` (needs ffmpeg: `winget install ffmpeg`) and copies
   both into `builds/windows-gift/` and `builds/windows/`.
3. Give her the whole `windows-gift` folder, not just the .exe.

`private/bluebell_figure.glb` works the same way: if it is there, the build copies it and it stands in the bluebells in place of
the game's own figure (`scripts/bluebell_glade.gd`). Without it, or in the web build, the game's own is used.
She also rides in the back of the biplane at the very end of the dev log (`scripts/devlog/pilot.gd`); without the file the seat is empty.

Run from the project, the game reads them straight from `private/` (the film only as `.ogv`).

- In her copy the title has no Extras row until the ending has been watched (`PrivateFilm.extras_open`, a file in `user://`,
  not in the save), so the film isn't given away. A test build always has the row.
- With no file, a test build shows a blank card. Her copy (export feature `gift`) hides the entry and the ending moment.
- They can follow later: drop `christine.ogv` or `christine_qr.png` beside her .exe and the next start finds it. No update
  or rebuild, and an update never carries or removes them.
- The web build has neither.
