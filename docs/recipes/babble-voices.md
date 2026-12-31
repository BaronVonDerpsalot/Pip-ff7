# Recipe: a babble voice from a real reader (LibriVox, then Qwen)

The way to make a character's gibberish voice (the user, 2026-12-28, after Tad). A real volunteer's voice is copied by
Qwen3-TTS, reads made-up words, and is chopped into a bank `scripts/babble.gd` plays on any line. It costs nothing and
runs on a cloud thread's CPU. The older pack voices are in `../audio/voice-packs.md`. Tool: `tools/voice/qwen_voice.py`.

## Set up (once a container, about 5 GB of downloads)

    python -m venv ../voice-env && . ../voice-env/bin/activate
    pip install torch torchaudio --index-url https://download.pytorch.org/whl/cpu
    pip install qwen-tts soundfile praat-parselmouth scipy numpy requests     # and ffmpeg on the PATH

## Steps

1. **Find.** `python -I tools/voice/qwen_voice.py find ../voice-try old male raspy drawl` downloads six CC0 clips from
   different readers, ready sorted with descriptions
   ([the set](https://huggingface.co/datasets/RPGForgeAI/librivox-character-voices): 3,700 LibriVox voices).
2. **Audition.** Put three on a listening page: the real reader, then the character's own lines in the copied voice.
   The user picks by ear; you can't. `tools/voice/scratch/listening/` has the page from Tad's test.
3. **Add** the winner to `VOICES` in `qwen_voice.py`, under the speaker's name as the lines write it, in lower case.
4. **Record.** `python -I tools/voice/qwen_voice.py record ../voice-clips <name>`: 34 clips, about a minute each. It
   skips clips already there, so run it again if it is cut off. Keep the clips in the project's shared files
   (`voice/<name>/`); they aren't in git.
5. **Build.** `python -I tools/voice/qwen_voice.py build ../voice-clips assets/voice <name>` writes the banks for every
   mood and adds the speaker to `presets.json`.
6. **Level.** `python3 tools/voice/level_banks.py` (THE-381; a bank without a level fails the tests) sets the bank to the same loudness as the
   others; `docs/recipes/sound-mix.md`.
7. Import, probe that `Babble.has_voice` is true and a line plays, add a review item (`review-list.md`).

## Gotchas
- **2026-12-28** Voices Qwen invents from a description (VoiceDesign) sounded like a young polished advert voice to
  the user, never a grizzled old man. Copy a real reader instead.
- **2026-12-28** VoiceDesign makes a new speaker for every clip, so chopped together one line jumped between male and
  female voices. Use one cloned reference per character.
- **2026-12-28** Reusing snippets was heard as repetition, and big pitch changes as "too mad". The tool records plenty
  and keeps pitch near the voice's own.
- **2026-12-28** Made-up words that look like English are read as English ("Mot tudai" was "not today"). The tool
  writes random syllables.
- **2026-12-28** Pitch or formant factors far from 1.0 lose the gravel of an old voice.
- Only take `cc0-1.0` rows (`find` does). The readers are real people: their voices are for gibberish, never for real
  words.
