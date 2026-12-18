# Recipe: strip signatures, sign lettering and people from painted screens

FLUX.1-dev + the Ghibli LoRA paints a signature in a bottom corner now and then (a "© 2017 …" line), letters signs with fake glyphs, and adds small people even when the prompt says none (`comfyui.md`, gotcha 11). `tools/strip/` removes all three after painting, automatically, and keeps the sign positions so Godot can letter them with the real words. Written 2026-12-18 (THE-161 follow-up, the user's three asks of that morning).

## The method
1. **Detect on the pod** (`tools/strip/pod_detect.py`, about 10 s a painting on the RunPod ComfyUI pod): SAM 3 text prompts, `person` and `animal` for people and creatures, `sign` for signs, as one graph per painting (one loader, one segmentation node per prompt). Writes `<name>.sam.npz`.
2. **Fill locally on CPU** (`tools/strip/strip.py`, about 6 s a painting, no GPU, no pod):
   - signatures: RapidOCR (`pip install rapidocr-onnxruntime`, models ship in the wheel) on the bottom 20 % of each side at 2x. A text line with score 0.5 or more there is a signature; its box plus a few pixels goes to the fill. Found both known signatures (score 0.86) and nothing else in 79 paintings.
   - people and creatures: the SAM components of 25 px up to 1.2 % of the picture, grown by 6 px. Bigger ones are flagged, not touched (they were props).
   - sign faces: each sign component is filled flat with its own median colour, so the sign stays and its face is blank. The quad (min-area rectangle) goes to `<name>.signs.json` for Godot. This is a flat fill, not LaMa, because lettering is the point: the face should be clean paper for the engine to write on.
   - one LaMa fill (`big-lama` TorchScript, `tools/strip/lama.py`, CPU, `pip install torch` from PyPI, weights from `github.com/Sanster/models/releases/download/add_big_lama/big-lama.pt`, 200 MB, not in git) over signatures plus people. Then the corner OCR runs again and flags any text left.
3. **Letter the signs in Godot** with `scripts/sign_labels.gd` (`SignLabels`): point `signs_json` at the screen's `<name>.signs.json` (copy it next to the screen's assets), fill each sign's `text` (null signs are skipped; the words come from the scene spec, not from the painting), and it sets a Label per sign, rotated and scaled to the quad, dark or light by the face colour. The quads are in the painting's pixels (1344x768), `shown_size` maps them to the screen (1920x1080).

Verify with `tools/strip/sheet.py` (before | after) and `tools/strip/diffsheet.py` (after, changed pixels outlined in red), downscaled.

## Order in the painter workflow
paint → `pod_detect.py` (same pod, before stopping it) → `strip.py` → use the cleaned PNG for occlusion and the screen. Run it before SAM/depth for occlusion so people never become occluder shapes.

## Keeping them out in the first place (2026-12-18 test, `tools/strip/guard_test.py`)
FLUX.1-dev has no real negative prompt (guidance is distilled, `cfg` 1 ignores it). Four ext4 scenes, seed 101, three ways:
- **base**: the painter's recipe. People in 1 of 4 scenes (196 px).
- **words**: plus ", empty street with no people, no signature, no watermark, no lettering, no writing". Looks the same as base, people 0. Harmless; too few cases to call it proven.
- **true CFG** (cfg 2.5 with a negative prompt of signature, text, people ...): about twice the time, **changed the look** (more saturated, harder contrast, different composition) and the one scene with people got a bigger figure (2313 px). Not worth it.
Conclusion: cheap wording as a nudge, the strip step as the guarantee. Base rates on the 72 Wickwater paintings: signatures 2, people in about a quarter of scenes, hallucinated sign lettering in a handful (numbers in the THE-161 baton and the thread report).

## Gotchas
- **SAM 3 prompt noise**: `banner` also fires on laundry and bunting, `sign` on windows and doors, and `person` on signs. Count a component only if it is mostly one class, and look at a crop sheet before trusting a new prompt.
- **ComfyUI skips cached SaveImage nodes**, so a rerun of the same graph returns fewer images than prompts, and a positional list of results shifts (this swapped the people and sign masks in the first pass). Map results to prompts by filename and give each run a fresh `filename_prefix` (`pod_detect.py` does).
- **`torch.jit.load` is gone in torch 2.16**: import `load` from `torch.jit._serialization` (`lama.py` does).
- Pod spend: boot and first SAM load cost about 0.10 USD before the first painting; 10 s a painting after. Stop the pod when the batch ends (`killswitch.py stop --force`).
