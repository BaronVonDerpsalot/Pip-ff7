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
