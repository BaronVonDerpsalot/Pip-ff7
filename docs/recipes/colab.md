# Colab from a cloud thread

Google's official command line tool, `google-colab-cli` (Linux and macOS only, so not the user's Windows PC). THE-410.

## Once per Claude account: the sign-in
1. The user opens https://colab.research.google.com/github/BaronVonDerpsalot/Pip-ff7/blob/main/tools/colab/sign_in.ipynb, runs the cell, signs in and pastes the code back **into the notebook**.
2. He saves the printed `COLAB_TOKEN_B64=...` line as an environment variable in the project's cloud environment settings. A new session picks it up.

The token reaches Colab, his name and email. Not Drive, not other Google Cloud services. Never put it in the repo, chat, project files or memory. Revoke: https://myaccount.google.com/permissions.

## Each session
```
tools/colab/setup.sh          # installs the tool, writes the token
colab sessions                # anything left running?
colab usage                   # credits and burn rate
colab new -s pip --gpu T4     # or L4
colab exec / upload / download / install   (see `colab help <command>`)
colab stop -s pip             # ALWAYS: a running session burns credits
```
- About 80 credits a month. Cost a job before starting it and keep trials short (CLAUDE.md, "Money").
- The "no keyring" warning on every command is harmless: the token is read from `~/.config/colab-cli/token.json`.
- The token leaves Drive out. To use Drive, see "Google Drive" below.
- A Colab machine is wiped when it stops: ComfyUI and its models are set up again each time.
- **Each account needs both the sign-in and the network hosts** (31 Dec 2026): on m35 there was no token and the cloud environment refused `colab.research.google.com`. hsm has both.
- Tried 30 Dec 2026: the narrow sign-in works, and so do the runtime hosts through the cloud proxy.

## ComfyUI
```
colab new -s pip --gpu T4
colab exec -s pip --timeout 500 -f tools/colab/comfy_up.py          # install and start, about 75 s
colab upload -s pip workflow.json content/workflow.json             # API-format workflow
colab exec -s pip --timeout 380 -f tools/colab/comfy_run.py         # queues it, prints the files made
colab download -s pip content/ComfyUI/output/<file> <here>
colab stop -s pip
```
- Put models in `/content/ComfyUI/models/...` first, with a short script run by `exec`. SD 1.5 (2 GB) took 30 s.
- T4 has 15 GB of video memory; FLUX-sized work wants L4 (24 GB). `exec` needs `--timeout` for anything over 30 s.
- There is no web page to click in: it is driven through the API from here.

## Long jobs
- **A machine with an idle kernel is taken back** (30 Dec 2026, twice): `colab` 0.8.1 sends no keep-alive, and a ComfyUI server started in the background does not count. Run the work and its waiting loop in one `exec` cell (`tools/colab/bake3d/run_jobs.py`), and run that `exec` as a background command. Fetch results with `colab download` as they appear; it works while the cell runs.
- Public models download straight from huggingface.co/Comfy-Org in a few minutes, so a job can run without the Drive tap.
- T4 High-RAM (`--high-mem`) cost 2.17 credits an hour. A 503 means no capacity: retry, or drop `--high-mem`.
- Image to 3D: `tools/colab/bake3d/img_to_3d.py` builds the graphs. Pixal3D took 5 to 10 min a model on a T4, much longer for a busy shape.
- Bake-off, 30 Dec, game's toon look: Pixal3D stayed close to the painting (stiff things good at 1,500 triangles). TRELLIS 2 was plainer and slower (hat 32 min), and turned a pink tutu on white into a flat white square.
- Buildings and creatures, 30 Dec: a chunky hut was excellent even at 3,000 triangles; a shop with thin walls tore into holes. Creatures match their pictures at 6,000 (darker, glossier) and keep the picture's pose, so draw them arms out. `tools/colab/bake3d/transfer_rig.py` puts a current creature's skeleton on a new model of it (the frog walked). A detailed shape takes about 25 min a model on a T4, a simple one 5.
- `cudaErrorNoKernelImageForDevice`: upload `tools/colab/cpu_linalg_fallback.py` to `content/` before `comfy_up.py`, which installs it.

## Google Drive (the user's ComfyUI models live there)
`colab drivemount -s <name> </dev/null` prints a Google link and reports failure. Send the user the whole link (set `COLUMNS=4000` so it isn't cut); he approves with the Colab account, nothing to paste back. Run the same command again and it mounts at `/content/drive`. Once per machine.
- `MyDrive/ComfyUI/models` holds FLUX dev and fill, TRELLIS 2, Pixal3D, Step1X-3D, Illustrious XL and union ControlNets (about 100 GB, 30 Dec 2026). `MyDrive/Colab Notebooks/Comfy.ipynb` is the user's own setup.
- The same Drive holds personal and business files: read and write only ComfyUI and project files.
