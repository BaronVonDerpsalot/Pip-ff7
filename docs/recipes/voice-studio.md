# Voice studio: the user records Pip

Double-click `tools\voice\studio\start.bat` on the PC (or `python tools/voice/studio/studio.py`). A page opens at
http://localhost:8765 with every line still to record. Closing the black window stops it.

- **The list** is `tools/voice/studio/script.json`, and `assets/voice/pip_lines.json` for his hellos and fart lines, which the
  game reads too (`hello.md`, "Pip's lines"). To ask him for a recording, add a line there (its part, a new id,
  what to say, how to say it, how many takes) and commit. Never change or reuse an id that has recordings.
  A part with `"top": true` is listed straight after "Setting up"; use it for what he wants to record next. The
  generic reactions (`say_*`) and the walking-about clips (`idle_*`, the words are only an acting prompt) are there.
  Nothing plays either yet.
- **Hum along** (2027-01-02): every track with a `track.json` in `assets/music/` or this PC's `local_music/tracks/` is a line
  (`hum_<track id>`). Record plays the track from the top through headphones as the take starts, so a take can be lined up with
  its song later (allow for the mic's and headphones' small delay). Nothing plays these takes yet. Use headphones with a
  cable, or keep the laptop's own mic chosen: a Bluetooth headset's mic sounds like a phone call. The tunes are licensed or
  private, so hum takes stay out of the public repo until the user says otherwise.
- **The takes** are 24-bit mono WAVs in `..\kept-assets\voice\studio\<line id>\`, with `studio.json` beside them
  (ticked takes, notes, his own lines). Any account reads them from the PC's folder; a cloud session with the PC off
  can't. Count what's recorded from the files, not from memory or the board.
- **Versions:** a line can have any number of takes. The ones ticked "Use in game" (`stars` in `studio.json`) are the
  ones to copy in; with none ticked, any take still in the line's folder. Copy every chosen one, numbered, and the game
  picks between them without repeating: hellos and `pip_name` / `pip_mynameis` as `<line id>_1.wav`, `_2`…
  (`hello.md`); Hello snap as `<word>.wav`, `<word>_2.wav`… (`hello-snap.md`). His other noises with a place in
  the game are the `NOISES` in `use_takes.py`, played with `PipVoice.now`; the rest of the lines aren't played yet.
- **Hearing them at once:** "Put my takes in the game" on the page trims and copies the takes the game has a place for into
  `local_music/sfx/` on that PC (`use_takes.py --private`). Not in git, wins over the repo's, and a build made on that PC carries
  them. Pressing it again does only the new ones. Hello snap's words aren't included.
- **Putting them in the repo:** `python tools/voice/studio/use_takes.py` does the trimming, loudness and naming (ticked takes,
  else all), then import and commit the `.ogg` and `.import` files. The user's takes first went in 2026-12-24.
- **Using a take in the game** means copying it into `assets/`, and the repo is public: ask the user first.
- Nothing is deleted: "Bin" moves a take to `_binned\`.
- It is a local page, not an artifact, so that all accounts share one set of recordings (DECISIONS, 2026-12-22).
- `tools/voice/recorder.html` is the older babble-phrase recorder. The cast's voices are now made as `babble-voices.md` says
  (LibriVox readers copied by Qwen; the free packs in `docs/audio/voice-packs.md` are the older ones).
