"""What was really heard in film.gd's recording: fits the six cut stems to the film's sound, second by second.
    python3 check.py /tmp/divide.avi /tmp/divide_shares.csv local_music/tracks/divide
The film drifts from the clock by a few samples in a minute and a half, so the high layers (guitar, other) read low towards
the end. The six were still locked to each other there: every one had the same lag when matched one at a time."""
import csv, subprocess, sys
import numpy as np
S = ["drums", "bass", "guitar", "piano", "other", "vocals"]; R = 11025
def ld(f, n=2): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", f, "-af", "pan=mono|c0=.5*c0+.5*c1" if n > 1 else "anull", "-ar", str(R), "-f", "f32le", "-"], capture_output=True).stdout, np.float32)
mix = ld(sys.argv[1]); X = np.array([ld(f"{sys.argv[3]}/{s}.ogg", 1 if s in S[:2] else 2) for s in S]); L = X.shape[1]
rows = list(csv.reader(open(sys.argv[2])))
# where the loop sits in the film: the lag where the whole band matches best, near the end
a = int(12 * R); w = mix[a:a + 6 * R]; F = np.fft.rfft(X[:3].sum(0)); W = np.fft.rfft(np.pad(w, (0, L - len(w))))
lag = int(np.argmax(np.fft.irfft(F * np.conj(W), L))); off = (lag - a) % L
print("film ends %.1f s, loop offset %.3f s" % (len(mix) / R, off / R)); print("time  heard: " + " ".join(f"{s:>6}" for s in S) + "   asked: ... cutoff")
g0 = 10 ** (-4 / 20)
for t in range(1, int(len(mix) / R) - 1):
    i = np.arange(t * R, (t + 1) * R); A = X[:, (i + off) % L].T
    g = np.linalg.lstsq(A, mix[i], rcond=None)[0] / g0
    r = min(rows, key=lambda q: abs(float(q[0]) - t - .5))
    err = np.sqrt(np.mean((mix[i] - A @ (g * g0)) ** 2)) / (np.sqrt(np.mean(mix[i] ** 2)) + 1e-9)
    print("%4d  %s | %s | %5s | rest %.2f %s" % (t, " ".join("%6.2f" % v for v in g), " ".join("%4.2f" % float(v) for v in r[2:8]), r[8], err, r[1]))
