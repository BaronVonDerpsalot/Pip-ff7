#!/usr/bin/env python3
"""Turn a Flow clip of a still screen into a looping transparent overlay that holds only what moves.

Why: Flow animates a picture by redrawing all of it, which softens every line. Playing the whole clip would
soften the painting, so instead we keep the ComfyUI painting as it is and lay over it only the part that
really moves (a fountain's water, a flag), cut out of the clip with a soft edge. See docs/recipes/motion-overlay.md.

Steps (each prints what it found):
  1. Read the clip (a video file or a folder of frames) at the still's size, at --fps frames per second.
  2. Align it to the still: one global affine fit of the clip's median frame to the still (ECC), then a small
     per-frame shift correction, so a camera that drifted a little doesn't make every edge look like it moves.
  3. Measure motion per pixel from the clip itself: how much each pixel's fine detail (a difference of
     Gaussians, which ignores slow colour drift) varies over time. Flow's softening is the same in every frame,
     so it isn't counted; with --measure still (or both) each frame is compared with the still instead.
  4. Mask: threshold (automatic unless --threshold), keep blobs that really move, close holes, grow, feather.
     --box or --region-mask limit it to the part you mean (say, the fountain, not the swaying trees).
  5. Lock each frame's slow colour to the still outside the mask (so the clip's tint drift doesn't show at the
     soft edge), then make the loop: the last --loop-fade seconds are cross-faded into the first (or --pingpong).
  6. Crop to the mask's bounding box and pack the frames into one sprite sheet (RGBA PNG) with a JSON next to it
     that scripts/motion_overlay.gd reads.

Usage:
  python3 tools/flow/motion_overlay.py --still still.png --clip clip.mp4 --out-dir assets/screens/<screen>/overlay --name fountain
          [--box x0,y0,x1,y1] [--region-mask m.png] [--threshold auto|N] [--fps 12] [--loop-fade 1.0]
          [--feather 5] [--grow 4] [--scale 1] [--debug-dir DIR]
Needs numpy, Pillow, opencv-python-headless; reads video with ffmpeg if it's on the PATH, else PyAV.
Writes <out-dir>/<name>_sheet.png and <name>.json (and, with --debug-dir, the motion map, the mask, a
before/after strip and an animated WebP of the overlay on the still, for looking at).
"""
import argparse, json, os, shutil, subprocess, sys
import numpy as np
import cv2
from PIL import Image

VIDEO_EXT = {".mp4", ".mov", ".webm", ".mkv", ".avi", ".ogv", ".m4v", ".gif", ".webp"}
IMG_EXT = {".png", ".jpg", ".jpeg", ".webp", ".bmp"}


def gauss(img: np.ndarray, sigma: float) -> np.ndarray:
    return cv2.GaussianBlur(img, (0, 0), sigma)


# ---------------------------------------------------------------- reading

def read_clip(path: str, size: tuple, fps: float, src_fps: float, max_seconds: float) -> list:
    """Frames as uint8 RGB arrays of `size` (w, h), resampled to `fps`."""
    W, H = size
    frames = []
    if os.path.isdir(path):
        files = sorted(f for f in os.listdir(path) if os.path.splitext(f)[1].lower() in IMG_EXT)
        if not files:
            sys.exit(f"no image frames in {path}")
        step = src_fps / fps
        idx = []
        x = 0.0
        while int(round(x)) < len(files):
            idx.append(int(round(x)))
            x += step
        for i in idx:
            im = Image.open(os.path.join(path, files[i])).convert("RGB").resize((W, H), Image.LANCZOS)
            frames.append(np.asarray(im))
            if len(frames) / fps >= max_seconds:
                break
        return frames
    if shutil.which("ffmpeg"):
        cmd = ["ffmpeg", "-v", "error", "-i", path, "-t", str(max_seconds), "-vf", f"fps={fps},scale={W}:{H}:flags=lanczos",
               "-f", "rawvideo", "-pix_fmt", "rgb24", "-"]
        p = subprocess.Popen(cmd, stdout=subprocess.PIPE)
        n = W * H * 3
        while True:
            buf = p.stdout.read(n)
            if len(buf) < n:
                break
            frames.append(np.frombuffer(buf, np.uint8).reshape(H, W, 3).copy())
        p.wait()
        return frames
    try:
        import av
    except ImportError:
        sys.exit("need ffmpeg on the PATH or PyAV (pip install av) to read a video")
    with av.open(path) as c:
        s = c.streams.video[0]
        t_next = 0.0
        for fr in c.decode(s):
            t = float(fr.pts * s.time_base) if fr.pts is not None else t_next
            if t > max_seconds:
                break
            if t + 1e-6 >= t_next:
                im = fr.to_image().convert("RGB").resize((W, H), Image.LANCZOS)
                frames.append(np.asarray(im))
                t_next += 1.0 / fps
    return frames


# ---------------------------------------------------------------- alignment

def band(img: np.ndarray, scale: float) -> np.ndarray:
    """Fine detail only (grey, difference of Gaussians): ignores colour drift."""
    g = cv2.cvtColor(img, cv2.COLOR_RGB2GRAY).astype(np.float32) / 255.0
    if scale != 1.0:
        g = cv2.resize(g, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
    return gauss(g, 1.2) - gauss(g, 8.0)


def fit_warp(still: np.ndarray, ref: np.ndarray, mode: str) -> np.ndarray:
    """2x3 matrix (still coords -> ref coords) fitted coarse to fine; raises if ECC can't converge."""
    motion = {"translate": cv2.MOTION_TRANSLATION, "affine": cv2.MOTION_AFFINE}[mode]
    H, W = still.shape[:2]
    warp = np.eye(2, 3, dtype=np.float32)
    prev = None
    for width in (320, 640, 960):
        sc = min(1.0, width / W)
        if prev is not None and sc == prev:
            continue
        if prev is not None:
            warp[:, 2] *= sc / prev
        a, b = band(still, sc), band(ref, sc)
        crit = (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, 120, 1e-6)
        _, warp = cv2.findTransformECC(a, b, warp, motion, crit, None, 5)
        prev = sc
    warp[:, 2] /= prev
    return warp


def align(frames: list, still: np.ndarray, mode: str, stabilise: bool) -> dict:
    H, W = still.shape[:2]
    info = {"mode": mode}
    sub = frames[:: max(1, len(frames) // 15)]
    ref = np.median(np.stack(sub), axis=0).astype(np.uint8)
    if mode != "none":
        try:
            warp = fit_warp(still, ref, mode)
            for i, f in enumerate(frames):
                frames[i] = cv2.warpAffine(f, warp, (W, H), flags=cv2.INTER_LINEAR | cv2.WARP_INVERSE_MAP, borderMode=cv2.BORDER_REPLICATE)
            a, d = warp[:, :2], warp[:, 2]
            info.update(shift_px=[round(float(d[0]), 2), round(float(d[1]), 2)],
                        scale=[round(float(np.hypot(a[0, 0], a[1, 0])), 4), round(float(np.hypot(a[0, 1], a[1, 1])), 4)],
                        rotation_deg=round(float(np.degrees(np.arctan2(a[1, 0], a[0, 0]))), 3))
            print(f"  align: clip->still shift {info['shift_px']} px, scale {info['scale']}, rotation {info['rotation_deg']} deg")
        except cv2.error as e:
            print(f"  align: ECC failed ({str(e).splitlines()[0]}); continuing without a global fit", file=sys.stderr)
            info["mode"] = "failed"
    if stabilise:
        sub = frames[:: max(1, len(frames) // 15)]
        ref = np.median(np.stack(sub), axis=0).astype(np.uint8)
        sc = 0.5
        rb = band(ref, sc)
        win = cv2.createHanningWindow((rb.shape[1], rb.shape[0]), cv2.CV_32F)
        worst = 0.0
        for i, f in enumerate(frames):
            (dx, dy), resp = cv2.phaseCorrelate(rb, band(f, sc), win)
            dx, dy = dx / sc, dy / sc
            if resp > 0.05 and 0.08 < abs(dx) + abs(dy) < 8.0:
                frames[i] = cv2.warpAffine(f, np.float32([[1, 0, -dx], [0, 1, -dy]]), (W, H), flags=cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE)
                worst = max(worst, abs(dx), abs(dy))
        info["worst_frame_shift_px"] = round(worst, 2)
        print(f"  stabilise: worst per-frame correction {worst:.2f} px")
    return info


# ---------------------------------------------------------------- motion and mask

def detail(img: np.ndarray) -> np.ndarray:
    f = img.astype(np.float32)
    return gauss(f, 1.0) - gauss(f, 10.0)


def motion_maps(frames: list, still: np.ndarray) -> tuple:
    """(temporal std of detail, rms difference of detail from the still), both in grey levels, HxW."""
    ds = detail(still)
    mean = np.zeros_like(ds)
    m2 = np.zeros_like(ds)
    diff2 = np.zeros(ds.shape[:2], np.float32)
    for n, f in enumerate(frames, 1):
        d = detail(f)
        delta = d - mean
        mean += delta / n
        m2 += delta * (d - mean)
        diff2 += ((d - ds) ** 2).mean(axis=2)
    var = (m2 / max(len(frames) - 1, 1)).mean(axis=2)
    return np.sqrt(var), np.sqrt(diff2 / len(frames))


def disk(r: int) -> np.ndarray:
    return cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * r + 1, 2 * r + 1))


def build_mask(M: np.ndarray, args, region: np.ndarray) -> tuple:
    """(alpha float 0..1, binary uint8, thresholds)."""
    Ms = gauss(M, 2.0) * region
    if args.threshold == "auto":
        vals = Ms[region > 0]
        med = float(np.median(vals))
        mad = float(np.median(np.abs(vals - med))) * 1.4826
        lo = max(1.5, med + 8 * mad)
    else:
        lo = float(args.threshold)
    hi = lo * 2.5
    low = (Ms > lo).astype(np.uint8)
    low = cv2.morphologyEx(low, cv2.MORPH_CLOSE, disk(2))
    n, lab, stats, _ = cv2.connectedComponentsWithStats(low, connectivity=8)
    min_area = args.min_area * M.size
    keep = np.zeros(n, bool)
    cands = []
    for i in range(1, n):
        if stats[i, cv2.CC_STAT_AREA] >= min_area and Ms[lab == i].max() > hi:
            cands.append((stats[i, cv2.CC_STAT_AREA], i))
    cands.sort(reverse=True)
    for _, i in (cands[: args.keep] if args.keep > 0 else cands):
        keep[i] = True
    binm = keep[lab].astype(np.uint8)
    if args.close > 0:
        binm = cv2.morphologyEx(binm, cv2.MORPH_CLOSE, disk(args.close))
    # fill holes
    ff = binm.copy()
    cv2.floodFill(ff, np.zeros((M.shape[0] + 2, M.shape[1] + 2), np.uint8), (0, 0), 2)
    binm = np.where(ff == 2, binm, 1).astype(np.uint8)
    if args.grow > 0:
        binm = cv2.dilate(binm, disk(args.grow))
    binm = binm * (region > 0).astype(np.uint8)
    alpha = gauss(binm.astype(np.float32), args.feather) if args.feather > 0 else binm.astype(np.float32)
    # the blur makes 0.5 at the edge; stretch it so the inner half of the edge is opaque
    alpha = np.clip((alpha - 0.15) / 0.7, 0, 1)
    alpha = alpha * alpha * (3 - 2 * alpha)
    alpha *= (gauss((region > 0).astype(np.float32), 0.5) > 0.5)
    return alpha, binm, (lo, hi, len(cands))


# ---------------------------------------------------------------- colour, loop, output

def lock_colour(frames: list, still: np.ndarray, alpha: np.ndarray, sigma: float) -> None:
    """Move each frame's slow colour onto the still's, measured outside the mask and interpolated through it."""
    wgt = 1.0 - np.clip(cv2.dilate((alpha > 0.01).astype(np.float32), disk(int(sigma * 0.75))), 0, 1)
    wgt = np.maximum(gauss(wgt, 4.0), 0)
    denom = np.maximum(gauss(wgt, sigma), 1e-4)[..., None]
    s = still.astype(np.float32)
    for i, f in enumerate(frames):
        ff = f.astype(np.float32)
        corr = gauss((s - ff) * wgt[..., None], sigma) / denom
        frames[i] = np.clip(ff + corr, 0, 255)  # float from here on


def make_loop(frames: list, fade: int, pingpong: bool) -> tuple:
    n = len(frames)
    if pingpong:
        return frames + frames[-2:0:-1], 0
    fade = max(0, min(fade, n // 2))
    L = n - fade
    out = []
    for i in range(L):
        if i < fade:
            w = (i + 1) / (fade + 1)  # 0 -> 1: starts as the clip's tail, ends as its head
            out.append(frames[L + i] * (1 - w) + frames[i] * w)
        else:
            out.append(frames[i])
    return out, fade


def seam(frames: list, alpha: np.ndarray) -> tuple:
    """Mean abs change (inside the mask) over the wrap, and over an ordinary step."""
    a = (alpha > 0.5)[..., None]
    def d(x, y):
        return float((np.abs(x - y) * a).sum() / max(a.sum() * 3, 1))
    wrap = d(frames[-1], frames[0])
    steps = [d(frames[i], frames[i + 1]) for i in range(len(frames) - 1)]
    return wrap, float(np.mean(steps))


def bleed_rgb(rgb: np.ndarray, alpha: np.ndarray, sigma: float = 6.0) -> np.ndarray:
    """Colour under the transparent edge taken from the nearest opaque pixels, so filtering doesn't darken it."""
    num = gauss(rgb * alpha[..., None], sigma)
    den = np.maximum(gauss(alpha, sigma), 1e-5)[..., None]
    fill = num / den
    return rgb * alpha[..., None] + fill * (1 - alpha[..., None])


def frame_alpha(frame: np.ndarray, still_blur: np.ndarray, alpha: np.ndarray, d0: float) -> np.ndarray:
    """The mask times how far this frame has really left the still at each pixel: what hasn't changed goes clear."""
    if d0 <= 0:
        return alpha
    dm = np.abs(gauss(frame, 1.5) - still_blur).max(axis=2)
    ramp = np.clip((gauss(dm, 1.0) - d0) / (d0 * 1.5), 0, 1)
    ramp = ramp * ramp * (3 - 2 * ramp)
    ramp = gauss(cv2.dilate(ramp, np.ones((3, 3), np.uint8)), 1.0)  # keep the soft rims of drops and ripples
    return alpha * np.clip(ramp * 1.15, 0, 1)


def parse_box(s: str) -> list:
    v = [int(float(x)) for x in s.split(",")]
    if len(v) != 4:
        sys.exit("--box wants x0,y0,x1,y1")
    return v


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--still", required=True, help="the painting (the same picture the game shows)")
    ap.add_argument("--clip", required=True, help="the Flow clip (video file) or a folder of frames")
    ap.add_argument("--out-dir", required=True)
    ap.add_argument("--name", default="overlay")
    ap.add_argument("--size", help="work at WxH instead of the still's own size (the game's painting size)")
    ap.add_argument("--fps", type=float, default=12.0, help="frames per second kept (default 12)")
    ap.add_argument("--src-fps", type=float, default=24.0, help="for a folder of frames: their rate")
    ap.add_argument("--max-seconds", type=float, default=10.0)
    ap.add_argument("--align", choices=["none", "translate", "affine"], default="affine")
    ap.add_argument("--no-stabilise", action="store_true", help="skip the per-frame shift correction")
    ap.add_argument("--measure", choices=["variance", "still", "both"], default="variance")
    ap.add_argument("--threshold", default="auto", help="motion (grey levels of fine detail) that counts as moving")
    ap.add_argument("--box", help="only x0,y0,x1,y1 (pixels of the still) may be in the mask")
    ap.add_argument("--region-mask", help="PNG, white where the overlay may appear")
    ap.add_argument("--keep", type=int, default=0, help="keep only the N biggest moving blobs (0 = all)")
    ap.add_argument("--min-area", type=float, default=0.0004, help="smallest blob kept, as a fraction of the picture")
    ap.add_argument("--close", type=int, default=6, help="join blobs closer than this many px")
    ap.add_argument("--grow", type=int, default=5, help="grow the mask by this many px before feathering")
    ap.add_argument("--feather", type=float, default=5.0, help="soft edge, Gaussian sigma in px")
    ap.add_argument("--fade-static", type=float, default=20.0,
                    help="inside the mask, pixels that differ from the still by less than this (grey levels) go transparent per frame; 0 = off")
    ap.add_argument("--lock-sigma", type=float, default=36.0, help="scale (px) of the colour lock to the still; 0 = off")
    ap.add_argument("--loop-fade", type=float, default=1.0, help="seconds of cross-fade that close the loop")
    ap.add_argument("--pingpong", action="store_true", help="play forwards then backwards instead of a cross-fade")
    ap.add_argument("--scale", type=float, default=1.0, help="shrink the overlay's pixels (0.5 = half size) to save memory")
    ap.add_argument("--max-sheet", type=int, default=8192, help="largest sprite sheet side in px")
    ap.add_argument("--debug-dir")
    args = ap.parse_args()

    still_im = Image.open(args.still).convert("RGB")
    if args.size:
        sw, sh = [int(v) for v in args.size.lower().split("x")]
        still_im = still_im.resize((sw, sh), Image.LANCZOS)
    still = np.asarray(still_im)
    H, W = still.shape[:2]
    print(f"still {W}x{H}; reading {args.clip}")
    frames = read_clip(args.clip, (W, H), args.fps, args.src_fps, args.max_seconds)
    if len(frames) < 8:
        sys.exit(f"only {len(frames)} frames read; need at least 8")
    print(f"  {len(frames)} frames at {args.fps:g} fps ({len(frames) / args.fps:.1f} s)")
    if args.pingpong is False and args.loop_fade * args.fps >= len(frames) / 2:
        print("  note: --loop-fade is over half the clip; it will be shortened", file=sys.stderr)

    info = align(frames, still, args.align, not args.no_stabilise)

    print("measuring motion")
    Mvar, Mdiff = motion_maps(frames, still)
    M = {"variance": Mvar, "still": Mdiff, "both": np.maximum(Mvar, Mdiff)}[args.measure]

    region = np.ones((H, W), np.float32)
    if args.box:
        x0, y0, x1, y1 = parse_box(args.box)
        region[:] = 0
        region[max(y0, 0):y1, max(x0, 0):x1] = 1
    if args.region_mask:
        rm = np.asarray(Image.open(args.region_mask).convert("L").resize((W, H), Image.BILINEAR), np.float32) / 255.0
        region *= (rm > 0.5)
    alpha, binm, (lo, hi, nblobs) = build_mask(M, args, region)
    cover = float((alpha > 0.5).mean()) * 100
    print(f"  threshold {lo:.2f} (blobs need a peak over {hi:.2f}); {nblobs} moving blobs; mask covers {cover:.1f}% of the picture")
    if cover < 0.01:
        sys.exit("the mask is empty: nothing moved more than the threshold (try --threshold lower, or check the clip)")
    if args.measure == "variance":
        # how much a plain compare with the still would have flagged outside the mask, for the report
        flagged = float(((gauss(Mdiff, 2.0) > lo) & (alpha < 0.01)).mean()) * 100
        print(f"  (comparing each frame with the still instead would flag {flagged:.1f}% of the picture outside the mask: Flow's softening)")

    if args.lock_sigma > 0:
        lock_colour(frames, still, alpha, args.lock_sigma)
    else:
        frames = [f.astype(np.float32) for f in frames]

    before = seam(frames, alpha)
    loop, fade = make_loop(frames, int(round(args.loop_fade * args.fps)), args.pingpong)
    after = seam(loop, alpha)
    print(f"  loop of {len(loop)} frames ({len(loop) / args.fps:.1f} s), {fade} frames cross-faded; "
          f"change over the wrap vs an ordinary step: {before[0] / max(before[1], 1e-6):.1f}x before, {after[0] / max(after[1], 1e-6):.1f}x after")

    sb = gauss(still.astype(np.float32), 1.5)
    alphas = [frame_alpha(f, sb, alpha, args.fade_static) for f in loop]
    union = np.max(np.stack(alphas), axis=0)
    # crop to where the overlay ever shows
    ys, xs = np.where(union > 1 / 255)
    pad = int(3 * args.feather) + 2
    x0, x1 = max(xs.min() - pad, 0), min(xs.max() + 1 + pad, W)
    y0, y1 = max(ys.min() - pad, 0), min(ys.max() + 1 + pad, H)
    cw, ch = int(x1 - x0), int(y1 - y0)
    sc = args.scale
    ow, oh = max(int(round(cw * sc)), 1), max(int(round(ch * sc)), 1)
    cols = max(1, min(len(loop), args.max_sheet // ow, int(np.ceil(np.sqrt(len(loop) * oh / ow)))))  # roughly square
    rows = -(-len(loop) // cols)
    if rows * oh > args.max_sheet:
        sys.exit(f"the overlay is {ow}x{oh} px a frame and {len(loop)} frames: the sheet would be {cols * ow}x{rows * oh}, over {args.max_sheet}. "
                 f"Use --scale (0.5 is a quarter of the memory), a lower --fps or a smaller --box")
    sheet = np.zeros((rows * oh, cols * ow, 4), np.uint8)
    for i, f in enumerate(loop):
        rgb = f[y0:y1, x0:x1]
        a_out = alphas[i][y0:y1, x0:x1]
        if sc != 1:
            rgb = cv2.resize(rgb, (ow, oh), interpolation=cv2.INTER_AREA)
            a_out = cv2.resize(a_out, (ow, oh), interpolation=cv2.INTER_AREA)
        rgb = bleed_rgb(rgb, a_out)
        r, c = divmod(i, cols)
        sheet[r * oh:(r + 1) * oh, c * ow:(c + 1) * ow, :3] = np.clip(rgb + 0.5, 0, 255).astype(np.uint8)
        sheet[r * oh:(r + 1) * oh, c * ow:(c + 1) * ow, 3] = np.clip(a_out * 255 + 0.5, 0, 255).astype(np.uint8)
    os.makedirs(args.out_dir, exist_ok=True)
    sheet_name = f"{args.name}_sheet.png"
    Image.fromarray(sheet, "RGBA").save(os.path.join(args.out_dir, sheet_name), optimize=True)
    meta = {
        "version": 1,
        "sheet": sheet_name,
        "still_size": [W, H],
        "offset": [int(x0), int(y0)],
        "region_size": [cw, ch],
        "frame_size": [ow, oh],
        "pixel_scale": sc,
        "frames": len(loop),
        "cols": cols,
        "rows": rows,
        "fps": args.fps,
        "loop": "pingpong" if args.pingpong else "crossfade",
        "crossfade_frames": fade,
        "per_frame_alpha": args.fade_static > 0,
        "source": {"clip": os.path.basename(args.clip.rstrip("/")), "threshold": round(lo, 3), "measure": args.measure, "align": info},
    }
    with open(os.path.join(args.out_dir, f"{args.name}.json"), "w") as fh:
        json.dump(meta, fh, indent=1)
    size_kb = os.path.getsize(os.path.join(args.out_dir, sheet_name)) / 1024
    print(f"wrote {args.out_dir}/{sheet_name} ({cols * ow}x{rows * oh}, {size_kb:.0f} KB) and {args.name}.json; region {cw}x{ch} at ({x0},{y0})")

    if args.debug_dir:
        write_debug(args.debug_dir, args.name, still, loop, alphas, alpha, M, (x0, y0, x1, y1), args.fps)


def write_debug(d: str, name: str, still: np.ndarray, loop: list, alphas: list, alpha: np.ndarray, M: np.ndarray, box: tuple, fps: float) -> None:
    os.makedirs(d, exist_ok=True)
    x0, y0, x1, y1 = box
    heat = np.clip(M / max(np.percentile(M, 99.5), 1e-3), 0, 1)
    heat8 = cv2.applyColorMap((heat * 255).astype(np.uint8), cv2.COLORMAP_INFERNO)[..., ::-1]
    Image.fromarray(heat8).save(os.path.join(d, f"{name}_motion.png"))
    Image.fromarray((alpha * 255).astype(np.uint8)).save(os.path.join(d, f"{name}_mask.png"))
    # animated preview: the overlay composited on the still, around the region, with some context
    m = 40
    cx0, cy0 = max(x0 - m, 0), max(y0 - m, 0)
    cx1, cy1 = min(x1 + m, still.shape[1]), min(y1 + m, still.shape[0])
    base = still.astype(np.float32)
    prev = []
    for f, fa in zip(loop, alphas):
        a = fa[..., None]
        comp = base * (1 - a) + f * a
        prev.append(Image.fromarray(np.clip(comp[cy0:cy1, cx0:cx1], 0, 255).astype(np.uint8)))
    prev[0].save(os.path.join(d, f"{name}_preview.webp"), save_all=True, append_images=prev[1:], duration=int(1000 / fps), loop=0, quality=80)
    # strip: still | frames at 1/4, 2/4, 3/4 of the loop
    sel = [Image.fromarray(np.clip(base[cy0:cy1, cx0:cx1], 0, 255).astype(np.uint8))] + [prev[int(len(prev) * q)] for q in (0.15, 0.4, 0.65)]
    w, h = sel[0].size
    k = min(1.0, 1000 / (w * len(sel)))
    strip = Image.new("RGB", (int(w * k) * len(sel), int(h * k)))
    for i, s in enumerate(sel):
        strip.paste(s.resize((int(w * k), int(h * k)), Image.LANCZOS), (i * int(w * k), 0))
    strip.save(os.path.join(d, f"{name}_strip.png"))
    print(f"debug images in {d}")


if __name__ == "__main__":
    main()
