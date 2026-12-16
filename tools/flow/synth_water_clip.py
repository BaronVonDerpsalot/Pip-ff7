#!/usr/bin/env python3
"""A fake "Flow clip" of a fountain, made from a still, to test tools/flow/motion_overlay.py without Flow.

It paints moving water over the still (jets arcing out of the stone well and falling back, a splash at the
mouth, and ripple rings spreading over the pond round its base), then does to the whole picture what Flow does
to a clip, so the masking has to cope with the same mess:
  * the whole picture is softened (a small blur, a little contrast lost, noise, video compression),
  * the overall colour drifts and breathes over the clip, differently in different parts of the picture,
  * the framing is slightly off the still (a few pixels of shift, about 1% zoom, a 16:9 frame from a 1.75:1 still),
  * the clip does not loop (its ripple and jet timing don't repeat at the clip's length).
Alongside the clip it writes the truth: every pixel the water ever touched, so the overlay's mask can be scored.

Usage:
  python3 tools/flow/synth_water_clip.py still.jpg out_clip.mp4 truth_mask.png [--seconds 4] [--seed 1]
Needs numpy, opencv-python-headless and ffmpeg. The still's fountain is placed by --mouth and --base
(fractions of the still's width and height; the defaults fit the Pond Square painting's stone well).
"""
import argparse, math, subprocess
import numpy as np
import cv2


def build_water(W, H, t, mouth, base, rng_seed):
    """The water layer at time t seconds: (alpha HxW float, rgb 3 floats)."""
    A = np.zeros((H, W), np.uint8)
    mx, my = mouth[0] * W, mouth[1] * H
    bx, by = base[0] * W, base[1] * H
    s = W / 1344.0  # sizes below are for a 1344 px wide still
    g = 330.0 * s
    rng = np.random.default_rng(rng_seed)
    # jets: arcs thrown up and out of the well's mouth, each a string of droplets drawn as short streaks
    for j in range(9):
        ang = -math.pi / 2 + (j - 4) * 0.19 + rng.uniform(-0.03, 0.03)
        speed = rng.uniform(150, 215) * s
        flight = 2 * speed * -math.sin(ang) / g
        period = flight * 0.62 + 0.18  # not a round number of seconds, so the clip doesn't loop
        for k in range(7):
            ph = (t / period + k / 7.0 + j * 0.137) % 1.0
            tt = ph * flight
            def pos(u):
                return (mx + speed * math.cos(ang) * u, my + speed * math.sin(ang) * u + 0.5 * g * u * u)
            p0, p1 = pos(max(tt - 0.035, 0)), pos(tt)
            cv2.line(A, (int(p0[0]), int(p0[1])), (int(p1[0]), int(p1[1])), 255, max(1, int(round(3.4 * s))), cv2.LINE_AA)
    # splash at the mouth
    for k in range(6):
        ph = (t * 2.3 + k * 0.17) % 1.0
        r = (6 + 26 * ph) * s
        cv2.ellipse(A, (int(mx), int(my + 4 * s)), (int(r), int(r * 0.35)), 0, 0, 360, int(255 * (1 - ph) * 0.9), max(1, int(2 * s)), cv2.LINE_AA)
    # ripples: rings spreading over the pond round the well's base
    for k in range(4):
        ph = (t / 1.55 + k / 4.0) % 1.0
        rx = (55 + 175 * ph) * s
        cv2.ellipse(A, (int(bx), int(by)), (int(rx), int(rx * 0.30)), 0, 0, 360, int(255 * (1 - ph) ** 1.1), max(1, int(4.0 * s)), cv2.LINE_AA)
    A = cv2.GaussianBlur(A, (0, 0), 0.9 * s).astype(np.float32) / 255.0
    return np.clip(A * 0.85, 0, 1)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("still")
    ap.add_argument("out_clip")
    ap.add_argument("truth_mask")
    ap.add_argument("--seconds", type=float, default=4.0)
    ap.add_argument("--fps", type=int, default=24)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--mouth", default="0.545,0.275", help="where the jets leave the well (fractions x,y)")
    ap.add_argument("--base", default="0.545,0.385", help="centre of the ripple rings (fractions x,y)")
    ap.add_argument("--size", default="1280x720", help="the clip's frame size, like Flow's 720p")
    ap.add_argument("--shift", default="4,-3", help="framing error in clip pixels, x,y")
    ap.add_argument("--zoom", type=float, default=1.01)
    args = ap.parse_args()

    still = cv2.cvtColor(cv2.imread(args.still), cv2.COLOR_BGR2RGB).astype(np.float32)
    H, W = still.shape[:2]
    mouth = [float(v) for v in args.mouth.split(",")]
    base = [float(v) for v in args.base.split(",")]
    cw, ch = [int(v) for v in args.size.split("x")]
    shx, shy = [float(v) for v in args.shift.split(",")]
    rng = np.random.default_rng(args.seed)
    n = int(round(args.seconds * args.fps))
    water_rgb = np.array([214, 234, 255], np.float32)

    # framing: the clip shows the still resized to cw x ch, zoomed about its middle and shifted
    sx, sy = cw / W, ch / H
    M = np.array([[sx * args.zoom, 0, cw / 2 - sx * args.zoom * W / 2 + shx],
                  [0, sy * args.zoom, ch / 2 - sy * args.zoom * H / 2 + shy]], np.float32)

    # slow colour drift: a few big soft blobs of tint that wander
    gy, gx = np.mgrid[0:H, 0:W].astype(np.float32)
    blobs = [(rng.uniform(0, W), rng.uniform(0, H), rng.uniform(300, 600), rng.uniform(-1, 1, 3) * 7, rng.uniform(0.3, 0.9), rng.uniform(0, 6.28)) for _ in range(5)]

    ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{cw}x{ch}", "-r", str(args.fps),
                           "-i", "-", "-an", "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p", args.out_clip], stdin=subprocess.PIPE)
    truth = np.zeros((H, W), np.float32)
    for i in range(n):
        t = i / args.fps
        A = build_water(W, H, t, mouth, base, 7)
        truth = np.maximum(truth, A)
        frame = still * (1 - A[..., None]) + water_rgb * A[..., None]
        # Flow-style softening: blur, lost contrast, noise
        frame = cv2.GaussianBlur(frame, (0, 0), 0.8)
        mean = frame.mean(axis=(0, 1), keepdims=True)
        frame = mean + (frame - mean) * 0.965
        frame += rng.normal(0, 1.4, frame.shape).astype(np.float32)
        # colour drift
        drift = np.zeros_like(frame)
        for (bx, by, r, col, sp, ph) in blobs:
            wgt = np.exp(-((gx - bx) ** 2 + (gy - by) ** 2) / (2 * r * r))[..., None]
            drift += wgt * col * math.sin(t * sp + ph)
        frame += drift + 2.0 * math.sin(t * 1.3)
        frame = np.clip(frame, 0, 255).astype(np.uint8)
        out = cv2.warpAffine(frame, M, (cw, ch), flags=cv2.INTER_AREA, borderMode=cv2.BORDER_REPLICATE)
        ff.stdin.write(out.tobytes())
    ff.stdin.close()
    ff.wait()
    cv2.imwrite(args.truth_mask, (cv2.GaussianBlur(truth, (0, 0), 1.0) > 0.04).astype(np.uint8) * 255)
    print(f"wrote {args.out_clip}: {n} frames at {args.fps} fps, {cw}x{ch}; truth mask {args.truth_mask}")


if __name__ == "__main__":
    main()
