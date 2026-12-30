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
# With Drive mounted, the models already there are used in place (the user's ComfyUI folder).
drive = pathlib.Path("/content/drive/MyDrive/ComfyUI/models")
if drive.is_dir():
    lines = "".join(f"  {d.name}: {d.name}\n" for d in drive.iterdir() if d.is_dir())
    (ROOT / "extra_model_paths.yaml").write_text(f"drive:\n  is_default: true\n  base_path: {drive}\n{lines}")
# Colab's T4 can lack GPU kernels for torch.linalg (seen 30 Dec 2026, mesh unwrapping): fall back to the CPU.
fallback = pathlib.Path("/content/cpu_linalg_fallback.py")
if fallback.exists():
    (ROOT / "custom_nodes" / fallback.name).write_text(fallback.read_text())
if not up():
    log = open("/content/comfy.log", "w")
    # Results go to Drive as they are made, so a machine that dies doesn't take them with it.
    out = ["--output-directory", str(drive.parent / "output")] if drive.is_dir() else []
    subprocess.Popen(["python", "main.py", "--port", "8188", *out], cwd=ROOT, stdout=log, stderr=log, start_new_session=True)
    for _ in range(120):
        if up():
            break
        time.sleep(2)
print("ComfyUI is up" if up() else "ComfyUI did not start:\n" + open("/content/comfy.log").read()[-2000:])
