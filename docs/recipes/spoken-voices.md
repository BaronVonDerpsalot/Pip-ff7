# Recipe: spoken voices (THE-326)

Everyone in the Prologue and Wickwater except Pip says their lines in real words. Pip is silent and "A voice" keeps her own
echo. A line with no recording babbles as before, so nothing breaks while a line waits.

## How the game finds a clip
`assets/voice/spoken/<speaker>/<key>.ogg`, where the key is a sum of the speaker and the exact words in the lines file
(`Spoken.key` in `scripts/spoken.gd`, `key()` in `tools/voice/spoken/lines.py`). Nothing is wired by hand. **Reword a line
and it babbles** until it's recorded again. Options, "Spoken voices" turns them all off.

## Change something (`tools/voice/spoken/`)
- **What's missing:** `python3 tools/voice/spoken/finish.py --missing` lists lines with no clip, and clips with no line.
- **How a line is played:** its row in `directions.txt`. **Who sounds like what:** `cast.py`.
- **A new lines file:** add its name to `FILES` in `lines.py`.
- **Record:** `jobs.py > jobs.json`, then a card with 48 GB (`pod/README.md`): `pod/record.sh` does the rest. Put the
  chosen voices back in `/workspace/refs/` first (they are kept in the project files, `voice/spoken-refs/`), or everyone
  is recast. Then `finish.py full.tar` sets size, echo and loudness and writes the clips.

## What the user asked for
Unserious lines play like theatre: high drama, swinging tones. Pensive, morose and shy stay subtle. Accents, clustered
by species. Quality over quantity.

## Gotchas
- 2026-12-24: The first full cast was vetoed: "They're all high pitched whiney Americans." Voices invented in their own
  language and then cloned into English lost the accent, and "theatrical, projecting to the back row" on every line pushed
  the pitch up (a conductor at 290 Hz). Check each voice's pitch against its range in `cast.py` before recording, and let
  the user hear a voice before its lines are made. `pod/ways.py` compares ways of casting, real speakers among them.
- 2026-12-24: Reading voices make reading performances. Cast from an invented, described actor, not from a corpus of
  people reading sentences.
- 2026-12-24: Lines are performed in runs, with a throwaway line at each end that is cut off, so first and last words
  get a natural run-up. Cut in the longest quiet stretch between the two words, not at the word times.
- 2026-12-24: Avoid "breathy", "soft" and "hushed" as directions for women's voices: the first auditions came out
  "unnervingly erotic". Ask for energy and age instead.
- 2026-12-24: An accent needs both halves: a voice invented in its own language, and the accent named in every line.

- 2026-12-24: Two 48 GB cards at $1.09 an hour each beat one 96 GB card at $2.71: a line takes the same time on either.
  The voice model fills a 48 GB card, so the checking (Whisper) runs on the processor.
- 2026-12-24: A take can say every word and still be thrown away. If the same lines fail on every try, suspect the cutting
  (`cut()` in `pod/record.py`) before the voice.
- 2026-12-24: Accents are not measured, only heard: `pod/accent.py` doesn't run on the card's current transformers.

## Licences
Fish Audio Drama 3: free for this project, and the credits must say "Built with Fish Audio". Bulratha is cloned from a
public domain LibriVox reader (`kyutai/tts-voices`, `voice-zero`). The rest are invented and belong to nobody. Never use
that pack's `expresso` or `ears` folders (non-commercial).
