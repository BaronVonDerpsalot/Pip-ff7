# Base model comparison for the painting pipeline (2026-12-13)

Research only; nothing was run or spent. "V" = read on the linked page; "I" = my inference.
Fetched pages were sometimes cached copies (dates in notes), and some pages omit licences or VRAM, so those are marked unknown.

## Short answer
- A Ghibli LoRA does not exist for "every model". It exists for FLUX.1, SDXL, SD3.5, Qwen-Image (20B) and Z-Image Turbo. I found none for Qwen-Image 2.1 or FLUX.2.
- Qwen-Image 2.1 (7B, Sept 2026) has a depth/edge union ControlNet merged into ComfyUI core, but its licence is research-only, so it is out for a game.
- Current FLUX.1 + Union Pro 2.0 is still a reasonable setup. The strongest challengers are Z-Image Turbo and the original Qwen-Image 20B, both Apache 2.0.

## Table
| Candidate | Control today | Ghibli/painterly LoRA | 4090 fit / speed | Licence for a game | Disk | Verdict |
|---|---|---|---|---|---|---|
| FLUX.1 dev (current) | Union Pro 2.0 depth+edge (already working, ~40 s at 1344x768) | Yes, several (e.g. [twn39](https://huggingface.co/twn39/flux-ghibli-lora-v2)) | Fits (known, in use) | Weights non-commercial; outputs generally usable commercially (I, from FLUX.2 dev card wording; check FLUX.1 dev terms) | Already on volume | Baseline |
| FLUX.2 dev (32B) | [Fun Controlnet Union](https://huggingface.co/alibaba-pai/FLUX.2-dev-Fun-Controlnet-Union): canny/HED/depth/pose/MLSD (V) | None found | Needs fp8/4-bit on 24 GB, slow (I). [Card](https://huggingface.co/black-forest-labs/FLUX.2-dev) | Non-commercial licence; card says outputs may be used commercially (V) | Large (32B) | Not worth it |
| Qwen-Image 20B (Apache 2.0) | [InstantX Union](https://huggingface.co/InstantX/Qwen-Image-ControlNet-Union) (canny, softedge, depth, pose), DiffSynth depth/canny patches and union LoRA, native ComfyUI (V) | Yes, [Ghiblioror](https://civitai.com/models/1867736/ghiblioror) (Aug 2025, 0.7-1.0 weight, V) | fp8 20.4 GB; ~86% of 24 GB, ~71 s/img on a 4090D at default steps, ~34 s with 8-step Lightning LoRA ([ComfyUI docs](https://docs.comfy.org/tutorials/image/qwen/qwen-image.md)) | Apache 2.0 (V) | ~20 GB fp8 + text encoder + ControlNet | Primary candidate |
| Qwen-Image 2.1 (7B) | [Fun ControlNet Union](https://comfyui-wiki.com/en/news/2026-09-24-qwen-image-2-1-fun-controlnet-union), 8 controls, in ComfyUI core (V) | None found; the [official LoRA pack](https://comfyui-wiki.com/ja/news/2026-09-27-qwen-image-2-1-loras) has no painterly style | Needs ~24 GB+ (V, [MarkTechPost](https://www.marktechpost.com/2026/09/21/alibaba-qwen-releases-qwen-image-2-1/?noamp=mobile)) | Qwen Research Licence: commercial needs a separate licence (V) | ~7.5 GB control + model | Excluded on licence. This is what StableGen centres on |
| Z-Image Turbo (6B) | [Fun Controlnet Union 2.1](https://huggingface.co/alibaba-pai/Z-Image-Turbo-Fun-Controlnet-Union-2.1): canny/depth/HED/scribble etc., scale 0.65-1.0 (V). Apache 2.0 | Yes, [Ghibli LoRA](https://huggingface.co/9r4n4y/Z-Image-Turbo-Ghibli-Style-backup) (trained on 4o outputs, V), and trainers exist ([fal](https://fal.ai/models/fal-ai/z-image-trainer)) | 8 steps, fits 16 GB ([ComfyUI docs](https://docs.comfy.org/tutorials/image/z-image/z-image-turbo)) so likely ~10 s (I) | Apache 2.0 for base (page says "not stated"; the Ghibli LoRA and ControlNet are Apache) | Smallest of the set | Fallback; fastest to iterate |
| SDXL class | Mature depth/canny/union ControlNets (I, not re-verified today) | Many | Easy, ~10 s (I) | OpenRAIL++ (I) | ~7 GB | Cheap baseline only |

## StableGen
The [StableGen 0.4.0 notes](https://comfyui-wiki.com/en/news/2026-10-28-stablegen-0-4-0) (Oct 2026) confirm: FLUX.1 and FLUX.2 Klein are deprecated (hidden behind a setting); supported are SDXL, Qwen Image Edit, Qwen Image 2.1 (+Turbo), MOSS Image, FIBO 2.0 Edit. That reflects its 3D-texture projection use, not painting quality. And Qwen 2.1's licence matters for us, not for a texturing add-on.

## Recommendation
- Primary: Qwen-Image 20B (Apache 2.0) with InstantX Union or DiffSynth depth patch, plus the Ghiblioror LoRA, fp8 + Lightning 8-step LoRA. Reasons: current, commercial-safe, native ComfyUI, strong layout and prompt following, so the "loosen when prompted" lever should work. Risks: the one Ghibli LoRA is a single-author v1; speed on 24 GB is tight; its control strength behaviour is unverified for painted backgrounds.
- Fallback: Z-Image Turbo + Fun Union 2.1 + Ghibli LoRA (or train our own). Cheap and quick; weaker unknown on fine layout fidelity.
- Keep FLUX.1 as the control group, since it already works.
- Unverified: actual quality of any candidate on our blockouts; Qwen-Image 20B Apache status was read from the ComfyUI page, confirm on the model card before committing; FLUX.1 dev output terms; SDXL details; whether anything newer than these (e.g. Z-Image base, FLUX.2 Klein variants) beats them for painting.

## Cheapest first test (not run)
A/B/C on one Market Square blockout (exact depth + edges), same prompt and seed, 4 images each at 1344x768: FLUX.1 (current), Qwen-Image 20B fp8 + Lightning, Z-Image Turbo. Sweep control strength 1.0 / 0.6 and end-percent 1.0 / 0.5. About 12 images per model, ~36 total, so roughly 20-30 min of 4090 time plus model downloads (~30 GB new: Qwen fp8 + encoder + control, ~12 GB Z-Image). At typical RunPod 4090 rates that is about 1-2 USD (rate not checked). Judge by contact sheet: layout fidelity, Ghibli look, loosening when prompted, consistency across two scenes. Needs the user's go-ahead for any pod, under the watchdog.
