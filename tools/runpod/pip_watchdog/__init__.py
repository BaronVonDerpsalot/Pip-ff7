"""ComfyUI custom node that starts Pip's RunPod watchdog (watchdog.py) and shows its status.

It adds no nodes. On load it starts watchdog.py as its own detached process,
so the watchdog keeps running (and can still stop the pod) if ComfyUI crashes,
and a ComfyUI restart doesn't start a second one. GET /pip/watchdog returns
the watchdog's status JSON.
"""
import json
import os
import subprocess
import sys

NODE_CLASS_MAPPINGS = {}
NODE_DISPLAY_NAME_MAPPINGS = {}

_HERE = os.path.dirname(os.path.abspath(__file__))
_PIDFILE = "/tmp/pip_watchdog.pid"
_STATUS = "/tmp/pip_watchdog.json"


def _running() -> bool:
    try:
        with open(_PIDFILE) as f:
            pid = int(f.read().strip())
        os.kill(pid, 0)
        with open(f"/proc/{pid}/cmdline", "rb") as f:
            return b"watchdog.py" in f.read()
    except (OSError, ValueError):
        return False


def _start() -> None:
    if not os.environ.get("RUNPOD_POD_ID") or _running():
        return
    out = open("/tmp/pip_watchdog.out", "a")
    p = subprocess.Popen([sys.executable, os.path.join(_HERE, "watchdog.py")],
                         stdout=out, stderr=out, stdin=subprocess.DEVNULL,
                         start_new_session=True, close_fds=True)
    with open(_PIDFILE, "w") as f:
        f.write(str(p.pid))
    print(f"[pip_watchdog] started (pid {p.pid})")


try:
    _start()
except Exception as e:  # never break ComfyUI's startup
    print(f"[pip_watchdog] could not start: {e}")

try:
    from aiohttp import web
    from server import PromptServer

    @PromptServer.instance.routes.get("/pip/watchdog")
    async def _status(request):
        try:
            with open(_STATUS) as f:
                data = json.load(f)
        except (OSError, ValueError):
            data = {}
        data["running"] = _running()
        return web.json_response(data)
except Exception as e:
    print(f"[pip_watchdog] no status route: {e}")
