#!/usr/bin/env python3
"""Pip RunPod watchdog: stops the pod it runs on when it's idle or over budget.

Runs inside the pod as a detached process, started by this folder's
__init__.py when ComfyUI loads it as a custom node. Lives on the network
volume, so every pod that mounts the volume gets it. Standard library only.

Every minute it checks whether the pod is doing anything:
  busy = ComfyUI has a job running or queued, or ComfyUI-Manager is
         downloading/installing, or the GPU is over GPU_BUSY_PCT.
If nothing has been busy for IDLE_MIN minutes, or the pod has been up for
MAX_HOURS, it stops the pod through RunPod's API with the pod-scoped key
RunPod puts in every pod (RUNPOD_API_KEY). A stop keeps /workspace, where
ComfyUI, its models and its outputs all live, so nothing is lost.

Settings: defaults below, overridden by /workspace/runpod-slim/pip_watchdog.json
(read every loop, so a change takes effect within a minute), e.g.
  {"idle_min": 20, "max_hours": 8, "enabled": true, "hold_until": 0}
hold_until is a Unix time: no idle stop before it (the hours cap still applies).

Status: /tmp/pip_watchdog.json (served by ComfyUI at GET /pip/watchdog) and a
log at ComfyUI's output/pip/watchdog.log (readable via /view).
"""
import json
import os
import subprocess
import sys
import time
import urllib.request

DEFAULTS = {
    "enabled": True,
    "idle_min": 20,      # stop after this long with nothing busy
    "max_hours": 8,      # hard cap per pod run, about $7 at $0.89/hr
    "gpu_busy_pct": 20,  # GPU above this counts as busy
    "hold_until": 0,     # Unix time; no idle stop before it
}
CONFIG = os.environ.get("PIP_WATCHDOG_CONFIG", "/workspace/runpod-slim/pip_watchdog.json")
STATUS = os.environ.get("PIP_WATCHDOG_STATUS", "/tmp/pip_watchdog.json")
LOG = os.environ.get("PIP_WATCHDOG_LOG", "/workspace/runpod-slim/ComfyUI/output/pip/watchdog.log")
COMFY_URLS = os.environ.get("PIP_WATCHDOG_COMFY", "http://127.0.0.1:18188,http://127.0.0.1:8188").split(",")
API = os.environ.get("PIP_WATCHDOG_API", "https://api.runpod.io")
TICK = float(os.environ.get("PIP_WATCHDOG_TICK", "60"))
POD = os.environ.get("RUNPOD_POD_ID", "")
KEY = os.environ.get("RUNPOD_API_KEY", "")


def log(msg: str) -> None:
    line = time.strftime("%Y-%m-%d %H:%M:%S UTC ", time.gmtime()) + msg
    print(line, flush=True)
    try:
        os.makedirs(os.path.dirname(LOG), exist_ok=True)
        with open(LOG, "a") as f:
            f.write(line + "\n")
    except OSError:
        pass


def settings() -> dict:
    s = dict(DEFAULTS)
    try:
        with open(CONFIG) as f:
            s.update(json.load(f))
    except (OSError, ValueError):
        pass
    return s


def get_json(url: str, timeout: float = 5):
    req = urllib.request.Request(url, headers={"User-Agent": "pip-watchdog"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read() or b"null")


def comfy_busy():
    """(busy, why) from ComfyUI's queue and the Manager's queue; None if ComfyUI is down."""
    for base in COMFY_URLS:
        try:
            q = get_json(base + "/queue")
        except Exception:
            continue
        n = len(q.get("queue_running", [])) + len(q.get("queue_pending", []))
        if n:
            return True, f"comfy queue {n}"
        for path in ("/v2/manager/queue/status", "/manager/queue/status", "/api/v2/manager/queue/status"):
            try:
                m = get_json(base + path)
            except Exception:
                continue
            if isinstance(m, dict) and (m.get("is_processing") or m.get("in_progress_count") or m.get("pending_count")):
                return True, "manager installing"
            break
        return False, "comfy idle"
    return None, "comfy down"


def gpu_pct() -> int:
    try:
        out = subprocess.run(
            ["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"],
            capture_output=True, text=True, timeout=10).stdout
        return max(int(x) for x in out.split() if x.strip().isdigit())
    except Exception:
        return 0


def save_manifest() -> None:
    """Before a stop, list /workspace into /workspace/runpod-slim/volume_manifest.json so
    `killswitch.py manifest <pod>` can copy it into the repo on the next pod."""
    try:
        files = []
        for dirpath, dirs, names in os.walk("/workspace"):
            dirs[:] = [d for d in dirs if d not in (".cache", "__pycache__", ".git", "venv", ".venv", "node_modules")]
            for n in names:
                fp = os.path.join(dirpath, n)
                try:
                    st = os.stat(fp)
                except OSError:
                    continue
                files.append({"path": os.path.relpath(fp, "/workspace"), "size": st.st_size,
                              "modified": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime(st.st_mtime))})
        out = "/workspace/runpod-slim/volume_manifest.json"
        with open(out, "w") as f:
            json.dump({"written": time.time(), "files": files}, f)
        log(f"volume manifest: {len(files)} files saved to {out}")
    except Exception as e:
        log(f"volume manifest failed: {e}")


def stop_pod(reason: str) -> bool:
    log(f"STOPPING pod {POD}: {reason}")
    save_manifest()
    if not POD:
        log("no RUNPOD_POD_ID; can't stop")
        return False
    tries = [
        ("v2 action", f"{API}/v2/pods/{POD}/action", {"action": "stop"}),
        ("graphql", f"{API}/graphql", {"query": 'mutation { podStop(input: {podId: "%s"}) { id desiredStatus } }' % POD}),
    ]
    for name, url, body in tries:
        try:
            req = urllib.request.Request(url, data=json.dumps(body).encode(), method="POST", headers={
                "Content-Type": "application/json", "User-Agent": "pip-watchdog",
                "Authorization": f"Bearer {KEY}"})
            with urllib.request.urlopen(req, timeout=20) as r:
                text = r.read().decode(errors="replace")[:200]
            if '"errors"' in text:
                log(f"{name}: {text}")
                continue
            log(f"{name}: ok {text}")
            return True
        except Exception as e:
            log(f"{name}: {e}")
    try:
        r = subprocess.run(["runpodctl", "stop", "pod", POD], capture_output=True, text=True, timeout=30)
        log(f"runpodctl: {r.returncode} {(r.stdout + r.stderr)[:200]}")
        return r.returncode == 0
    except Exception as e:
        log(f"runpodctl: {e}")
    return False


def main() -> None:
    started = time.time()
    last_busy = started
    last_why = "start"
    stopping_since = 0.0
    log(f"watchdog up on pod {POD or '?'} (pid {os.getpid()})")
    while True:
        s = settings()
        now = time.time()
        busy, why = comfy_busy()
        g = gpu_pct()
        if g >= s["gpu_busy_pct"]:
            busy, why = True, f"gpu {g}%"
        if busy:
            last_busy, last_why = now, why
        idle_min = (now - last_busy) / 60
        up_h = (now - started) / 3600
        held = s.get("hold_until", 0) > now
        state = {
            "pod": POD, "enabled": s["enabled"], "uptime_h": round(up_h, 2),
            "idle_min": round(idle_min, 1), "now": why, "last_busy": last_why,
            "stop_after_idle_min": s["idle_min"], "max_hours": s["max_hours"],
            "held_until": s.get("hold_until", 0) if held else 0, "updated": int(now),
        }
        reason = ""
        if s["enabled"]:
            if up_h >= s["max_hours"]:
                reason = f"up {up_h:.1f} h, over the {s['max_hours']} h cap"
            elif idle_min >= s["idle_min"] and not held:
                reason = f"idle {idle_min:.0f} min ({why}; last busy: {last_why})"
        state["stopping"] = reason
        try:
            with open(STATUS, "w") as f:
                json.dump(state, f)
        except OSError:
            pass
        if reason and (not stopping_since or now - stopping_since > 300):
            stopping_since = now  # retry every 5 min until RunPod takes the pod down
            stop_pod(reason)
        time.sleep(TICK)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
