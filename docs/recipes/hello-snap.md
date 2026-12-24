# Recipe: Hello snap

A tricking game of snap (the user's idea): Pip turns words over, and only a whole, proper hello may be answered.
Scene `scenes/minigames/hello_snap.tscn`, script `scripts/minigames/hello_snap.gd`. Open it and run it (F6).

**In the village since 2026-12-24** (the user: "Hit'em all, please!"): a hedgehog at the bottom of Stair Alley can never tell
when it's being said hello to, so Pip says the words and the player answers for the hedgehog (`stairs_snap` in
`data/minigames/spots.json`). Its words are `mg_snap_...` in `lines/minigame_hosts.txt` and `lines/minigame_after.txt`.

## Words and voice
- `HELLOS`, `NEARLY` and `CRUEL` at the top of the script are the whole deck.
- A take dropped into `assets/minigames/hello_snap/` replaces the squeak for its word. Name it with the word's
  letters only, lower case, `.ogg` or `.wav`: `hello`, `hellooooo`, `hellohello`, `helicopter`, `hellofaday` for "Hell of a day.",
  and `bellow` for HELLO!?!. "Hello!", "HELLO!" and "Hello?" share `hello`.
- For more than one version of a word, number the extras (`hello.wav`, `hello_2.wav`, `hello_3.wav`): one is picked
  each time, never the same one twice running.
- With a take, the take plays while the letters appear, so check by ear that it doesn't give the ending away early:
  record near misses with the same "Hel..." hang.

## A microphone or the cartridge
Call `answer()`. The pad's A and the cartridge's blow (button A, `cartridge.md`) already do through `talk`.

## Test
`godot --headless --path . res://tests/run_tests.tscn -- only=hello_snap`

The recording list is the "Hello snap" part of `tools/voice/studio/script.json` (`voice-studio.md`). Line id
`snap_<word>` becomes `assets/minigames/hello_snap/<word>.wav` (extras `<word>_2.wav`…). The repo is public: ask the user before copying a take in.
