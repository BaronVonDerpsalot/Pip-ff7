# Handover answers from the other side, 2026-12-17

The other account's answers to the handover questions, filed here so both accounts see them. Sections 1 to 9 are the original text, kept as written; each carries a **Checked** note where the repo could answer (2026-12-17, against `origin/main` 81543ca and the open PR branches). What still has no answer is collected under "Open questions" at the end. Nothing here is status; the board is.

## What the repo says about the open PRs (checked)
- **PRs 200, 207, 229 and 232 are all open, none merged.** tools/segment/bench/ is not on main.
- **They are stacked.** PR 200 (`claude/project-thread-bfzyv3`) is an ancestor of PR 207 (`claude/segmentation-old-willow-repaint`), which is an ancestor of PR 229 (`claude/project-thread-0egjua`). So **PR 229's branch holds the whole tools/segment/bench/ set** (95 files across `tools/segment`, `tools/runpod`, `tools/blockout` and `tools/map_board/walk_from_sam`; 200 and 207 add nothing that 229 lacks). Merging 229 alone brings all three.
- **PR 232** (`claude/project-thread-0fg94y`) is separate and adds only docs/recipes/runpod-models.md (unmerged) and tools/runpod/workflows/flux_ghibli_stack_depth_api.json (unmerged) (the ComfyUI API graph of the settled stack).
- **PR 179** (merged 2026-12-17) is on main: `tools/blockout/paint_test/`.
- **PR 209** (merged 2026-12-17 19:13 UTC) is on main.
- **Complete set?** 229 plus 232 hold every script committed to GitHub. Scripts that were never committed (for example the `/home/user/rt` scratch folder, section 1) are not recoverable from the repo. Still open: whether any scratch script outside `/home/user/rt` was also left out.

## 1. Walkable floor
- Script: `walkable.py` in tools/segment/bench/ (PR 200 area; UNVERIFIED which PR it landed in, and the scratch copy in /home/user/rt was not kept). Method: SAM 3 text prompts ground, grass, path, paving give the visible floor. Then add a band behind objects and subtract object footprints.
- Earlier floor test on 3 noon paintings (Market Square, Old Willow, Toads' Gate) vs blockout ground: precision 0.93-0.99, recall 0.41-0.72. Recall is understated because blockouts drift off the paintings. There is no numeric truth, so "good" was judged by eye ("looks sensible").
- Walk-area polygon tool in the map board (PRs 183-189): 10 midday queue entries carry a SAM-road walk area. Confident: Hall Square, Market Square.
- NOT proven on the seven Wickwater scenes. Failures known: SAM "path" missed Toads' Gate's painted path. The Pip-height zone rule failed with the SAM road as the walk area (25/41), because that area is visible ground only.
- Open: a hand-marked floor on one scene (job 4) for a real number, and no-go kinds.

**Checked:** `walkable.py` is at tools/segment/bench/walkable.py (unmerged) (60 lines). It first appears in PR 200 and is carried by PRs 207 and 229. It is not on main. Its siblings `floor_test.py`, `floor_test_noon.py`, `floor_score.py`, `floor_lora.py` and `gt.json` came in with it. PRs 183 and 189 are merged (map board queue list; hide-Pip filter, blockout toggle, reject and repaint reasons). The walk-from-SAM readme is `tools/map_board/walk_from_sam/README.md` (also in PR 200 and after).

## 2. Queue assets
- 43 entries, all pending. The backup holds hashes only. The images and 114 masks live in the artifact asset store. I did not export them (UNVERIFIED that a bulk export is possible).
- Regenerate path: the PR 179 paint-test pipeline (10 Wickwater scenes, 30 entries, about $0.50), then re-mask with filter_masks.py (PR 200). Many paintings are already in project files (segmentation-bench/, map-board/wickwater/).

**Checked:** the paint-test pipeline is on main in `tools/blockout/paint_test/` (README there, plus `build_queue.py`, `build_queue_noon.py`, `render_all.sh`, `run_checks.py`); the recipe is `docs/recipes/painting-from-blockout.md`, "Paint test on ten Wickwater scenes". `filter_masks.py` is at tools/segment/bench/filter_masks.py (unmerged) (PRs 200, 207, 229, not main). Whether a bulk export from the artifact asset store is possible is still open.

## 3 and 4. overworld/main and live edits
- I know overworld/main did not exist at backup time (the check found none), so there is nothing to add. UNVERIFIED for anything newer, and I can't tell whether the board changed since the backup. Needs a thread to re-export: db_list board and queue, boardstore.py join.

**Checked:** nothing in the repo answers this (the board data lives in the artifact store, not git). `docs/handover/overworld-board-2026-12-17.md` and `docs/recipes/overworld-json.md` describe the overworld format and view added by PR 209, which is merged. Still open: a fresh re-export of board and queue.

## 5. Scripts
- Complete set UNVERIFIED. PR 229 is not in my notes. Needs a thread to compare the scratch folders with the repo. Known unkept: /home/user/rt scratch scripts from the road tests.

**Checked:** see "What the repo says about the open PRs" above. PR 229 is the superset of 200 and 207; PR 232 adds the workflow JSON. The scratch-folder comparison is still open.

## 6. Models and LoRAs
- Settled stack: FLUX with Ghibli-Art 0.6 plus Ghibsky 0.6, depth control strength 0.7 ending at 0.6. The user chose the stack. Strength 0.45-0.8 made no real difference.
- Sources and versions, Union Pro depth, and whether Qwen or Z-Image Ghibli LoRAs were tried: not in my notes (UNVERIFIED).

**Checked (PR 232's docs/recipes/runpod-models.md (unmerged), from a read of the volume on 2026-12-17):** painter `flux1-dev-fp8.safetensors`, ControlNet `flux-union-pro-2.safetensors` (Shakker Union Pro 2.0), VAE `ae.safetensors`. LoRAs on the volume: `Ghibli-Art.safetensors` (strangerzonehf), `ghibsky_v2.safetensors`, `ghibli_style_instantx.safetensors`, `gh1bli-style.safetensors`. The Qwen and Z-Image Ghibli LoRAs are **not** on the volume, and the base-model bake-off notes say Qwen-Image and Z-Image were not run beyond a FLUX vs Qwen comparison (`docs/recipes/blockout.md`, "Base-model bake-off"). Exact download URLs and file hashes are not recorded anywhere: open.

## 7. Pod volume
- No pod is running and the RunPod balance is about $1.90. I don't know what is left on the volume. Check before deleting anything.

**Checked:** PR 232 inventories the volume `pip-ff7-comfy` (EU-RO-1, 100 GB): models above, custom nodes (comfyui-segment-anything-2, ComfyUI-TBG-SAM3, ComfyUI-DepthAnythingV2, ComfyUI-KJNodes, ComfyUI-RunpodDirect, Civicomfy, `pip_watchdog`) and outputs under `output/pip/` (`ext4`, `sweep`, `willow`, `lorabench`, `roadtest`, `wick`, `bulk`). 75 paintings and four contact sheets were copied to project files `runpod-pull-2026-12-17/`. The balance figure is the other side's and was not re-checked.

## 8. Decisions possibly not in DECISIONS.md or Linear
- Paint 3 seeds per scene and pick. Keep strength 0.6. Roads 25 cm with kerbs 5 cm. Keep Ghibli-Art 0.6 plus Ghibsky 0.6. Wickwater jade roofs with red trim. Light journey per region. Merge PR 209 (done).

**Checked against `docs/DECISIONS.md`:**
- Wickwater jade roofs with red trim: already logged (2026-12-17).
- Light journey per region: already logged (2026-12-17).
- Merge PR 209: done; the merge is on main.
- Paint 3 seeds per scene and pick: not logged; appended to DECISIONS in this PR.
- Ghibli-Art 0.6 plus Ghibsky 0.6 with depth 0.7 ending 0.6: not logged (the last logged style line, 2026-12-08, says Ghibli Art at strength 1.0); appended in this PR.
- "Keep strength 0.6": ambiguous (LoRA strength, which the stack line covers, or control strength, which is 0.7) and not clearly stated by the user. Left open.
- Roads 25 cm with kerbs 5 cm: written up as a recipe setting in `painting-from-blockout.md` (PRs 200 and later), but no user statement is on record. Left open.

## 9. Gotchas
- Seed luck beats LoRA choice. Seed 101 was lucky. Seeds 202 and 303 gave asphalt roads, lost gates and plank cottages. Old Willow holds on every seed.
- Depth only, ending at 0.6. Flat roads lose the layout. 15 cm roads lost Old Willow's layout. Edge guide 0.3 gave a dull bush.
- House words in the prompt turn hedge blocks into houses.
- Coplanar tops z-fight, so drop the outer plane by 1 cm.
- A session restart killed the paint script and the pod kept billing about 12 minutes. A 0-byte PNG was left, so check file sizes.
- Never truncate a pod create response before json.loads, because that made a duplicate pod.
- Blockout edge cause: roads poke past the ground ellipse. The fix test (roads 120 m, ground x8) lost Old Willow's high camera.

**Checked:** seed luck, depth only ending at 0.6, flat roads and 15 cm roads, and the edge guide are already in `painting-from-blockout.md` in PRs 200 to 229 (not on main). Because those PRs are unmerged, this PR adds the main-branch gotchas that no recipe has: house words, coplanar tops, the restart and 0-byte PNG, the truncated create response, and the blockout edge cause. They went to `painting-from-blockout.md`, `blockout.md` and `comfyui.md`.

## Open questions (still unverified)
1. Whether a bulk export of the 43 queue entries' images and 114 masks from the artifact asset store is possible (section 2).
2. Whether the board or queue changed since the backup, and a fresh `db_list` plus `boardstore.py` join export (sections 3 and 4).
3. Whether any uncommitted scratch scripts exist beyond `/home/user/rt` (section 5).
4. Download sources and file hashes for the LoRAs and the Union Pro depth ControlNet (section 6).
5. What "keep strength 0.6" refers to, and whether the user stated it (section 8).
6. Whether roads 25 cm with 5 cm kerbs was the user's call or the painting thread's (section 8).
7. The $1.90 RunPod balance and whether anything on the volume can be deleted (section 7).
8. A hand-marked floor on one scene for a real walkable-floor number, and no-go kinds (section 1).
9. Merge order and conflicts: PRs 200, 207, 229 and 232 all touch `comfyui.md` or `painting-from-blockout.md`, so the second to merge may need a small conflict fix.
