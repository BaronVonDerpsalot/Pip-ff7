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

## Follow-up answers, 2026-12-17 (22:00 UTC)

The other account's second set of answers, from its chat notes ("unknown" where it has no record). Each item has a **Checked** note where the repo could answer.

1. **Live board state:** unknown. The backup was taken at about 19:13 and the other side knows of no edits after it. Queue verdicts: all 43 entries were pending at backup, so nothing was decided. The user was still testing the mask brush and the walk-area tool, so any later edits would be walk areas or masks on queue entries, which are in the asset store and not in PR 230.
   **Checked:** PR 230 ("Back up the map board data (2026-12-17)", branch `claude/project-thread-95c3q7`) is open and holds docs/backups/map-board-2026-12-17/ (unmerged) (board JSON, board docs, queue JSONL). Not merged.
2. **Volume and asset store:** unknown for the pod volume. No pod runs and the balance is about $1.90, so check the volume before deleting. The asset store holds the 43 entries' paintings, thumbs and 114 masks. Those are not in the repo, but the paintings are largely in project files (segmentation-bench/, map-board/wickwater/, wickwater-paint-test/). **Do not delete the artifact or its asset store (slug 5b381761-6f65-4bee-a078-e9106d7736a2).**
   **Checked:** the volume inventory is in PR 232's runpod-models.md (see section 7).
3. **Open decisions when the other side stopped:** the walk-area method (SAM floor plus behind-object band vs hand-marked), the seed picks (3 seeds per scene, then choose), THE-144 region look test (on hold), the PR 212 stamp card prize and its 11 questions, the battle cards (Firefly, game-over, where fights are staged), and the THE-110 close. No notes on THE-31.
   **Checked:** the battle questions (Firefly as party member, classic game over, overworld fights on a 3D clearing) and the three-seeds rule are logged in DECISIONS (2026-12-17). The walk-area method, the PR 212 questions, THE-144's look test and THE-31 are not answered in the repo and stay open.
4. **First step:** run job 5 (the other Wickwater scenes at 3 seeds each, about $0.35 for 30 paintings), then queue them for review. Biggest risks: seed luck and an unproven walk floor with no numeric truth; second, that threads write the board last-writer-wins, so republishing can clobber edits.
   **Checked:** job 5 has already been run: PR 229 ("Segmentation job 5", open) paints seven more Wickwater scenes at three seeds (`mk_ext4.py`, `ext4_paint.py`), 21 paintings, outputs on the volume under `output/pip/ext4`. What is left is queueing them for review.
5. **Half-done jobs:** the blockout edge fix (`mk_ext.py`: roads 120 m, ground x4, "roads run out of the picture") was a test and is not confirmed in a PR (UNVERIFIED). `walkable.py`, the first cut, was probably the same. The scratch /home/user/rt scripts were not kept. There is also a stray 0-byte PNG from the cut-off seed run.
   **Checked:** both are committed, in PR 200 and carried by 207 and 229 (open, not on main). `mk_ext.py` uses ground x8, not x4 (`mk_ext2.py` tries x3, x4 and x5). The survey doc records the outcome: roads to 120 m with ground x8 fixed Market Square and Toads' Gate but lost Old Willow's high camera; ground x3, flush, kept it; for far roads the edge guide at 0.3 brought the diagonal back, at the cost of the big willow (rebuilt in `mk_willow.py`). `mk_ext3.py` and `mk_ext4.py` are the settled variants (roads 25 cm, kerbs 5 cm, roads to 120 m). `walkable.py` is a documented first cut (visible floor plus behind-object band minus footprints), not a finished tool. **No 0-byte PNG is committed** on main or on PR 229's branch; the stray one, if it still exists, is on the pod volume (`output/pip/`) or in a project folder.
6. **File names and sources:** unknown. They are in the recipe or the survey doc. If missing, ask a thread to read them off the pod config.
   **Checked:** file names are in PR 232's runpod-models.md. Sources: Union Pro 2.0 is Shakker-Labs' FLUX.1-dev ControlNet Union Pro 2.0, saved as `flux-union-pro-2.safetensors` (`docs/story/screen-prompts.md`, on main). dl_loras.py in tools/segment/bench/ (PR 200 onwards) names three downloads from Hugging Face: `aleksa-codes/flux-ghibsky-illustration` `lora_v2.safetensors` saved as `ghibsky_v2.safetensors`; `InstantX/FLUX.1-dev-LoRA-Ghibli` `ghibli_style.safetensors` saved as `ghibli_style_instantx.safetensors`; and `ikmalsaid/studio-ghibli-flux-dev-lora` `gh1bli-style.safetensors`. The Ghibli-Art LoRA is "strangerzonehf Ghibli Art" (`docs/story/screen-prompts.md`); its exact Hugging Face repo id and file hash are not recorded anywhere in the repo. The stack with the 0.6 strengths is in `stage_lora.py` ("stack") and the workflow JSON in PR 232. The Qwen and Z-Image Ghibli LoRAs are in project files (the "Ghiblioror" `6.safetensors` and a FLUX.2 klein 9B one, `painting-from-blockout.md`), not on the volume.
7. **What did not work for the walk floor:** the Pip-height zone rule with the SAM road as the walk area (25 of 41); tolerance and grow settings that were too loose flooded whole scenes (mask brush, not the floor); the inpaint repair of "missing" roads redrew the scene; the blockout ground is not a reliable truth because the boxes drift off the paintings. The blockout kind ids don't match the queue object ids.
   **Checked:** consistent with the survey doc's floor section (PR 200 onwards). Nothing else in the repo bears on it.
8. **Linear:** probably done or stale are THE-34 and THE-37 (the other side's predecessor suggested closing them) and THE-110 (to close). THE-13 and THE-89 are tagged autonomous-ok. THE-148 to THE-151 are filed, with THE-148 and THE-150 started. Wrong status: UNVERIFIED, since the other side hasn't read the board.
   **Not changed here.** No Linear status was touched. **Close candidates for the user:** THE-34, THE-37 and THE-110. DECISIONS (2026-12-17) confirms THE-148 and THE-150 were set Todo for the battle build; whether they are now In Progress is a board question.

## Last gaps, 2026-12-17 (22:04 UTC)

The other account's third set of answers ("unknown" where it has no record). No pod was started and nothing was spent for this section.

1. **Repo id, file names and hashes for Ghibli-Art, Ghibsky and Union Pro depth:** unknown to the other side; it can't read the pod. A thread with the pod running could read them, at about $0.10.
   **Checked:** file names and the Hugging Face repos for Ghibsky, InstantX and gh1bli are already recorded (sections 6, and follow-up 6). The Ghibli-Art repo id and all hashes are not in the repo, so reading them off the pod stays the only route (cost as estimated above, not run).
2. **Asset store bulk export:** never tried. The queue dump holds hashes only. Routes to try: the artifact's own download tool (zip), or `read_asset` per asset id. Not tested. Stays open; it needs the board artifact, not the repo.
3. **Seeds and verdicts:** the user never picked seeds on the Wickwater scenes; all 43 queue entries were pending. His words were "paint three seeds per scene" and "choose the stack".
   **Checked:** the two DECISIONS lines appended in this PR cover exactly that (the stack, and three seeds then pick). No seed has been picked, and none is logged as picked.
4. **Working defaults, not user decisions:** strength 0.6 is the other account's working default (0.45 to 0.8 made no difference); it was not said by the user. Ghibli-Art 0.6 plus Ghibsky 0.6 *was* the user's choice, and he said "depth-only it is". Roads 25 cm and kerbs 5 cm come from the other account's road tests (15 cm lost Old Willow); he did not say them.
   **Kept out of DECISIONS on purpose.** They stay recipe settings in `painting-from-blockout.md`. "Depth-only" is already logged (DECISIONS, 2026-12-16, quoting the user).
5. **Pod volume:** unknown. Nothing known on it that the user hasn't seen, since the sheets went to project files. The other side can't say it is safe to delete the older slice bulk run and roadtest folders. The road-test sheets are in project files (segmentation-bench/road-test/). Check there before deleting anything. Deleting needs the user's yes (CLAUDE.md, Commits).
6. **Standing preferences "likely not written down"** (the other side gave no quotes, only paraphrase). Checked against DECISIONS, `planning.md` and CLAUDE.md:
   - Free walking, not limited to walk paths, with no-go kinds still open: **not logged.** Open; needs the user's words.
   - Blockout edges gone from the paintings (roads ending in mid air): **not logged**; the fix itself is in the recipe (follow-up 5). Open.
   - Only Pip occlusion and road count matching the blockout matter, funky looks accepted: **not logged**, except that the 2026-12-16 depth-only line already accepts that road patterns can't carry through. Open.
   - Few big threads: **already a rule** (DECISIONS, 2026-12-14; `planning.md`, "Grouping work").
   - Name a model pick: **already a rule** (`planning.md`, "Models and effort").
   - Live PR review in chat with decision cards rather than the review-pack artifact: **not logged**. `review-pack.md` is still the written process. Open.
   - Quick answers preferred: **not logged** and too loose to log as a rule. Open.
   None of the open items was appended to DECISIONS: they are not clearly stated by the user in anything on record here, and DECISIONS is append-only. Each can be logged with one dated line once the user confirms it in his own words.

## Volume read, 2026-12-17 (22:07 to 22:20 UTC)

The user said yes to RunPod use ("Yes to any runpod stuff you need"). One pod (4090, EU-RO-1, volume `pip-ff7-comfy`) was started for about 12 minutes, used only to read file names, sizes, SHA-256 hashes and folder sizes through JupyterLab's contents API, then stopped. It showed `desiredStatus` EXITED afterwards, and `killswitch.py status` showed no pods running. The balance went from $1.62 to $1.51 (about $0.11). Nothing was deleted, moved or written on the volume.

### Model files (under `/workspace/runpod-slim/ComfyUI/models/`)
| Path | Size | SHA-256 | Source |
|---|---|---|---|
| `checkpoints/flux1-dev-fp8.safetensors` | 17,246,524,772 B | `8e91b68084b53a7fc44ed2a3756d821e355ac1a7b6fe29be760c1db532f3d88a` | Comfy-Org `flux1-dev-fp8` (`recipes/comfyui.md`, "Painting a screen on RunPod") |
| `loras/Ghibli-Art.safetensors` | 613 MB | `df87a6a889c78cd5cc8e6bcb7d90f0996ed18f13eab0c11ce87a01b535169530` | `strangerzonehf/Flux-Ghibli-Art-LoRA` (`tools/screens/flux_repaint.py`) |
| `loras/ghibsky_v2.safetensors` | 172 MB | `6b7a3d6bf24ba01bdc4eda8988f13de91dd94a9af03e15b72e4792c5059ddb84` | `aleksa-codes/flux-ghibsky-illustration`, file `lora_v2.safetensors` (dl_loras.py) |
| `loras/ghibli_style_instantx.safetensors` | 172 MB | `07eba8879bec8717b65cc0e6e487b49d31f1ee597d3d109142fe088bf653f4c7` | `InstantX/FLUX.1-dev-LoRA-Ghibli`, file `ghibli_style.safetensors` (dl_loras.py) |
| `loras/gh1bli-style.safetensors` | 18 MB | `de574799f5d7f049c1869d6e976381e072e511cf4e067c9dbb82288540c1974b` | `ikmalsaid/studio-ghibli-flux-dev-lora` (dl_loras.py) |
| `controlnet/flux-union-pro-2.safetensors` | 4,282 MB | `9d03f63f36206bab2f36aed5cfedc8693c2881397534e9d5f9ae9a0a41362517` | `Shakker-Labs/FLUX.1-dev-ControlNet-Union-Pro-2.0` (`tools/screens/flux_repaint.py`) |
| `vae/ae.safetensors` | 335 MB | `afc8e28272cd15db3919bacdb6918ce9c1ed22e96cb12c4d5ed0fba823529e38` | FLUX VAE (repo not recorded) |
| `sam3/sam3.pt` | 3,450 MB | `9999e2341ceef5e136daa386eecb55cb414446a00ac2b55eb2dfd2f7c3cf8c9e` | ungated mirror `1038lab/sam3` (`recipes/comfyui.md`, Gotchas) |
| `sam2/sam2.1_hiera_large-fp16.safetensors` | 449 MB | `278af5296fcc153aa94645a4981e93fe8b7a936a9fa27dbd71e8c850df6d7038` | repo not recorded |
| `depthanything/depth_anything_v2_vitl_fp16.safetensors` | 671 MB | `f075a9099f94bae54a5bfe21a1423346429309bae40abb85b9935985b1f35a09` | repo not recorded |
| `diffusion_models/flux1-dev-kontext_fp8_scaled.safetensors` | 11,905 MB | `630ba795ec64283b4230ea23cf79406c2c68b7c578229ed139f30043eadb30a2` | repo not recorded |
| `clip_vision/sigclip_vision_patch14_384.safetensors` | 857 MB | `1fee501deabac72f0ed17610307d7131e3e9d1e838d0363aa3c2b97a6e03fb33` | repo not recorded |
| `style_models/flux1-redux-dev.safetensors` | 129 MB | `a1b3bdcb4bdc58ce04874b9ca776d61fc3e914bb6beab41efb63e4e2694dca45` | repo not recorded |

The Ghibli-Art repo id, the one the other side could not name, is `strangerzonehf/Flux-Ghibli-Art-LoRA`: it was already in the repo (`tools/screens/flux_repaint.py`). The hashes are the volume's files, not checked against the Hugging Face pages (Hugging Face is blocked from cloud threads).

### Output folders (`output/pip/`, 3,330 files, about 2,458 MB in all)
Largest first: `bulk` 326 files, 1,116 MB (the Story Room bulk run, 2026-12-09); `shapetest` 250 files, 412 MB; `stills` 61 files, 188 MB; `roadtest` 90 files, 78 MB; `bake` 61 files, 73 MB; `npc` 76 files, 69 MB; `pond4` 61 MB; `lorabench` 60 MB; `sweep` 57 MB; `pond` 51 MB; `ext4` 21 files, 40 MB; `pond2` 26 MB; `drift` 20 MB; `boardwalk` and `stream` 16 MB each; `willow` 14 MB; `portraits` 13 MB; `pilot` 10 MB; `wick` 237 files, 2 MB; about 100 small `comfy_*` folders of 0 to 3 MB each. The slice bulk run is `bulk`; the road tests are `roadtest` (sheets copied to project files `segmentation-bench/road-test/`). **Nothing was deleted.** Deleting any of it still needs the user's yes (CLAUDE.md, Commits).

### Zero-byte PNGs
There are **26 zero-byte PNGs** on the volume, not one: 5 in `bake/` (`qwenL_cl_gap_*`), 2 in `shapetest/` (`flux_ms_a_*`), and 19 in `bulk/` (`h2_sluice_*`, `h2_beached_*`, `h2_drowned_*`, `h2_overview_high_day_01`, `r12_d_fungus_shadow_day_01`). None is in git. The `bulk/` ones are paintings that never finished writing, so a rerun of those ids would fill them (the paint scripts skip finished PNGs; the 0-byte files were deleted later the same day, see Cleanup).

### Cleanup done, 2026-12-17 (23:35 UTC)
The user answered the delete question with "Leave and kill, respectively, please!": leave the old `bulk` and `roadtest` folders alone, and delete the zero-byte PNGs. A second short pod was started, each of the 26 files was re-checked to be 0 bytes immediately before deleting, all 26 were deleted through the contents API, and a re-read confirmed all 26 gone. Nothing else was touched. The pod showed EXITED afterwards; balance $1.47. The `h2_*` and `r12_d_fungus_shadow_day_01` paintings in `bulk/` are missing now, so a rerun of those ids will repaint them (a gap, not damage).

### Method note
`GET /api/contents/<path>?content=0&hash=1&hash_algorithm=sha256` on the pod's JupyterLab (port 8888, root `/workspace`) returns a file's size and SHA-256 with no shell. A terminal websocket was refused (HTTP 400) through the proxy, so no shell was used. The `checkpoints` folder lists as empty through that API even though `flux1-dev-fp8.safetensors` is there; ask for the file path directly.

## Open questions (still unverified)
1. Whether a bulk export of the 43 queue entries' images and 114 masks from the artifact asset store is possible (section 2).
2. Whether the board or queue changed since the backup, and a fresh `db_list` plus `boardstore.py` join export (sections 3 and 4).
3. Whether any uncommitted scratch scripts exist beyond `/home/user/rt` (section 5). The 0-byte PNGs are on the volume (26, listed in the volume read), not in git.
4. Hugging Face repo ids for the FLUX VAE, SAM 2.1, Depth Anything V2, Kontext and Redux files (hashes are recorded in the volume read section; the Ghibli-Art repo id is known).
5. What "keep strength 0.6" refers to, and whether the user stated it (section 8).
6. Whether roads 25 cm with 5 cm kerbs was the user's call or the painting thread's (section 8).
7. The RunPod balance was $1.51 after the volume read (the other side said about $1.90). Whether anything on the volume can be deleted is the user's call; nothing was deleted.
8. A hand-marked floor on one scene for a real walkable-floor number, and no-go kinds (section 1).
9. Merge order and conflicts: PRs 200, 207, 229 and 232 all touch `comfyui.md` or `painting-from-blockout.md`, so the second to merge may need a small conflict fix.
10. The walk-area method (SAM floor plus behind-object band vs hand-marked), the PR 212 stamp-card questions, THE-144's look test and THE-31 (follow-up 3).
11. Close candidates for the user, board untouched: THE-34, THE-37 and THE-110. Current status of THE-13, THE-89 and THE-148 to THE-151 is unverified.
12. **Never delete** the map board artifact or its asset store (slug 5b381761-6f65-4bee-a078-e9106d7736a2): the 43 queue paintings, thumbs and 114 masks live only there.
13. Whether the user wants edge-free blockouts, PR review by decision cards and quick answers logged, and in what words. (Only occlusion and road count, and opening the walk path beyond the roads, are logged now: DECISIONS, 2026-12-17.)
14. ~~Older pod folders~~: the user said to leave `bulk` (1,116 MB) and `roadtest` (78 MB) alone. Closed.
