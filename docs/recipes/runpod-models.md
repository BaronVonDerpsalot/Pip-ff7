# Recipe: what is on the RunPod volume, and the painting recipe as it stood on 2026-12-17

> **2026-12-30: the network volume `pip-ff7-comfy` is deleted** and the user is leaving RunPod. Its paintings, input pictures and 3D outputs are in project files `runpod-export-2026-12-30/` (zips plus `manifest.json`). Models were not copied; all were public downloads. What follows about the volume is history.

Inventory of the network volume `pip-ff7-comfy` (EU-RO-1, 100 GB), read through the pod's JupyterLab on 2026-12-17. How pods are made and driven: `comfyui.md`. Stopping and the watchdog: `runpod-killswitch.md`.

## Models (under `/workspace/runpod-slim/ComfyUI/models/`)
- **Painter:** `flux1-dev-fp8.safetensors` (checkpoint), ControlNet `flux-union-pro-2.safetensors` (Shakker Union Pro 2.0, 4.3 GB), VAE `ae.safetensors`.
- **LoRAs:** `Ghibli-Art.safetensors` (strangerzonehf, the settled look), `ghibsky_v2.safetensors`, `ghibli_style_instantx.safetensors`, `gh1bli-style.safetensors`.
- **Also there:** Kontext `flux1-dev-kontext_fp8_scaled.safetensors` (diffusion_models), Redux `flux1-redux-dev.safetensors` with `sigclip_vision_patch14_384.safetensors`, Depth Anything V2 `depth_anything_v2_vitl_fp16.safetensors`, SAM 2.1 `sam2.1_hiera_large-fp16.safetensors`, SAM 3 `sam3.pt`.
- **Custom nodes:** comfyui-segment-anything-2, ComfyUI-TBG-SAM3, ComfyUI-DepthAnythingV2, ComfyUI-KJNodes, ComfyUI-RunpodDirect, Civicomfy, `pip_watchdog`.
- The Qwen and Z-Image Ghibli LoRAs named in `painting-from-blockout.md` are not on the volume.

## The painting recipe at the end of 2026-12-17 (from the segmentation threads)
- No saved ComfyUI UI workflows exist on the volume (`user/default/workflows` is absent). Every workflow is an API graph built in Python and posted to `/prompt`. A ready-to-import copy of the current one is `tools/runpod/workflows/flux_ghibli_stack_depth_api.json` (API format: save it, or paste it through ComfyUI's "Load (API)" tooling).
- Graph: FLUX.1 dev fp8, a LoRA chain, one ControlNet apply with the Union Pro depth map (strength 0.7, start 0, end 0.6), optional second apply with blockout edges (0.3, end 0.6; leave it out, it makes paintings look like renders), KSampler euler/simple, 28 steps, cfg 1.0, FluxGuidance 3.5, 1344x768, no negative prompt.
- **LoRA stack:** Ghibli-Art 0.6 plus Ghibsky 0.6, with "Ghibli Art, GHIBSKY style painting," at the start of the prompt. Ghibli-Art 1.0 alone is the other keeper. InstantX, gh1bli and no LoRA look like the blockout. Strength 0.45 to 0.8 makes no real difference.
- Seeds 101, 202 and 303 per scene: seed luck beats LoRA choice, so paint three and pick.
- Prompt order: shot type and angle words, named object kinds from the blockout, materials, shared tail ("modern Studio Ghibli animated-film background painting, crisp and high definition, no grain, clean outlines, vibrant rich colours, bright daylight, midday sun high overhead, clear blue sky, soft short shadows"). No lantern or glow words at noon.
- Masks and floor: SAM 3 text prompts at confidence 0.3 (39 of 41 props found), floor from ground, grass, path and paving prompts. Details are in the segmentation survey in PR 200.
- The scripts (`willow_paint.py`, `sweep_paint.py`, `stage_lora.py`, `mk_ext3.py` and friends in `tools/segment/bench/`) are in the unmerged PRs 200, 207 and 229, not on main.

## Recent outputs
Still on the volume under `output/pip/`: `ext4` (seven more Wickwater scenes, three seeds), `sweep` (three scenes, strengths and seeds), `willow`, `lorabench`, `roadtest`, `wick`, and older `bulk` (the slice screens). A selection of 75 paintings and four contact sheets was copied to project files `runpod-pull-2026-12-17/` on 2026-12-17.
