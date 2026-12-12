"""Edge image for a blockout render: lines where the piece id changes, the surface turns a corner, or depth jumps.

    python tools/blockout/edges.py <out_dir/spec_id>        # reads id.png normal.png depth.png, writes edges.png

White lines on black, 2 px wide, the way a canny ControlNet expects them. numpy and Pillow only.
"""
import sys
import numpy as np
from PIL import Image


def grad(a: np.ndarray) -> np.ndarray:
    """Largest absolute neighbour difference over channels (right and down)."""
    a = a.astype(np.float32)
    dx = np.abs(a[:, 1:] - a[:, :-1]).max(axis=-1) if a.ndim == 3 else np.abs(a[:, 1:] - a[:, :-1])
    dy = np.abs(a[1:, :] - a[:-1, :]).max(axis=-1) if a.ndim == 3 else np.abs(a[1:, :] - a[:-1, :])
    out = np.zeros(a.shape[:2], np.float32)
    out[:, :-1] = np.maximum(out[:, :-1], dx)
    out[:-1, :] = np.maximum(out[:-1, :], dy)
    return out


def main(d: str) -> None:
    ident = np.array(Image.open(f"{d}/id.png").convert("RGB"))
    normal = np.array(Image.open(f"{d}/normal.png").convert("RGB"))
    depth = np.array(Image.open(f"{d}/depth.png").convert("L"))
    e = (grad(ident) > 12) | (grad(normal) > 40) | (grad(depth) > 14)
    # thicken to 2 px
    e = e | np.roll(e, 1, axis=0) | np.roll(e, 1, axis=1)
    Image.fromarray((e * 255).astype(np.uint8)).save(f"{d}/edges.png")
    print(f"{d}/edges.png  {e.mean() * 100:.1f}% of pixels are lines")


if __name__ == "__main__":
    main(sys.argv[1])
