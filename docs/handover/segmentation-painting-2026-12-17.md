# Handover: segmentation and painting tests (2026-12-17)

For the next agent (another account). Sonnet at high effort is enough. Start no pod without costing it first; cap is $0.50 a job. Do not merge PR 200 or 207 until the user says so.

## PRs
- **PR 200** (branch `claude/project-thread-bfzyv3`, docs and tools only, not merged): the segmentation survey `docs/plans/segmentation-survey-2026-12-17.md`, scripts in `tools/segment/bench/` (bench, dump_sam3, filter_masks, floor tests, walkable.py, mk_ext.py, mk_ext2.py, roadstep.py, LoRA bake-off scripts), and the recipe section "Roads, edges and camera" in `docs/recipes/painting-from-blockout.md`. Queue entries `wick-market-square-noon`, `wick-old-willow-noon`, `wick-toads-gate-noon` already carry the SAM floor walk area as `walk` (old road-only area kept as `walkRoad`).
- **PR 207** (branch `claude/segmentation-old-willow-repaint`, stacked on 200, so it holds 200's commits until 200 merges): `mk_willow.py` (big lumpy willow blockout), `willow_paint.py` (8-variant run), `mk_ext3.py` (25 cm extended blockouts for Market Square and Toads' Gate), `sweep_paint.py` (seed and strength sweep), a survey section for each, recipe lines. Merge 200 first, then 207.

## Findings so far (details and numbers in the survey doc)
- **Masks:** SAM 3 text prompts at confidence 0.3 find 39 of 41 painted props after `filter_masks.py` (default 0.5 finds 34). Names of every blockout object kind go in the prompts. Precision (walls and rocks also masking paths) is handled by dropping masks inside the road and walk area.
- **Floor:** SAM floor (ground, grass, path, paving at 0.3) has precision 0.93 to 0.99 against the blockout floor, recall 0.41 to 0.72 (understated by blockout drift). It sees visible floor only, so `walkable.py` adds ground behind objects and subtracts footprints. First cut looks sensible by eye on the three noon scenes; no number against a hand-marked answer yet (job 4).
- **Roads:** keep them raised, 25 cm with 5 cm kerbs (50 cm and 10 before; 15 cm lost Old Willow's layout). Flat roads with depth alone lose spokes. Run roads and kerbs to 120 m, make the ground 3 to 8 times bigger, outer plane flush but 1 cm lower (coplanar tops z-fight), so no blockout edge or road end shows.
- **Edges:** guide end at 0.6 removes faint box outlines. An edge guide of 0.3 keeps far roads but makes colour dull and blockout-like; it is no longer needed once the landmark is in the blockout (Old Willow).
- **Camera:** angle words ("High-angle wide shot looking down from above, three-quarter overhead view"; Toads' Gate "close shot at slightly raised eye level") keep the high camera on depth-only paintings.
- **Old Willow:** a big lumpy willow built in the blockout (forked knobbly trunk, six uneven jag crown lumps, 16 hanging frond cylinders, gap on the camera side) paints as a real weeping willow on every seed and setting. Stacked cylinders paint as concrete.
- **LoRA and seeds:** Ghibli-Art 1.0 and the stack (Ghibli-Art 0.6 + Ghibsky 0.6) are the two keepers; InstantX and no LoRA look like the blockout. Seeds 101, 202, 303 on three scenes: seed luck beats LoRA choice. Seed 101 was lucky on Market Square and Toads' Gate; seeds 202 and 303 gave asphalt roads, a lost gate or plank cottages, for art and stack alike. Stack against art is a wash on structure. Strength 0.45 to 0.8 makes no real difference (keep 0.6). Rule: paint 3 seeds per scene and pick in the review queue. The user likes the stack's look.
- Pictures and numbers: project files `segmentation-bench/` (`willow-repaint/`, `seed-sweep/`, `lora-bench/`, `road-test/`, `paintings/`). Memory notes `/channel_private/segmentation-bench.md` and `/channel_private/segmentation-willow-repaint.md`.

## Open jobs
### Job 4: check floor masks against one hand-marked scene (CPU, free)
Needs the user (or the walk-area tool) to mark one scene's walkable floor by hand, ideally Market Square or Toads' Gate (Old Willow's floor share is low, 32 %). Steps: take the hand-drawn `walk` polygon from the queue entry, rasterise it at 1344x768, run `tools/segment/bench/walkable.py` for the same painting, report IoU, precision and recall of walkable and of floor alone. SAM 3 runs free on CPU (about 25 s a noun, `dump_sam3.py`). No pod needed. Ask the user which scene to mark.

### Job 5: extended blockouts and angle prompts on the other Wickwater scenes
Eight scenes (organ_courtyard, hall_square, lantern_avenue, stair_alley, reed_row_crossing, dumpling_stand, treaty_stone; market_square, old_willow and toads_gate are done). Steps:
1. Board JSON: project files `map-board/wickwater/board-wickwater-2026-12-16.json`. `cd tools/blockout/paint_test && NODE_PATH=$(npm root -g) node specgen.js <board.json> "Wickwater" wick_specs.json`.
2. Extend each scene like `mk_ext3.py` (roads and kerbs to 120 m, ground x3 to x8, outer y -0.01, roads 25 cm / kerbs 5 cm). Check by eye that no road end or rim shows; Old Willow lost its high camera at x8 and kept it at x3, so use x3 for scenes whose camera looks over a rim.
3. Render: Godot 4.7.2 from the godot-builds GitHub release (`docs/recipes/godot.md`, "cloud threads can get Godot"), `--import` once on a repo copy, then `xvfb-run -a ... --rendering-driver opengl3 --path . -s res://tools/blockout/render.gd -- spec.json outdir --size 1344x768`, then `python3 tools/blockout/edges.py outdir/<specid>` (about 20 s a scene).
4. Prompts: name every object kind from the blockout, angle words, "the roads run out of the picture", midday tail (see `sweep_paint.py`; no lantern or glow words).
5. Paint 3 seeds (101, 202, 303) with the stack (0.6/0.6) via `sweep_paint.py` pattern: depth 0.7, end 0.6, no edge guide.
6. Pick per scene in the review queue; reroll if a road or the layout is missing.
Cost: 45 s a painting (75 s for busy hubs) on an RTX PRO 4000 Blackwell at $0.57/hr. 7 scenes x 3 seeds = 21 paintings is about 20 minutes, **about $0.25 with startup, $0.30 with margin**. Check `desiredStatus` after stopping.

## RunPod
- Balance **$1.93** (2026-12-17 14:15 UTC), spend per hour 0.013 (the volume). **No pod is running** (checked after the last stop; confirm again with the GraphQL query below). The network volume `y6wxmb1fil` (EU-RO-1, 100 GB) holds ComfyUI, models and both LoRAs (`Ghibli-Art.safetensors`, `ghibsky_v2.safetensors`).
- Auth is injected by the proxy for `api.runpod.io` and `*.proxy.runpod.net`; send any User-Agent except Python's default (e.g. `-A pip`).
- Launch (one create only, never loop; keep the response whole before parsing):
  `POST https://api.runpod.io/v2/pods` with `{"name":"pip-x","image":"runpod/comfyui:3.0.0-comfyuiv0.45.0-cuda13.2","gpu":{"id":"NVIDIA RTX PRO 4000 Blackwell","count":1},"disk":50,"ports":["8188/http","8888/http"],"env":{"COMFYUI_PASSWORD":"{{ RUNPOD_SECRET_comfyui_password }}","JUPYTER_PASSWORD":"{{ RUNPOD_SECRET_comfyui_password }}"},"mounts":{"network":[{"volumeId":"y6wxmb1fil","path":"/workspace"}]},"dataCenterIds":["EU-RO-1"]}`. Ready in about 90 s: poll `https://<id>-8188.proxy.runpod.net/system_stats` until 200. First painting about 140 s (model load).
- Paint: `POD_URL=https://<id>-8188.proxy.runpod.net python3 tools/segment/bench/sweep_paint.py <renders_dir> <out_dir>` (edit the SCENE, DONE and JOBS lists for new scenes).
- **Stop:** `POST /v2/pods/<id>/action {"action":"stop"}`, then `POST /graphql {"query":"{ myself { clientBalance currentSpendPerHr pods { id desiredStatus } } }"}` and confirm none is not EXITED. The watchdog also stops an idle pod after 20 minutes. Kill switch: `python3 tools/runpod/killswitch.py stop --force` (`docs/recipes/runpod-killswitch.md`).

## Gotchas
- **Background scripts die with the session.** The paint script was killed by a session restart mid-run and the pod billed about 12 extra minutes unnoticed, and left a 0-byte PNG (`market_square_s45_s202`, not repainted). Always check file sizes and `desiredStatus` after a restart; scripts skip finished PNGs, so rerun fills gaps.
- Coplanar tops (ground and outer plane flush) z-fight and put stripes in colour and edges; drop the outer plane 1 cm.
- Scratch paths: older scripts in `tools/segment/bench/` still name `/home/user/rt`; the pipeline used here lives in `/home/user/w` and is rebuilt from the repo as in job 5 steps 1 to 3. `stage_lora.py` needs a `roadlib` module that was never saved; `willow_paint.py` and `sweep_paint.py` are standalone.
- A cloud container has no Depth Anything or CLIP weights (Hugging Face is blocked), so seed and LoRA results are judged by eye; the metrics of the LoRA bake-off ran elsewhere.
- Say "the user" in commits, PRs and branch names; the repo rules are in `CLAUDE.md` and `docs/planning.md`. Board work (Linear) was not touched in this thread.
