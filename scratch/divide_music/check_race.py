"""What was really heard in race.gd's recording: fits the cut stems to it, second by second, at the speed the band was playing.
    python3 check_race.py /tmp/race_a.avi /tmp/race_a.csv local_music/tracks/vespa 120.6"""
import csv, subprocess, sys
import numpy as np
S = ["drums", "bass", "guitar", "piano", "other"]; R = 11025; N = R // 2
def ld(f, n): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-af", "pan=mono|c0=.5*c0+.5*c1" if n > 1 else "anull", "-ar", str(R), "-f", "f32le", "-"], capture_output=True).stdout, np.float32)
mix = ld(sys.argv[1], 2); X = np.array([ld(f"{sys.argv[3]}/{s}.ogg", 1 if s in S[:2] else 2) for s in S]); L = X.shape[1]; b = 60 / float(sys.argv[4])
rows = [r for r in csv.reader(open(sys.argv[2])) if r[1] == "vespa"]; T = np.array([float(r[0]) for r in rows]); lag0 = None
print("time  heard: " + " ".join(f"{s:>6}" for s in S) + "   asked, tempo, cutoff")
for t in np.arange(T[0] + 1, T[-1] - 1, 1.0):
    k = np.nonzero((T >= t) & (T < t + .5))[0]
    if len({tuple(rows[i][2:8]) for i in k}) != 1: continue        # something was changing
    r = rows[k[0]]; tempo = float(r[7].split()[1]); w = mix[int(t * R):int(t * R) + N]
    at = float(r[8].split()[1]) * b * R + (t - T[k[0]]) * tempo * R
    best = None
    for lag in (range(-1600, 1600, 4) if lag0 is None else range(lag0 - 200, lag0 + 201, 2)):
        p = at + lag + np.arange(N) * tempo; j = p.astype(int); f = p - j
        A = (X[:, j % L] * (1 - f) + X[:, (j + 1) % L] * f).T
        g, *_ = np.linalg.lstsq(A, w, rcond=None); e = np.sqrt(np.mean((w - A @ g) ** 2) / (np.mean(w ** 2) + 1e-12))
        if best is None or e < best[0]: best = (e, lag, g)
    lag0 = best[1] if best[0] < .6 else None
    print("%5.1f  %s | %s | rest %.2f lag %d ms" % (t, " ".join("%6.2f" % (v / 10 ** (-4 / 20)) for v in best[2]), " ".join(r[2:8] + r[9:]), best[0], best[1] * 1000 / R))
