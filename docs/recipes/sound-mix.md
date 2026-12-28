# Recipe: the sound mix (THE-381)

Who may speak, and what sinks to make room for them. Code: `scripts/sound_mix.gd` (`SoundMix`), used by every `Babble`. How a voice itself sounds is `docs/audio/voice-packs.md`; the beds are `crowd-ambience.md` and `place-sounds.md`; the music is `music.md`.

## The rules
1. **One voice at a time.** Each `Babble` has a `rank`. A higher rank cuts a lower one off. A lower one that starts meanwhile shows its words and makes no sound.
2. **The music and the beds go down for the speaker**, by rank, fast (24 dB a second), and come back slowly (4 dB a second, 0.7 s after the last word).
3. **Words over heads take turns too.** Villagers talking to each other are read only within 10 m, one talk at a time with 4 s between, and never while somebody speaks to Pip. A passer-by's line goes once there has been time to read it.

| Rank | Who | Voice | Music | Beds |
|---|---|---|---|---|
| `CHAT` | Pip and Firefly as they walk | -3 dB | -5 dB | -2 dB |
| `REPLY` | somebody answering his hello or his fart; pokes; Pip's own recorded words | -1 | -5 | -2 |
| `OWN` | games, the rap, anything that sees to its own music (what a new `Babble` gets) | 0 | 0 | 0 |
| `CALL` | somebody who needs him | 0 | -10 | -10 |
| `TALK` | a conversation, for as long as its box is open | 0 | -7 | 0 (they sink by themselves) |

`SoundMix.wanted()` is true for `CALL` and `TALK`: Pip and Firefly's chat stops, and so do passers-by's words.

## Make somebody call out to Pip
Give their `Babble` `rank = SoundMix.Rank.CALL` before `say()`. That is all: the rest makes room. Nothing in the game uses it yet; it is there for the side quests (`docs/plans/side-quests.md`). Babble comes from the middle, so a call that should come from one side still needs a player with a place in the world.

## Buses
Master (with a limiter at -1 dB) has Music, Effects and Voice, each with a slider. `Ambience` (`GameSettings.BEDS`) sits under Effects: put loops and far-off calls on it, never on Effects itself, or they won't sink. Ask for buses with `GameSettings.bus(...)`.

## Voices are evened out
The banks run from -26 to -14 LUFS. `assets/voice/levels.json` holds the dB that brings each to -19, and `Babble` adds it. After adding or changing a voice run `python3 tools/voice/level_banks.py`; `test_sound_mix` fails for a bank without a level.

## Measure it
`GODOT=../godot/godot tools/sound_mix/measure.sh <folder>` walks Pip round Wickwater from one villager to the next with no window, in real time (a minute and a half), records every bus to a wav and prints the loudness, how long somebody was speaking, how many words were up and whose. `margin.py` says how far voices stand above the rest. For a before and after, run it in a second worktree as well. The song is the same in every walk, but the villagers aren't, so trust a difference of several dB or tens of percent, not less.

First measured 2026-12-28: before, voices stood about 4 to 7 dB over the rest, the peaks went over full, and 1.7 lines were up over heads on average in the market, up to 5 at once elsewhere. After: half as many words in the market, and somebody calling over the same song stands about 15 dB over the rest where it was 4.

## Gotchas
- **The crowd wasn't the noise** (2026-12-28): the murmur and bustle measured about 10 dB under the music. What crowded the market was words over heads, most of them villagers talking to each other, up nearly all the time and making no sound at all. Count what is on screen before turning anything down.
- **`Music.hush` is asked by several at once**: the lowest in a frame wins. Call it every frame.
