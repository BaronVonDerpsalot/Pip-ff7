"""LaMa fill (big-lama TorchScript, https://github.com/Sanster/models/releases/download/add_big_lama/big-lama.pt) on CPU.
Run with a venv that has torch, numpy, pillow, opencv-python-headless. Weights are not in git: set LAMA_PT or it uses /tmp/lama/big-lama.pt."""
import os, numpy as np, torch
from torch.jit._serialization import load as _load
_M = None
def model():
    global _M
    if _M is None:
        _M = _load(os.environ.get("LAMA_PT", "/tmp/lama/big-lama.pt"), map_location="cpu").eval()
    return _M
def fill(rgb: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """rgb uint8 HxWx3, mask bool HxW (True = remove). Returns uint8 HxWx3."""
    h, w = mask.shape; ph, pw = (-h) % 8, (-w) % 8
    im = np.pad(rgb, ((0, ph), (0, pw), (0, 0)), mode="symmetric"); mk = np.pad(mask, ((0, ph), (0, pw)), mode="symmetric")
    t = torch.from_numpy(im).permute(2, 0, 1)[None].float() / 255; m = torch.from_numpy(mk.astype(np.float32))[None, None]
    with torch.no_grad(): out = model()(t, (m > 0).float())
    o = (out[0].permute(1, 2, 0).clamp(0, 1).numpy() * 255).astype(np.uint8)[:h, :w]
    return np.where(mask[..., None], o, rgb)
