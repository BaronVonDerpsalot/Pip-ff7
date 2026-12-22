# Recipe: Hello snap

A tricking game of snap (the user's idea): Pip turns words over, and only a whole, proper hello may be answered.
Scene `scenes/snap/hello_snap.tscn`, script `scripts/minigames/hello_snap.gd`. Open it and run it (F6).

**Not in the game yet, on purpose** (the user has not asked for it in the Christmas build): no spot in the world and
no menu entry. It sits outside `scenes/minigames/` because `tests/test_minigame_spots.gd` requires a spot for every
scene there. To put it in the world, move the scene there and add it to `data/minigames/spots.json`
(`minigame-spots.md`).

## Words and voice
- `HELLOS`, `NEARLY` and `CRUEL` at the top of the script are the whole deck.
- A take dropped into `assets/minigames/hello_snap/` replaces the squeak for its word. Name it with the word's
  letters only, lower case, `.ogg` or `.wav`: `hello`, `hellooooo`, `hellohello`, `helicopter`, `hellofaday` for "Hell of a day.",
  and `bellow` for HELLO!?!. "Hello!", "HELLO!" and "Hello?" share `hello`.
- With a take, the take plays while the letters appear, so check by ear that it doesn't give the ending away early:
  record near misses with the same "Hel..." hang.

## A microphone or the cartridge
Call `answer()`. The pad's A and the cartridge's blow (button A, `cartridge.md`) already do through `talk`.

## Test
`godot --headless --path . res://tests/run_tests.tscn -- only=hello_snap`

The recording list is the "Hello snap" part of `tools/voice/studio/script.json` (`voice-studio.md`). Line id
`snap_<word>` becomes `assets/minigames/hello_snap/<word>.wav`. The repo is public: ask the user before copying a take in.
