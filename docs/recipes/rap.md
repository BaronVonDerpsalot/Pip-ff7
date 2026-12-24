# Pip's freestyle: words into the cartridge, a rap out

At the microphone in the Backstage Tent (THE-305). She gives Pip three words, he plays for time, then raps them one word at a
time on the beat, in his zorbing jacket and shades, and finishes with a fart.

| Part | Where |
|---|---|
| The board sends its microphone over Bluetooth | `tools/cartridge/pip_cartridge/sound.h` |
| The listener: catches the sound, turns it into words on the laptop (Whisper), asks Claude for the rap | `tools/cartridge/ears/` (C#, `pip_ears.exe`) |
| What Claude is told | `tools/cartridge/ears/rap_brief.txt` |
| The game's end of the listener | `scripts/rap/rap_ears.gd` |
| The go itself | `scripts/rap/rap_set.gd`; the words on screen `rap_words.gd` |
| His ready-written raps and everything he says | `lines/raps.txt` (`rap_book.gd`); the two talks are in `lines/rooms.txt` |

**It never needs any of it.** No cartridge, or two misses: three cards to pick from, on a pad or keyboard. No internet or key: he
does one of his own, and claims to have misheard a word he has no verse for. Internet lost half way: he says so and farts.

## How it keeps time
- **The shape:** forty lines, about a minute and a half: an opening, a word (eight lines), a hook, a word, the hook, a word, an ending.
- **The beat falls where the `*` is.** Every line has four, in front of the words the beats land on, the last being the rhyme. The words
  between are spread by syllable, and what comes before the first `*` is a run-up into the bar, two syllables at most (`rap_words.gd`).
  A line without four marks still plays, spread evenly. `only=rap` checks every ready-written line.
- **The music:** `tools/music/rap_beat.py` makes it. Ten takes of four bars, 84 to 162 beats a minute, each busier and higher than the
  last; the last verse always gets the quickest. They are separate takes rather than one sped up. The decks have a slow version in
  four parts. Its speeds are repeated at the top of `backstage_tent.gd`: change both.
- **The clock is the music:** `song()` in `backstage_tent.gd` reads the player's position, so a slow frame can't pull the words off it.
- **His voice** is the user's own recordings of Pip: fourteen syllables cut from hoi, hello, hiya, Pip, oh, no, yes, sorry, uh oh and
  yay, bent on to notes by `tools/music/rap_voice.py`. `rap_voice.gd` gives each syllable of the line the nearest vowel, so rhymes
  sound alike. New takes: change `CUTS` in the script and run it. (A muted trumpet did this first; the user said it had to go.)

## Put it on a laptop
1. **The board:** new firmware (`cartridge.md`), then remove "Pip Cartridge" in Windows and pair it again, or Windows goes on
   believing what the old one had.
2. **The listener:** GitHub > Actions > Ears > newest run > `pip-ears-windows`. Unzip it as a folder called `ears` beside the game's
   .exe (or in `../builds/ears` to run from the project). About 200 MB. The game's updater does not carry it.
3. **The key:** `claude_key.txt`, holding only the key, beside the game's .exe (or in `../private/`). Never in the repo, a build or a
   chat. Use a key of its own with prepaid credit, a low limit and no automatic top-up: anybody with the folder can read it.
   Without the file everything else still works.
   **No key yet:** put the single word `pretend` in that file. The whole path runs (cartridge, words, waiting, her words
   in the rap) with a stand-in rap whose first line says it is a practice. Swap the word for the real key later.

## Worth knowing
- Model `claude-opus-5-6`, low effort, streamed. He starts as soon as the first verse is there. The model needs an account that allows
  30 days' data retention.
- What she says stays on the laptop and isn't saved. The words themselves go to Anthropic.
- The board only sends while Pip is asking, and only to a paired computer. Its light is turquoise.

## Test it with no board
- `tools/cartridge/test/test_sound in.s16 out.packets` makes a recording look as the board would send it.
- `pip_ears --say <folder of .packets>` prints what it hears.
- The whole thing: `room_probe.tscn -- --only=backstage_tent --ears="<pip_ears> --pretend <folder> --key <file> ..."` with
  `ANTHROPIC_BASE_URL` pointed at a stand-in. Without `--ears` it picks from the cards. Tests: `only=rap`.

## Gotchas
- 2026-12-23: verses can't go through `DialogueBox`: "I'll tell you for why:" reads as somebody called that speaking.
- 2026-12-23: Whisper always thinks about 30 seconds. `WithAudioContextSize` cut to the length of the word took it from 3 seconds to
  under 1 with no loss. Its bigger model was three times slower and no better on single words.
- 2026-12-23: on Linux the speech library needs `LD_LIBRARY_PATH=<out>/runtimes/linux-x64`.
