"""Runs ON the Colab machine: installs ComfyUI and starts it on port 8188. Safe to run again.
    colab exec -s pip --timeout 900 -f tools/colab/comfy_up.py
Then send it workflows (API format) with tools/colab/comfy_run.py. See docs/recipes/colab.md."""
import pathlib
import subprocess
import time
import urllib.request

ROOT = pathlib.Path("/content/ComfyUI")


def sh(cmd: str) -> None:
    subprocess.run(cmd, shell=True, check=True, stdout=subprocess.DEVNULL)


def up() -> bool:
    try:
        urllib.request.urlopen("http://127.0.0.1:8188/system_stats", timeout=2)
        return True
    except OSError:
        return False


if not ROOT.exists():
    sh(f"git clone -q --depth 1 https://github.com/comfyanonymous/ComfyUI {ROOT}")
# Keep Colab's own torch, which matches its GPU driver.
sh(f"grep -vE '^torch($|[^a-z])|^torchvision|^torchaudio' {ROOT}/requirements.txt > /tmp/req.txt && pip install -q -r /tmp/req.txt")
if not up():
    log = open("/content/comfy.log", "w")
    subprocess.Popen(["python", "main.py", "--port", "8188"], cwd=ROOT, stdout=log, stderr=log, start_new_session=True)
    for _ in range(120):
        if up():
            break
        time.sleep(2)
print("ComfyUI is up" if up() else "ComfyUI did not start:\n" + open("/content/comfy.log").read()[-2000:])
