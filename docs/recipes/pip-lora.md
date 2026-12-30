# Recipe: Pip's LoRA training set

For a FLUX.1 dev LoRA: Pip in painted cinematic stills, with style LoRAs on top, then animated in Flow (the user, 2026-12-30). Gameplay Pip still comes only from the rig (DECISIONS, 2026-11-24).

## Make the set (free, about 3 minutes on a cloud thread)
1. `tools/cloud_setup.sh`
2. `xvfb-run -a -s "-screen 0 1280x1280x24" ../godot/godot --path . -s res://tools/pip_lora/render.gd -- /tmp/pipraw`
3. `python3 tools/pip_lora/build.py /tmp/pipraw /tmp/pipset` writes 56 1024px pictures, a `.txt` caption each, and `pipset.zip` beside the folder.

The set kept from 2026-12-30: project files `pip-lora/` (hsm). Trigger word: `p1pchar`. It isn't in git.

## Rules for the pictures
- **Plain model and textures only** (the user, 2026-12-30: no "Ghibli illustration processing"): no toon fill, outline, watercolour or grain. Plain colour backgrounds, no painted art.
- **No hat**: he doesn't usually wear one.
- **Never asleep**: no doze, yawn or lying down (his lids read as shut).
- Captions say pose, view, mood, light and background, never what Pip looks like.

## Gotchas
- `-s` scripts print autoload errors ("Identifier not found: ScreenChanger", quest log `changed` on Nil): harmless here.

## Train it on Colab (the user runs it; the user's plan from 2026-12-30, in place of RunPod)
`tools/pip_lora/train_colab.ipynb`, opened at https://colab.research.google.com/github/BaronVonDerpsalot/Pip-ff7/blob/main/tools/pip_lora/train_colab.ipynb : kohya sd-scripts, FLUX.1 dev fp8, L4 (24 GB), 2000 steps, checkpoints and test pictures to Drive every 250, resumes if run again. No Hugging Face login (ungated fp8 copy). **Not yet run**: its time and unit cost are unmeasured.

## Train it from a cloud thread (`colab.md` for the sign-in and tool)
`colab new -s lora --gpu L4`, upload `pip-lora-set.zip` to `content/` and `tools/pip_lora/colab_run.py` to `content/colab_train.py`, then `exec` a short script that starts it with `nohup` and logs to `/content/train.log`. LoRAs land in `/content/output`: download them before `colab stop -s lora`. **Not yet run**: on 2026-12-30 Colab had no L4 free (HTTP 503).

## Gotchas from the first runs (2026-12-30)
- **No T4** (15 GB): fp16 gives `avr_loss=nan` from step 1; bf16 works but runs at 63 s a step (26 hours). Use L4 or A100.
- **A cell keeps running after `colab exec` times out**: start the script with `colab exec -s lora --timeout 20`, then read `content/train.log` with `colab download`. Work started with `nohup` looks idle and Colab may remove the machine.
- One GPU session at a time on this account, and big cards are often refused (HTTP 503).
