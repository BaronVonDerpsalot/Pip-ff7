# Voice bake-off (24 Dec 2026)

Eight builds of seven voice models performed 19 lines each. Listening page: https://claude.ai/artifact/BM9dhe5wTpVVyVNrD9wYTN (opens for the hsm account). Results are on THE-326. Nothing here is loaded by the game. The scripts are a record of what ran, not a one-command tool: the fixes below were made by hand on the pod.

- `rp.py` runs the RunPod pod and volume, `cases.py` holds voices, lines and each model's prompt format, `pod/` runs on the pod.
- Cost: $2.71, about 20 minutes of CPU pod and 60 of an RTX PRO 6000. Pod and volume deleted.

## Gotchas
- **A described accent mostly comes out American.** Asking a model to invent "a French woman speaking English" scored as American or British in most takes. Invent the voice speaking its own language, then clone that clip into English (`pod/native.py`); the accent comes with it.
- **Drama 3 sheds the accent when it clones.** Write it into the line as well, `[strong French accent]`: the share scored as native fell from 0.73 to 0.55, and to 0.24 on the int4 build.
- An audio chatbot (Qwen2.5-Omni) can't judge accents: it gave nearly the same answer for every clip. Voxlect (`pod/acc.py`) can tell them apart.
- `fishaudio/drama-3-int4` and Higgs run on sglang-omni. On this pod it needed `nvidia-cuda-nvcc`, `-crt` and `nvidia-nvvm` all at 13.0.88, `ninja` on the PATH and a `libcudart.so` link (`pod/hs.sh`). Turn off CUDA graphs and torch compile, or start-up takes over ten minutes. Drama 3 there refuses a `seed`.
- Read model files once with parallel `dd` before loading: memory-mapped loads from the network volume crawl.
- Keep Python environments on local disk and store them on the volume as `.tzst` files. Installing onto the volume is far too slow. A 210 GB volume filled up; a full one truncates files silently.

## The user's picks (24 Dec 2026)

`picks.json` has every pick with its prompt and take, `picked/` the 18 winning clips, `refs/` the eight invented voices to clone from (their words are in `picks.json`).

| Model | Picks | Won on |
|---|---|---|
| Drama 3 (39 GB) | 6 | Firefly, Fennick, the well |
| Drama 3 (21 GB) | 5 | quiet grief, laughter, joyful sobbing, mood swings, Bulratha outraged then soft |
| DramaBox | 4 | the general, Bulratha's rage, Toad's flat "No.", Teeterlow's dread |
| VoxCPM2 | 3 | Mistle, Bulratha's default line, Toad being tender |

- His taste: British voices, and foreign accents, where the uncanny valley is harder to spot. Sad and quiet lines played that way; everything else, the default included, "a touch dramatic". He found the earlier Drama 3 voices "a little flat".
- Drama 3 in either size took 11 of 18. Five of the six 39 GB picks are takes with the accent written into the line.
- Higgs, LAION-Box, Scenema and Qwen3 won nothing. Whispered terror (Mistle) got no pick, so no model has earned it yet.
