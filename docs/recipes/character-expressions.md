# Recipe: character expression portraits on RunPod (test run 2026-12-20)

Plan from the user: RunPod makes a character on white with a neutral face, Meshy makes the 3D model from it, then the same character is repainted with the expressions the story needs, shown as portraits beside dialogue boxes. Cinematics are either the 3D models with portraits, or fully RunPod-rendered scenes held to a Godot screenshot's depth map (the same Union Pro depth route as `painting-from-blockout.md`).

## What was run
`scratch/expr/run.py <podId> <outdir>` (stdout only, no ComfyUI UI needed) on a fresh 4090 pod, volume models only, nothing downloaded:
1. Neutral: FLUX.1 dev fp8 + Ghibli-Art 0.6 + Ghibsky 0.6, 832x1216, three seeds (101, 202, 303), plain white background in the prompt.
2. Expressions from neutral seed 101 (happy, sad, angry, surprised), three ways: FLUX img2img at denoise 0.5 and 0.6 with the same character words plus the expression; FLUX Kontext (`flux1-dev-kontext_fp8_scaled`, 20 steps, guidance 2.5) with an instruction ("Change her facial expression to ... Keep the same character, hair, wings, clothes, pose, art style and plain white background exactly the same").
3. `scratch/expr/sheet.py` and `sheet_neutral.py` make the contact sheets. Results are in project files `expression-test-2026-12-20/` for the user to judge by eye; no verdict is written here.

Cost: pod about 17 minutes, balance $4.21 to $4.04 (about $0.17).

## How it is wired (so it can be redone)
- Kontext reuses the checkpoint's CLIP and VAE (`CheckpointLoaderSimple` outputs 1 and 2) with `UNETLoader` for the Kontext weights, because the volume has no separate `clip_l`/`t5xxl` files. Graph: `FluxKontextImageScale` > `VAEEncode` > `ReferenceLatent` (on the text conditioning) > `FluxGuidance` > `KSampler` (euler/simple, cfg 1, `ConditioningZeroOut` negative).
- Using references: Kontext takes the neutral portrait as a reference image; Redux (`flux1-redux-dev`) is also on the volume but was not tried.
- Timing: first image loads the model (about 4 min); then roughly 30 to 50 s per image, Kontext a little slower.

## Gotchas
- **Pod create body** (2026-12-20): the v2 API wants `image`, `gpu {id,count}`, `disk` and `mounts {network:[...]}`; the `imageName`/`gpuTypeIds`/`networkVolumeId` names return 422.
- **`killswitch.py stop --force` rewrites `docs/backups/runpod-volume-manifest.json`**: commit it after (docs only).

## Rule: no humans or near-humans (the user, 2026-12-20)
Characters must not be human or close to it (no elves). The first test's fairy girl stands in for Mistle only. Firefly is an actual firefly: cute, has a face, Ghibli/Disney in feel. Run it with `EXPR_CHAR="<character words>" python3 scratch/expr/run.py <pod> <out>`. Second run (insect Firefly) cost about the same, about $0.17; sheets in project files `expression-test-2026-12-20/firefly/`.

## Decision (the user, 2026-12-20)
Use Kontext for the expression set (see `docs/DECISIONS.md`). Next step is a Meshy 3D model from the neutral portrait, which needs his yes before credits are spent.

## Full set (2026-12-20)
`scratch/expr/run_set.py <pod> <out> <neutral.png>` runs 16 more Kontext expressions (laughing, excited, soft_smile, smug, wink, determined, worried, scared, crying, pained, shouting, embarrassed, confused, disgusted, sleepy, deadpan) from the neutral seed 101 Firefly; `sheet_set.py` makes the sheet. About 14 minutes, about $0.22. Files in project files `expression-test-2026-12-20/firefly-set/`.

## Real Firefly (the user's design, 2026-12-20)
The user's own design is a 145x197 reference image. `neutral_from_ref.py` made three clean redraws with Kontext; the user chose number 2, then `run_set.py <pod> <out> neutral_22.png` made the 20 expressions (about 17 minutes, about $0.27). Files: project files `expression-test-2026-12-20/firefly-real/` (the earlier insect sets there and in `firefly/`, `firefly-set/` are a wrong design, kept for the record).
