#!/usr/bin/env python3
"""Summarise an FPS log made by scripts/debug/fps_logger.gd (F7 in the game).

    python tools/perf/fps_summary.py path/to/fps_2026-12-21_10-00-00.csv [--md]

Prints average fps, frame-time percentiles, the 1% and 0.1% lows, hitch counts, the worst places and what was
loading during hitches, then a plain-language verdict. Standard library only. Recipe: docs/recipes/fps-logging.md.
"""
import csv
import re
import sys
from collections import Counter, defaultdict

HITCH_MS = 33.4
BIG_MS = 50.0


def pct(sorted_vals, p):
    """Frame time at percentile p (0-100), nearest rank."""
    if not sorted_vals:
        return 0.0
    i = min(len(sorted_vals) - 1, max(0, int(round(p / 100.0 * (len(sorted_vals) - 1)))))
    return sorted_vals[i]


def low(sorted_ms, frac):
    """The 'N% low' in fps: 1000 / the average of the slowest `frac` of frames."""
    n = max(1, int(len(sorted_ms) * frac))
    worst = sorted_ms[-n:]
    return 1000.0 / (sum(worst) / len(worst))


def hitch_ms(path):
    """What counts as a hitch: 33.4 ms, or 1.35 times the length of a capped frame (cap in the file's first line, from
    2026-12-22; older files have none, so a median near 33 ms is taken as a 30 fps cap)."""
    with open(path) as f:
        m = re.search(r"cap (\d+)", f.readline())
    if m:
        return max(HITCH_MS, 1350.0 / int(m.group(1))) if int(m.group(1)) else HITCH_MS
    ms = sorted(r["frame_ms"] for r in load(path))
    return 45.0 if ms and 32.5 < pct(ms, 50) < 34.0 else HITCH_MS


def load(path):
    rows = []
    with open(path, newline="") as f:
        lines = [l for l in f if not l.startswith("#")]
    for r in csv.DictReader(lines):
        try:
            r["t"] = float(r["t"])
            r["frame_ms"] = float(r["frame_ms"])
        except (ValueError, TypeError, KeyError):
            continue
        rows.append(r)
    return rows


def cell(r):
    """A coarse place name: the scene plus Pip's 20 m grid square (the cell used for 'worst spots')."""
    try:
        return "%s @ %d,%d" % (r.get("scene") or "?", int(float(r["pip_x"]) // 20) * 20, int(float(r["pip_z"]) // 20) * 20)
    except (ValueError, TypeError, KeyError):
        return (r.get("scene") or "?")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        print(__doc__)
        return 1
    rows = load(args[0])
    limit = hitch_ms(args[0])
    # skip the first 2 seconds (start-up noise)
    rows = [r for r in rows if r["t"] >= 2.0] or rows
    if len(rows) < 10:
        print("Too few frames to say anything.")
        return 1
    ms = sorted(r["frame_ms"] for r in rows)
    dur = rows[-1]["t"] - rows[0]["t"]
    avg_ms = sum(ms) / len(ms)
    hitches = [r for r in rows if r["frame_ms"] > limit]
    big = [r for r in rows if r["frame_ms"] > BIG_MS]
    low1, low01 = low(ms, 0.01), low(ms, 0.001)

    print("FPS LOG SUMMARY: %s" % args[0])
    print("Length %d:%02d, %d frames" % (dur // 60, dur % 60, len(rows)))
    print("Average %.0f fps (%.1f ms/frame)" % (1000 / avg_ms, avg_ms))
    print("Frame time ms: median %.1f, 95th %.1f, 99th %.1f, 99.9th %.1f, worst %.1f" % (
        pct(ms, 50), pct(ms, 95), pct(ms, 99), pct(ms, 99.9), ms[-1]))
    print("1%% low %.0f fps, 0.1%% low %.0f fps" % (low1, low01))
    print("Hitches over %.0f ms: %d (%.1f per minute); over %.0f ms: %d" % (
        limit, len(hitches), len(hitches) / max(dur / 60, 0.01), BIG_MS, len(big)))

    # What was happening on hitch rows.
    by_load = Counter()
    for r in hitches:
        for part in (r.get("loading") or "").split("+"):
            by_load[part or "nothing recorded"] += 1
    if by_load:
        print("\nWhat was loading during hitches:")
        for k, v in by_load.most_common(6):
            print("  %-34s %d" % (k, v))

    # Worst spots: places with the most hitch time.
    spots = defaultdict(lambda: [0, 0.0, 0.0])
    for r in hitches:
        s = spots[cell(r)]
        s[0] += 1
        s[1] += r["frame_ms"]
        s[2] = max(s[2], r["frame_ms"])
    if spots:
        print("\nWorst spots (hitch count, worst frame):")
        for k, (n, tot, mx) in sorted(spots.items(), key=lambda kv: -kv[1][1])[:8]:
            print("  %-34s %3d hitches, worst %.0f ms" % (k, n, mx))

    # Slow stretches: sample rows (S) with low fps.
    slow = [r for r in rows if r.get("kind") == "S" and r.get("fps") and float(r["fps"]) < 40]
    if slow:
        print("\nSlow stretches (sampled fps under 40): %d of %d samples" % (
            len(slow), sum(1 for r in rows if r.get("kind") == "S")))
        slow.sort(key=lambda r: float(r["fps"]))
        for r in slow[:5]:
            print("  t=%.0fs %s fps, %s draws, %s objects, cover built %s pending %s" % (
                r["t"], r["fps"], r["draw_calls"], r["objects"], r.get("cover_built"), r.get("cover_pending")))

    # Is it steady slowness or spikes? Cost drivers: compare draw calls of slow vs fast frames.
    draws = [(float(r["draw_calls"]), r["frame_ms"]) for r in rows if r.get("draw_calls")]
    fast = [d for d, m in draws if m < 20]
    slowf = [d for d, m in draws if m >= 28]
    cpu_g = sorted(float(r["render_cpu_ms"]) for r in rows if r.get("render_cpu_ms") not in (None, ""))
    gpu_g = sorted(float(r["render_gpu_ms"]) for r in rows if r.get("render_gpu_ms") not in (None, ""))
    if cpu_g and gpu_g:
        print("\nRender time (sampled every 0.5 s): CPU median %.1f ms, GPU median %.1f ms, against a median frame of %.1f ms" % (
            pct(cpu_g, 50), pct(gpu_g, 50), pct(ms, 50)))
        print("  (if CPU + GPU is well under the frame, the rest is scripts, physics or waiting)")
    print("\nIn plain words:")
    if 1000 / avg_ms >= 55 and len(hitches) / max(dur / 60, 0.01) < 2:
        print("  Smooth: it holds about 60 fps with only occasional hitches.")
    elif limit > HITCH_MS and pct(ms, 50) < limit * 0.8:
        print("  Held at its frame cap, with stutters: %d frames took well over the cap's own length." % len(hitches))
    elif pct(ms, 50) > 25:
        print("  Steadily slow: most frames take over 25 ms, so it is a constant cost, not stutter.")
    else:
        print("  Mostly fine, with stutters: the 1%% low of %.0f fps is what you feel as hitches." % low1)
    if hitches:
        loading_share = sum(v for k, v in by_load.items() if k not in ("nothing recorded",)) / len(hitches)
        if loading_share > 0.5:
            print("  Over half of the hitches happen while something is loading (%s)." % by_load.most_common(1)[0][0])
        else:
            print("  Most hitches happen with nothing loading, so look at the scene itself (draw calls, objects).")
    if fast and slowf:
        print("  Slow frames average %.0f draw calls against %.0f in fast ones." % (
            sum(slowf) / len(slowf), sum(fast) / len(fast)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
