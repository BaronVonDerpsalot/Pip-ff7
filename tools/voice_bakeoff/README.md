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
