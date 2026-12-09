"""A rough depth map of a painting on the CPU, for screens that don't have one from /occlusion yet.
How it fits in: docs/recipes/screens-shader-motion.md ("Fully automatic").

  python tools/segment/depth_cpu.py <painting> <out.png> [--model <model-small.onnx>]

Runs MiDaS v2.1 small (MIT licence, 66 MB, about 2 s on a laptop CPU) through onnxruntime, so it needs no
torch and no GPU: `pip install onnxruntime opencv-python-headless numpy pillow`. The model is downloaded once
from MiDaS's GitHub release into ../segment-env/midas/ (Hugging Face isn't needed). Writes an 8-bit PNG the
size of the painting, near = white, like Depth Anything V2's maps from ComfyUI.

It is far softer than Depth Anything V2 Large: good enough to tell what stands up off the ground (for picking
what sways), not for hiding Pip. Use /occlusion's depth map whenever the screen has one.
"""
import argparse
import os
import urllib.request

import cv2
import numpy as np
from PIL import Image

MODEL_URL = "https://github.com/isl-org/MiDaS/releases/download/v2_1/model-small.onnx"
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEFAULT_MODEL = os.path.join(os.path.dirname(REPO), "segment-env", "midas", "model-small.onnx")


def model_path(path=None):
    path = path or DEFAULT_MODEL
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        print(f"downloading MiDaS small to {path}")
        urllib.request.urlretrieve(MODEL_URL, path)
    return path


def depth(rgb, model=None):
    """Relative depth of an RGB uint8 array, 0..1 with near = 1, at the painting's size."""
    import onnxruntime as ort

    session = ort.InferenceSession(model_path(model), providers=["CPUExecutionProvider"])
    inp = session.get_inputs()[0]
    size = inp.shape[2] if isinstance(inp.shape[2], int) else 256
    x = cv2.resize(rgb, (size, size), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
    x = (x - np.array([0.485, 0.456, 0.406], np.float32)) / np.array([0.229, 0.224, 0.225], np.float32)
    out = session.run(None, {inp.name: x.transpose(2, 0, 1)[None]})[0].squeeze()
    out = cv2.resize(out, (rgb.shape[1], rgb.shape[0]), interpolation=cv2.INTER_CUBIC)
    lo, hi = np.percentile(out, 1), np.percentile(out, 99)
    return np.clip((out - lo) / max(hi - lo, 1e-6), 0.0, 1.0)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("painting")
    ap.add_argument("out")
    ap.add_argument("--model")
    a = ap.parse_args()
    rgb = np.asarray(Image.open(a.painting).convert("RGB"))
    d = depth(rgb, a.model)
    Image.fromarray((d * 255).astype(np.uint8)).save(a.out)
    print(f"wrote {a.out}")


if __name__ == "__main__":
    main()
