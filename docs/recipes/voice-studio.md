# Voice studio: the user records Pip

Double-click `tools\voice\studio\start.bat` on the PC (or `python tools/voice/studio/studio.py`). A page opens at
http://localhost:8765 with every line still to record. Closing the black window stops it.

- **The list** is `tools/voice/studio/script.json`. To ask him for a recording, add a line there (its part, a new id,
  what to say, how to say it, how many takes) and commit. Never change or reuse an id that has recordings.
- **The takes** are 24-bit mono WAVs in `..\kept-assets\voice\studio\<line id>\`, with `studio.json` beside them
  (starred takes, notes, his own lines). Any account reads them from the PC's folder; a cloud session with the PC off
  can't. Count what's recorded from the files, not from memory or the board.
- **Using a take in the game** means copying it into `assets/`, and the repo is public: ask the user first.
- Nothing is deleted: "Bin" moves a take to `_binned\`.
- It is a local page, not an artifact, so that all accounts share one set of recordings (DECISIONS, 2026-12-22).
- `tools/voice/recorder.html` is the older babble-phrase recorder. The cast's babble now comes from free packs
  (`docs/audio/voice-packs.md`).
