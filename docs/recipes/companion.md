# Recipe: the phone companion (watching someone play)

A page on the user's phone while somebody plays on the PC: where Pip is, what is going on, the last words said, what
has been taken up and passed over, and a box for notes. Each note is stamped with that moment and a picture of the
screen. The game serves it over the home Wi-Fi. Code: `scripts/debug/companion.gd` and `companion_page.html`. THE-335.

## Using it (the user)
1. Double-click **Play with companion** in the Pip FF7 folder (`tools/play/companion.bat`), or press **F3** in any
   running copy from the repo (F3 again turns it off). The first time, Windows asks to let Godot through the
   firewall: tick **Private networks** and allow.
2. The game shows the address for 20 seconds (also in `game-notes/address.txt`). Open it on the phone, on the same Wi-Fi.
3. Tap a button (Bug, Stuck, Confused, Funny, Loved it, Needs more) for a note there and then, or type and press Save.
   The moment is taken when you start typing. If the game freezes or closes, notes wait on the phone and are sent
   when it answers again.

Off unless started, and never in Christine's copy (it goes where the debug menu goes).

## Going through the notes (Claude)
When the user says "go through the notes", read `game-notes/` beside the repo on the PC (folder tools).
- One `<start time>.jsonl` per session: `session`, `event` (places, talks, quests, items, stuck) and `note` lines.
  A note carries `tag`, `text` and `moment` (place, pos, aim, quests, last lines of talk, `shot`).
- Pictures are in the folder of the same name. Downscale before reading, and read only the ones a note needs.
- Sort notes into quick fixes and bigger ideas, and file them as usual. Then move the session to `game-notes/done/`.
  Never delete it. Notes are private play: never commit them or paste them whole into an issue or PR.

## Probe
```
xvfb-run -a godot --path . --rendering-method gl_compatibility res://tools/companion_probe/probe.tscn -- --companion --companion-dir=/tmp/notes --stay=30
node tools/companion_probe/phone.js http://127.0.0.1:8765 phone.png   # while it is up, after "port now" prints
```

## Gotchas
- 2026-12-25: `(dict["bytes"] as PackedByteArray).append_array(...)` appends to a copy. Take it out, append, put it back.
- 2026-12-25: a probe left running holds port 8765 and the next run moves to 8766. Under software drawing the game's
  timers run slow, so kill a finished probe by its process.
- 2026-12-25: from the cloud, `curl` needs `--noproxy '*'` for 127.0.0.1.
