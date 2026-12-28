# Babble listening test (2026-12-28)

Scratch scripts behind https://claude.ai/artifact/6Rpd9YJ3ttG9DNb7C6BxQY, run on a cloud CPU. `lines.py` holds the lines and their made-up
versions; `now.py` renders today's babble, `qwen.py` Qwen3-TTS (pip `qwen-tts`, design a voice then clone it, about 5x real time),
`be.gd` Babble Engine, `page.py` builds the page. Paths assume `/home/user/bab`. Made-up words too close to English come out as English.

Second round: `lib.py` makes a nonsense library with Qwen3-TTS VoiceDesign (per voice and mood), `mid.py` chops it into
1 to 4 syllable chunks and babbles the lines from those (options 3a and 3b on the page).

Take two (option 3): `lib2.py` clones one voice per character for 20 clips each, `mid2.py` uses every chunk once and
holds pitch near that voice. The first try used a new VoiceDesign voice per clip, so lines jumped between voices.

Old Tads: `old.py` clones three CC0 LibriVox drama clips from huggingface.co/datasets/RPGForgeAI/librivox-character-voices
(A = V4rYQBnfIvvxZt0llbwS4, reader Larryhayes7; B = t5O3B66P93KsDdy1DJ1MW, Tommy Hersant; C = Or8NycrzeTOXU5utQLHqT,
Phil Chenevert), `midold.py` chops them.
