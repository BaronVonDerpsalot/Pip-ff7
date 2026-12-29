# Onboarding: what any Claude needs that isn't in the other docs

Written 2026-12-11 so a second Claude, a collaborator or any new agent starts level with whoever came before. It holds working notes and pointers, not decisions. Where it disagrees with `CLAUDE.md`, `docs/planning.md`, `docs/BRIEF.md` or `docs/DECISIONS.md`, they win. Facts here can go stale: check the recipe it points to before relying on one. Status lives on the board, never here.

**No secrets are written here, only their names.** Values travel through each account's own environment settings, never the repo.

## Where things are
- The user works from one machine, the Spectre (DESKTOP-SS3FGNQ, Windows). "The PC" and "the laptop" are the same thing.
- Repo on the PC: `Pip FF7\Pip-ff7\` under the user's `Projects\Personal Projects` folder. Beside it, outside git: `kept-assets\` (originals, Pip's Blender rig, music, voice takes), `builds\`, `preprocessing\` (including `_inbox`, where the dedicated Pip Chrome profile saves downloads) and `segment-env\`. Details are in the recipe that names each (`recipes/delivery.md`, `recipes/music.md`, `recipes/pip-blender.md`).
- Two clones on the PC, sharing nothing: `Pip-ff7\` is for playing (the user's, and what the `.bat` files open); `Pip-ff7-claude\`, beside it, is for Claude to work in. Claude sessions start in `Pip-ff7-claude\` and leave `Pip-ff7\` alone unless the user asks.
- Status board: Linear, workspace ThePipster, team THE (https://linear.app/thepipster/team/THE/all), through the Linear connector. Check it (`list_issues`) before adding an issue. Asana "Pip FF7" is a read-only archive of M0 to M7. How-to: `recipes/board-and-tools.md`.
- Christine only ever sees finished things.

## Where threads run
- When the user is at the PC (assume so unless he says otherwise or the device is offline), Pip game threads run there via Remote Control. **Start the session in the `Pip-ff7-claude` repo subfolder, not the parent `Pip FF7`**: in the parent, Ziva only exposes `start_godot`. The repo folder may need adding under Desktop > Settings > Claude Code > Remote Control. The rule for when to use the PC or the cloud is in `docs/coordinating.md`, "Where work runs".
- Cloud environment settings (network hosts, secrets) can't be edited from the mobile app. Do that with him on the laptop.

## Seeing the game from the cloud
Cloud threads can run Godot headless and take real screenshots; the game runs Forward+, which the cloud can do in software (`recipes/renderer.md`). Method is in `recipes/godot.md` ("cloud threads can get Godot from GitHub"). In short:
1. Download `Godot_v4.7.2-stable_linux.x86_64.zip` from the `godotengine/godot-builds` GitHub release (downloads.godotengine.org is blocked).
2. Copy the repo to `/tmp` without `.git`, run `--import`, then run a throwaway probe scene.
3. Screenshots: `xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-method forward_plus --rendering-driver vulkan -s probe.gd` (lavapipe: `recipes/godot.md`; MSAA off), then save `root.get_texture().get_image()` as a PNG. The dummy renderer prints harmless `pip_shadow` shader errors.
- Hugging Face is blocked from the cloud. LaMa works: `pip install torch` from PyPI plus `big-lama` from GitHub (~6 GB).

## CI, builds and delivery
- GitHub Actions run tests on every push and build Web and Windows on game pushes to main, report-only (`recipes/ci.md`). Cloud threads can't download the artifacts because `blob.core.windows.net` is blocked unless the user allows it; they run `tools/build/build.sh` instead.
- Playable builds reach the user as a link that opens on his phone, never a big zip (`recipes/delivery.md`).

## Board and git, short version
`CLAUDE.md` has the rules; the bits people forget:
- Set an issue In Progress and comment `Claimed — <agent>` before starting it. Owner is a label (User, Planning, Code, Cowork, Antigravity), not a title prefix. Put `THE-n` in the branch or PR title, and `Fixes THE-n` in the PR body. Run `/housekeeping` before a milestone's ◆ sign-off; closing that issue waits for the user.
- M7 (the slice) finished on 2026-12-11 with the user playing it start to end on the pad. M8 to M15 now exist as milestones on the board. Check the board before saying what is active.
- Non-high-stakes work goes straight to main after the game imports clean and a probe runs clean. High stakes (Pip's Blender rig, LFS assets, rewriting `DECISIONS.md` or the board, deleting files or branches) wait for his yes. Cloud sessions can't delete remote branches; ask him.
- Every Claude account's PRs merge under the same rules (CLAUDE.md, "Commits"): docs at once, tools on their own test, game work after import and probe. Only Antigravity's and a human collaborator's drafts wait for the user to pass them, in themed batches on a preview branch with a pass/fail/other checklist artifact.
- Start with `/pickup`; leave a baton on every issue you touch (`docs/handover/TEMPLATE.md`); ask another account through a Handoff issue (`docs/planning.md`).
- Cloud clones are shallow (2026-12-17): run `git fetch --unshallow` before merging main, or the merge base is missing and the merge fails or conflicts wrongly.
- To see what another agent is doing, check open PRs (`gh api repos/BaronVonDerpsalot/Pip-ff7/pulls`), not just `git log`.

## Reviews, models and reflect
The rules live in `CLAUDE.md` ("Done means": show pictures) and `docs/planning.md` ("Models and effort", "Reflect"). For reviews, put the items on one standalone artifact page with numbered items and images, so he can talk it through in a voice chat in an ordinary Claude tab. For every PR or item, say what to check and exactly which files or scenes to open and how (for example `git pull`, open `scenes/x.tscn`, press F6). He brings the verdicts back.

## Art pipeline
- Style: FLUX.1-dev with the Ghibli Art LoRA, daylight only. Dawn, dusk and night come from the time-of-day sliders in `screen_fx.gd`. Prompts: `docs/story/screen-prompts.md`; ComfyUI: `recipes/comfyui.md`.
- Occlusion (making Pip hide behind things): Depth Anything V2 plus SAM, via `tools/segment/depth_masks.py` (`recipes/screens-shader-motion.md`, `/occlusion`, `/layering`).
- Animation is done in Google Flow; upscales on MimicPC. Pip comes from the Blender rig, never generated (`CLAUDE.md` has the one exception).
- Pip's idle (blinks every 3-7 s, a breath about every 7 s, weight shifts) is Godot-side and leaves the rig alone; run and creep loops come from the rig.
- Fonts: Alegreya for dialogue and narration, Fredoka for UI (logged).

## RunPod and money
- Hosts and secrets are by name in the checklist below. New pods go on the network volume in EU-RO-1, because stopped pods get stuck on busy hosts.
- Always run pods under the watchdog and kill switch: stops after 20 min idle and a few hours' cap; `tools/runpod/killswitch.py status|stop [--force]`; `recipes/runpod-killswitch.md`. Stopping is always safe, since ComfyUI, models and outputs all live on `/workspace`.
- The balance is nearly gone (about $2.67 on 2026-12-11). The user has said he won't top up ("if it dies, it dies"). The volume bills about $5.60 a month from the same balance, so expect it to be deleted around 23-24 Dec. Models are public re-downloads, so little is lost, but remind him once.
- The money rule (cost it out first, the watchdog always) is in `CLAUDE.md`, "Money".

## Meshy (3D creatures, props, rigs)
- Use the official Meshy connector on the **new** account only. Never device-login the old account again; it is spent and fully pulled (the user's PC, `../kept-assets/old-project-files-2026-12-29/creature-kit/meshy-account-1`).
- Prices in credits: t2.5 geometry 5, n1 texture 10, rig 5, animate 3. About 300 credits remain.
- The whole Pip 1 crew, props and 17 shared clips landed in PR 86; props were remade in PR 91. Five more props (hat, curly wig, beads, glasses, basket) are queued; resume from `creature-kit/more-props/TODO.md` in the project files. The prop fitting bench is PR 110.
- 4K originals are on the PC in `kept-assets\creatures\originals-4k`. Files over 25 MB move through project files as split halves, then get rejoined.
- Meshy models have no face rigs, so dialogue portraits are painted from stills rendered off the 3D models, not 3D.

## Voice babble
Sims-style character speech. Tools: `tools/voice/build_banks.py`, `scripts/babble.gd`, presets in `assets/voice/presets.json`, phrase recorder `tools/voice/recorder.html`; script in `docs/audio/voice-scripts.md`. It uses a phrase bank (one phrase per file, five tones, plus kept words). Words in `{braces}` play unmangled. Raw takes live in `kept-assets\voice` (a granted device folder). Moods still to record: sad, scared, sly, sleepy, surprised. Christine's nicknames are held for London (canon).

## Music
Filmstro tracks are exported with the user's skill `filmstro-stem-export` into `kept-assets\music\Filmstro\`. Three zips per track: bare name is neutral/low, "(1)" medium, "(2)" full power. Every Gisa zip's WAV is named "Gisa Percussion.wav", so trust the zip name. Renders are layered with `AudioStreamSynchronized`. The keep-the-band-awake minigame is on main (recipe in `recipes/music.md`).

## Antigravity
Plan: `docs/plans/antigravity-offload.md`, rules in `AGENTS.md`. Grunt jobs with a written recipe only, on `antigravity/<issue>` branches, draft PRs only, reviewed like any other drafts.

## In flight on 2026-12-11 (stale quickly; the board is the truth)
- Review page for PRs 86, 109, 110 and the band minigame, awaiting the user's verdicts: https://claude.ai/artifact/XEew34Tz1V8QY4exoNwyAX. PR 110 conflicts with main.
- `docs/story/wide-and-branching.md` (wide, tall and branching screens) is proposed, not decided.
- A stream-bridge repaint card sits in Later.
- The user's Drive has no backup of `kept-assets` (about 1.4 GB, including Pip's Blender rig); a copy to OneDrive or Drive was offered and not yet approved.

## Secrets and access to set up (names and purposes only, no values)
The user moves these through his own account's environment settings.

| Name | What it is for |
|---|---|
| Network host `api.runpod.io` plus its API-key secret | Create, stop and inspect RunPod pods |
| Network host `*.proxy.runpod.net` plus the ComfyUI Bearer secret | Reach ComfyUI on a running pod |
| `comfyui_password` (RunPod-side secret) | ComfyUI login on the pod |
| Network host `github.com` and `raw.githubusercontent.com` style release downloads | Godot Linux zip, big-lama weights |
| Network host `blob.core.windows.net` (optional) | Download CI build artifacts from the cloud |
| Meshy connector (official, new account) | 3D generation, rigging, animation |
| Linear connector (workspace ThePipster) | The status board |
| Linear's GitHub integration (Linear settings, one-off) | PRs and branches show on issues; `Fixes THE-n` closes them |
| Asana connector (optional) | Reading the M0 to M7 archive |
| Claude in Chrome with the dedicated Pip profile | Flow, MimicPC, Filmstro; downloads go to `preprocessing\_inbox` |
| Remote Control folder approval for the `Pip-ff7-claude` repo folder and `kept-assets` | Running Godot and copying files on the PC |
| GitHub access to `BaronVonDerpsalot/Pip-ff7` | Branches, PRs, CI |

## Known gaps in each account's cloud environment (rechecked 2026-12-14)
Both accounts can now reach RunPod from a cloud thread: this account's proxy lists `api.runpod.io` and `*.proxy.runpod.net` and several paint-test pods were started and stopped from it on 2026-12-13 and 2026-12-14. The earlier gap (secrets missing on one account) is closed there. Still unchecked: that the other account's environment holds the same two hosts. Fix if not: Project settings > Cloud environment > gear on Default > Network secrets. Use the table above as the checklist for every account; `recipes/board-and-tools.md`, "Each account needs".
- **Hugging Face and Civitai logins** (2026-12-14): the pod has neither, so gated downloads (FLUX.2 klein 9B, Civitai LoRAs such as Ghiblioror) fail or come back empty. The user can hand over a file or a token; a token is a secret, so it never goes in the repo, the board or notes, and the user is told to revoke it afterwards.
