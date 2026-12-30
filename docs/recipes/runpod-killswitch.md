# Recipe: RunPod kill switch and watchdog

> **2026-12-30: the network volume `pip-ff7-comfy` is deleted** and the user is leaving RunPod. Its paintings, input pictures and 3D outputs are in project files `runpod-export-2026-12-30/` (zips plus `manifest.json`). Models were not copied; all were public downloads. What follows about the volume is history.

So a pod never sits billing with nobody using it. Three parts: stopping is safe, a watchdog on the pod stops it by itself, and a kill switch any cloud thread can run. How pods are made and driven is in `comfyui.md`.

## Stopping is safe
Everything that matters lives on the network volume `pip-ff7-comfy` (80 GB, EU-RO-1), mounted at `/workspace`: ComfyUI itself (`/workspace/runpod-slim/ComfyUI`), its venv, every model, custom node and setting, and `output/` with all the paintings. Checked 2026-12-10 through ComfyUI's `/internal/folder_paths`. A stop, or even a terminate, keeps the volume.

RunPod's warning that data will be lost means the container disk: system packages, pip's cache and the Hugging Face cache in `/root/.cache`. Losing those costs a few minutes of re-download at most, never work. So the Stop button in the RunPod console or app is always safe to press. The only thing it can cost is a job that was mid-run; the paint scripts skip finished PNGs, so a rerun on a new pod fills the gap.

What still bills when nothing runs: the network volume's storage, about $5.60 a month (80 GB at $0.07/GB). Stopped pods with no volume disk of their own bill nothing.

## The watchdog (on the pod)
`tools/runpod/pip_watchdog/` is a ComfyUI custom node that adds no nodes. On load it starts `watchdog.py` as its own process, which every minute counts the pod as busy if ComfyUI has a job running or queued, ComfyUI-Manager is installing, or the GPU is over 20%. It stops the pod through RunPod's API (the pod-scoped `RUNPOD_API_KEY` RunPod puts in every pod) when:
- nothing has been busy for **20 minutes**, or ComfyUI is down for that long, or
- the pod has been up **8 hours** (about $7), whatever it's doing.

It lives on the volume, so every pod that mounts the volume runs it, however the pod was started. Status: `GET https://<podId>-8188.proxy.runpod.net/pip/watchdog`; log: ComfyUI's `output/pip/watchdog.log` (open with `/view?filename=watchdog.log&subfolder=pip&type=output`).

Settings live in `/workspace/runpod-slim/pip_watchdog.json` and are reread every minute: `idle_min`, `max_hours`, `enabled`, `hold_until` (Unix time; no idle stop before it, the hours cap still applies). Set them with `killswitch.py set <podId> idle_min=30 max_hours=10 hold=60` (hold is in minutes). A thread that expects a long quiet spell it wants to keep the pod through (waiting on the user, a Blender render) sets a hold; otherwise let it stop, since a fresh pod is up in about a minute.

## Installing it (once per volume)
The watchdog has to be copied onto the volume once, through the pod's JupyterLab, so the create body in `comfyui.md` opens port 8888 with `JUPYTER_PASSWORD` set to the ComfyUI password secret (the proxy's network secret sends it as `Authorization: Bearer`, which JupyterLab accepts).

Then `python3 tools/runpod/killswitch.py install <podId> --reboot` (the reboot restarts ComfyUI so it loads the node, and refuses while a job is running), and `status` should show the watchdog running. `set` needs that port too. To update the watchdog, run `install` again.

## The kill switch (from any cloud thread)
`python3 tools/runpod/killswitch.py status` shows the balance, spend per hour, every running pod's uptime, cost so far, queue and watchdog. `stop` stops every running pod that's idle and skips busy ones; `stop --force` stops every running pod regardless. That's what to run when the user says "kill RunPod". Before forcing a stop on a pod another thread is using, tell that thread.

## The volume manifest (THE-155)
Every `killswitch.py stop` first lists the volume through the pod's Jupyter and writes `docs/backups/runpod-volume-manifest.json`: file names, sizes and dates (no hashes: Jupyter doesn't give them and hashing 23 GB isn't worth it; name plus size is enough to re-download). It skips code and output folders (`custom_nodes`, `output`, `input`, `temp`, `out`, `user`, caches), takes about a minute with eight requests at a time, and never blocks the stop if it fails. `killswitch.py manifest <pod>` writes it on demand. Commit it after a stop (docs only, merge at once). First one, 18 Dec 2026: 1,300 files, 23.1 GB.
The watchdog stops pods on its own without the repo, so from its next install (`install <pod> --reboot`) it also saves the same list to `/workspace/runpod-slim/volume_manifest.json` just before it stops; `manifest <pod>` falls back to that file when Jupyter can't be listed. The pod running today has the older watchdog until it is reinstalled (needs a pod, so not done just for this).

## Gotchas
- **`rest.runpod.io` is blocked from cloud threads**; use `api.runpod.io` (`/graphql` and `/v2/pods`), which carries the network secret. The pod itself can reach either.
- **A restarted session kills its paint script, not the pod** (2026-12-17): the pod billed 12 more minutes with nothing running, and left a 0-byte PNG. After any restart, check the pod first, then for empty files.
- **Read the whole answer to a create call** (2026-12-17): one was cut short before it was parsed with `json.loads`, looked like a failure, and the retry made a second pod. Parse the full response, then print what you need.
