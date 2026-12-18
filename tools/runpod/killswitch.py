#!/usr/bin/env python3
"""RunPod kill switch for Pip, run from a cloud thread (the API key comes from
the network secret on api.runpod.io, so no key is needed here).

  python3 tools/runpod/killswitch.py status          # what's running, what it's costing, what it's doing
  python3 tools/runpod/killswitch.py stop            # stop every running pod that's idle
  python3 tools/runpod/killswitch.py stop --force    # stop every running pod, busy or not (the kill switch)
  python3 tools/runpod/killswitch.py stop <podId>    # just that one (add --force if it's busy)
  python3 tools/runpod/killswitch.py manifest <podId> # write docs/backups/runpod-volume-manifest.json now
Every `stop` first writes that manifest (file names, sizes, dates of what is on the volume), so the
repo always says what a deleted volume would have cost to rebuild. Commit it (docs only, merge at once).
  python3 tools/runpod/killswitch.py install <podId> [--reboot]   # put the watchdog on the volume
  python3 tools/runpod/killswitch.py set <podId> idle_min=30 max_hours=10 hold=60   # tune the watchdog

Stopping is safe: ComfyUI, its models, custom nodes and outputs all live on the
network volume (/workspace), which a stop keeps. Only the container disk
(system packages, pip and Hugging Face caches) is wiped. See
docs/recipes/runpod-killswitch.md.
"""
import json
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

API = "https://api.runpod.io"
UA = {"User-Agent": "pip-killswitch", "Content-Type": "application/json"}
HERE = Path(__file__).resolve().parent


def call(url: str, body=None, method=None, timeout=20):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(url, data=data, method=method or ("POST" if data else "GET"), headers=UA)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        raw = r.read()
    return json.loads(raw) if raw.strip() else None


def gql(query: str):
    out = call(f"{API}/graphql", {"query": query})
    if out.get("errors"):
        raise SystemExit(f"RunPod: {out['errors']}")
    return out["data"]


def account():
    return gql("""query { myself { clientBalance currentSpendPerHr
        pods { id name desiredStatus costPerHr lastStatusChange networkVolumeId
               runtime { uptimeInSeconds gpus { gpuUtilPercent } } } } }""")["myself"]


def proxy(pod: str, port: int) -> str:
    return f"https://{pod}-{port}.proxy.runpod.net"


def comfy_state(pod: str) -> dict:
    s = {}
    try:
        q = call(proxy(pod, 8188) + "/queue", timeout=10)
        s["queue"] = len(q["queue_running"]) + len(q["queue_pending"])
    except Exception as e:
        s["queue"] = None
        s["comfy"] = f"unreachable ({type(e).__name__})"
    try:
        s["watchdog"] = call(proxy(pod, 8188) + "/pip/watchdog", timeout=10)
    except Exception:
        s["watchdog"] = None
    return s


def running(me) -> list:
    return [p for p in me["pods"] if p["desiredStatus"] == "RUNNING"]


def status() -> None:
    me = account()
    pods = running(me)
    print(f"Balance ${me['clientBalance']:.2f}, spending ${me['currentSpendPerHr']:.2f}/hr now.")
    if me["clientBalance"] and me["currentSpendPerHr"]:
        print(f"At this rate the balance runs out in {me['clientBalance'] / me['currentSpendPerHr']:.1f} h (RunPod stops pods then).")
    if not pods:
        print("No pods running. Nothing is billing except the network volume's storage.")
        return
    for p in pods:
        up = (p.get("runtime") or {}).get("uptimeInSeconds") or 0
        gpu = [g["gpuUtilPercent"] for g in (p.get("runtime") or {}).get("gpus") or []]
        c = comfy_state(p["id"])
        print(f"- {p['name']} ({p['id']}): up {up / 3600:.1f} h, ~${up / 3600 * p['costPerHr']:.2f} this run, "
              f"GPU {gpu}, ComfyUI queue {c['queue']}{' ' + c['comfy'] if 'comfy' in c else ''}")
        w = c["watchdog"]
        if w and w.get("running"):
            print(f"    watchdog: idle {w.get('idle_min')} min of {w.get('stop_after_idle_min')}, "
                  f"cap {w.get('max_hours')} h, now: {w.get('now')}")
        else:
            print("    watchdog: NOT running on this pod (run `install`; see the recipe)")


MANIFEST = HERE.parents[1] / "docs" / "backups" / "runpod-volume-manifest.json"
SKIP_DIRS = {".cache", "__pycache__", ".git", "venv", ".venv", "node_modules", "custom_nodes", "output", "input",
             "temp", "out", "user"}  # code and outputs: recreated from git or by the next run; models are what matter


def _list(pod: str, path: str) -> list:
    try:
        d = call(f"{proxy(pod, 8888)}/api/contents/{urllib.parse.quote(path)}?content=1", timeout=30)
        return d["content"] if isinstance(d, dict) and isinstance(d.get("content"), list) else []
    except urllib.error.URLError:
        return []  # one unreadable folder shouldn't lose the whole list


def _walk(pod: str, deadline: float) -> list:
    """Breadth-first listing, eight directories at a time (one request each over the proxy is slow)."""
    from concurrent.futures import ThreadPoolExecutor
    out, level = [], [""]
    with ThreadPoolExecutor(8) as ex:
        for _ in range(9):
            if not level:
                break
            if time.time() > deadline:
                raise TimeoutError("listing took over 3 minutes")
            nxt = []
            for items in ex.map(lambda d: _list(pod, d), level):
                for it in items:
                    if it["type"] == "directory":
                        if it["name"] not in SKIP_DIRS:
                            nxt.append(it["path"])
                    else:
                        out.append({"path": it["path"], "size": it.get("size"), "modified": it.get("last_modified")})
            level = nxt
    return out


def manifest(pod: str) -> bool:
    """List the volume through the pod's Jupyter (port 8888) and write MANIFEST. No hashes: Jupyter doesn't
    give them and hashing gigabytes of models isn't worth it; name plus size is enough to re-download.
    Falls back to the list the on-pod watchdog saves just before its own stops."""
    files = []
    try:
        files = _walk(pod, time.time() + 180)
        source = "jupyter listing"
    except Exception as e:
        try:
            cur = call(f"{proxy(pod, 8888)}/api/contents/runpod-slim/volume_manifest.json?content=1")
            files = json.loads(cur["content"])["files"]
            source = "volume_manifest.json written by the watchdog"
        except Exception:
            print(f"Manifest NOT written for {pod}: Jupyter said {e}. Stopping goes ahead anyway.")
            return False
    files.sort(key=lambda f: f["path"])
    doc = {"pod": pod, "written": time.strftime("%Y-%m-%d %H:%M UTC", time.gmtime()), "source": source,
           "files": len(files), "total_bytes": sum(f.get("size") or 0 for f in files), "list": files}
    MANIFEST.parent.mkdir(parents=True, exist_ok=True)
    MANIFEST.write_text(json.dumps(doc, indent=1) + "\n")
    print(f"Wrote {MANIFEST.relative_to(HERE.parents[1])}: {len(files)} files, {doc['total_bytes'] / 1e9:.1f} GB ({source}).")
    return True


def stop(ids: list, force: bool) -> None:
    me = account()
    pods = running(me)
    if ids:
        pods = [p for p in pods if p["id"] in ids]
    if not pods:
        print("No running pods to stop.")
        return
    for p in pods:
        c = comfy_state(p["id"])
        if c["queue"] and not force:
            print(f"SKIPPED {p['name']} ({p['id']}): ComfyUI has {c['queue']} job(s). Add --force to stop it anyway.")
            continue
        manifest(p["id"])
        call(f"{API}/v2/pods/{p['id']}/action", {"action": "stop"})
        print(f"Stopping {p['name']} ({p['id']}).")
    time.sleep(5)
    left = [p for p in running(account()) if not ids or p["id"] in ids]
    print("Still running: " + (", ".join(f"{p['name']} ({p['id']})" for p in left) or "nothing"))


def jupyter_put(pod: str, path: str, model: dict) -> None:
    call(f"{proxy(pod, 8888)}/api/contents/{path}", model, method="PUT")


def install(pod: str, reboot: bool) -> None:
    base = "runpod-slim/ComfyUI/custom_nodes/pip_watchdog"
    try:
        jupyter_put(pod, base, {"type": "directory"})
    except urllib.error.HTTPError as e:
        raise SystemExit(f"Jupyter on {pod} said {e.code}. The pod needs port 8888/http and "
                         "JUPYTER_PASSWORD set to the comfyui_password secret (see `create` in the recipe).")
    for f in ("__init__.py", "watchdog.py"):
        jupyter_put(pod, f"{base}/{f}", {"type": "file", "format": "text",
                                          "content": (HERE / "pip_watchdog" / f).read_text()})
        print(f"Wrote /workspace/{base}/{f}")
    if reboot:
        if comfy_state(pod)["queue"]:
            raise SystemExit("ComfyUI is busy; not rebooting. The watchdog starts on the next ComfyUI start.")
        for path in ("/v2/manager/reboot", "/manager/reboot", "/api/manager/reboot"):
            try:
                call(proxy(pod, 8188) + path, timeout=20)
                print(f"Asked ComfyUI to restart ({path}). Check `status` in a minute.")
                return
            except Exception:
                continue
        print("Couldn't restart ComfyUI; the watchdog starts on the next pod start.")
    else:
        print("Installed. It starts the next time ComfyUI starts (any new pod on this volume).")


def set_config(pod: str, pairs: list) -> None:
    cfg = {}
    for kv in pairs:
        k, v = kv.split("=", 1)
        if k == "hold":
            cfg["hold_until"] = int(time.time() + float(v) * 60)
        elif k == "enabled":
            cfg["enabled"] = v.lower() in ("1", "true", "yes", "on")
        else:
            cfg[k] = float(v)
    try:
        cur = call(f"{proxy(pod, 8888)}/api/contents/runpod-slim/pip_watchdog.json?content=1")
        merged = json.loads(cur["content"])
    except Exception:
        merged = {}
    merged.update(cfg)
    jupyter_put(pod, "runpod-slim/pip_watchdog.json",
                {"type": "file", "format": "text", "content": json.dumps(merged, indent=1)})
    print(f"Watchdog settings now {merged} (applies within a minute).")


def main(argv: list) -> None:
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return
    cmd, rest = argv[0], argv[1:]
    force = "--force" in rest
    args = [a for a in rest if not a.startswith("--")]
    if cmd == "status":
        status()
    elif cmd == "stop":
        stop(args, force)
    elif cmd == "manifest":
        manifest(args[0])
    elif cmd == "install":
        install(args[0], "--reboot" in rest)
    elif cmd == "set":
        set_config(args[0], args[1:])
    else:
        raise SystemExit(f"unknown command {cmd!r}; try --help")


if __name__ == "__main__":
    main(sys.argv[1:])
