# Free voice packs for the cast's babble (THE-246)

The pack audio itself isn't in the repo. Download into one folder, unzip each into a folder named after its zip (the RTS mp3 goes in
loose), then run `python -I tools/voice/pack_voices.py <that folder> assets/voice`. The cast and its settings are in
that script. All CC0, checked on 2026-12-21 on the download page and any licence file inside.

| Pack | Page | Used for |
|---|---|---|
| Kenney Voiceover Pack (female, male) | https://opengameart.org/content/voiceover-pack-40-lines | Firefly; Nutley, Fennick |
| Kenney Voiceover Pack: Fighter | https://opengameart.org/content/voiceover-pack-fighter-40-taunts | toad, Hobb |
| RPG Male Adventurer | https://opengameart.org/content/voice-clip-pack-male-adventurer-rpg | frog drummer |
| RTS commands and reports (Scribe) | https://opengameart.org/content/rts-commands-and-reports | mole, Teeterlow |
| Female RPG Voice Starter Pack (cicifyre), types 1 and 2 | https://opengameart.org/content/female-rpg-voice-starter-pack | Mistle, Pim, Twitch, Bulratha, Dorrit, tadpoles |
| Bright Female (cicifyre) | https://opengameart.org/content/voice-clip-packs-for-visual-novels-and-rpgs | Pellicott, Ottoline |

The table names the main users of each pack. Pip has no babble in the game (DECISIONS, 2026-12-24). A bank made from the
user's own studio takes is kept for later, shuffled by
`python tools/voice/pip_simlish.py` into `assets/voice/pip/` (run it again after new takes).
To turn it on, add a `pip` entry to `assets/voice/presets.json`, and only when the user asks.

cicifyre's Mature Female pack is kept for one character only and isn't used here, nor is its echo treatment.

No words should survive: each syllable scrap is 0.1 to 0.22 s, comes from a word of two or more syllables, and is
shuffled. Only a listener can confirm it.

Uppbeat's licence doesn't allow redistributing its audio, so none of it goes in this public repo.

Tad doesn't come from a pack: he is a Qwen3-TTS copy of a CC0 LibriVox clip (reader Tommy Hersant), reading made-up words,
chopped and lightly re-pitched by `tools/voice/qwen_voice.py` (THE-375, the user's pick on 2026-12-28). How to give another
character a voice this way: `docs/recipes/babble-voices.md`.
