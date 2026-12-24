"""On the card: invent each voice, then perform and check the whole script. Safe to run again: it carries on.

refs/<voice>.wav  the voice, speaking English in its accent      out/full/<key>.wav  the chosen take of each line
out/full.json     what was heard and how lively it was, per line
"""
import difflib, json, os, re, subprocess, sys, threading, time
from concurrent.futures import ThreadPoolExecutor as Pool
import librosa, numpy as np, ormsgpack, parselmouth, requests, soundfile as sf
from faster_whisper import WhisperModel

W = '/workspace'; J = json.load(open(f'{W}/jobs.json')); V = J['voices']
SHARE, OF = int(sys.argv[2]), int(sys.argv[3])  # which part of the script this card does
KNOWN = {r['f']: r for r in json.load(open(f'{W}/refs.json'))}
DEMO = "Now then! Sit down, the lot of you, and I will tell you how it happened. He ate it! The whole thing! And then, bless him, he said sorry to the plate."
ACTED = "[grand storytelling] Now then! Sit down, the lot of you, and I will tell you how it happened. [outraged, huge] He ate it! The whole thing! [melting into fondness] And then, bless him, he said sorry to the plate."
for d in ('refs', 'out/try', 'out/full', 'out/raw'): os.makedirs(f'{W}/{d}', exist_ok=True)
# on the processor: a 48 GB card has no room to spare beside the voice model
ears = WhisperModel('small.en', device='cpu', compute_type='int8', num_workers=3, cpu_threads=4)
LIMIT = float(sys.argv[1]) * 60 + time.time()

def tts(text, refs, seed, path, temp=.95):
    if os.path.exists(path) and os.path.getsize(path) > 2000: return path
    body = dict(text=text, references=[dict(audio=open(a, 'rb').read(), text=t) for a, t in refs], format='wav', streaming=False,
                seed=seed, max_new_tokens=1500, temperature=temp, top_p=.9, use_memory_cache='on')
    for _ in range(2):
        try:
            r = requests.post('http://127.0.0.1:8080/v1/tts', params={'format': 'msgpack'}, data=ormsgpack.packb(body), headers={'content-type': 'application/msgpack'}, timeout=300)
            if r.ok and len(r.content) > 2000: open(path, 'wb').write(r.content); return path
            print('TTS', path, r.status_code, r.text[:150], flush=True)
        except Exception as e: print('TTS', path, repr(e)[:150], flush=True)

plain = lambda s: re.sub(r'\s+', ' ', re.sub(r'\[[^\]]*\]', ' ', s)).strip()
NUM = {'1':'one','2':'two','3':'three','4':'four','5':'five','6':'six','7':'seven','8':'eight','9':'nine','15':'fifteen','20':'twenty','40':'forty','41':'fortyone','50':'fifty','300':'threehundred'}
words = lambda s: [NUM.get(w, w) for w in re.sub(r"[^a-z0-9 ]", "", s.lower().replace('-', ' ').replace('\u2014', ' ')).split()]
def hear(p):
    seg, _ = ears.transcribe(p, beam_size=3, language='en', word_timestamps=True, condition_on_previous_text=False)
    return [(n, w.start, w.end) for s in seg for w in (s.words or []) for n in words(w.word)]
# letters, not words, so that "Mothrag" heard as "moth rag" isn't a mistake
def match(a, b): return difflib.SequenceMatcher(None, ''.join(a), ''.join(b), autojunk=False).ratio()
def stats(y, sr):
    f = parselmouth.Sound(y.astype('float64'), sr).to_pitch(time_step=.01, pitch_floor=50, pitch_ceiling=600).selected_array['frequency']; f = f[f > 0]
    if len(f) < 12: return dict(f0=0, swing=0., dyn=0.)
    e = 20 * np.log10(librosa.feature.rms(y=y)[0] + 1e-6); e = e[e > e.max() - 35]
    return dict(f0=int(np.median(f)), swing=round(float(12 * np.log2(np.percentile(f, 92) / np.percentile(f, 8))), 1), dyn=round(float(np.std(e)), 1))
def off(f0, v): return max(0, 12 * np.log2(v['low'] / max(f0, 1)), 12 * np.log2(max(f0, 1) / v['high']))

# --- voices
def invent(name):
    v = V[name]
    if v['desc'][0] == '=' or v['desc'].startswith('voice-zero'): return
    got = []
    if v['native']:
        for s in range(4):
            p = tts(f"[{v['desc']}] {v['native']}", [], 70 + s, f'{W}/out/try/{name}-n{s}.wav')
            if p:
                for z in range(2): got.append(tts(f"[strong {v['accent']} accent] {ACTED}", [(p, v['native'])], z + 1, f'{W}/out/try/{name}-{s}{z}.wav'))
    else:
        got = [tts(f"[{v['desc']}, strong {v['accent']} accent] {ACTED}", [], 70 + s, f'{W}/out/try/{name}-{s}.wav') for s in range(8)]
    res = []
    for p in got:
        if not p: continue
        y, sr = librosa.load(p, sr=None, mono=True); x = stats(y, sr); x.update(p=p, match=round(match(words(DEMO), [w[0] for w in hear(p)]), 2)); res.append(x)
    return name, res

def refs():
    F = f'{W}/refs/picked.json'
    if os.path.exists(F): return json.load(open(F))
    with Pool(4) as ex: R = dict(x for x in ex.map(invent, V) if x)
    json.dump(R, open(f'{W}/out/try.json', 'w'))
    acc = {}
    try:
        print(subprocess.run([f'{W}/fish-speech/.venv/bin/python', f'{W}/accent.py'], capture_output=True, text=True, timeout=400).stderr[-600:], flush=True)
        acc = json.load(open(f'{W}/out/accent.json'))
    except Exception as e: print('NO ACCENT SCORES', repr(e)[:200], flush=True)
    WANT = {'French':'Romance','Italian':'Romance','Spanish':'Romance','Portuguese':'Romance','Romanian':'Romance','German':'Germanic','Austrian German':'Germanic','Swedish':'Germanic','Danish':'Germanic','Norwegian':'Germanic','Dutch':'Germanic','Polish':'Slavic','Russian':'Slavic','Irish':'Irish','Scottish':'Scottish','Welsh':'Welsh','Australian':'Oceania','American Southern':'North America'}
    picked = {}
    for n, res in R.items():
        v = V[n]
        for x in res:
            a = acc.get(x['p'], {}); native = sum(a.get(k, 0) for k in ('English', 'North America', 'Oceania')); want = WANT.get(v['accent'])
            x['accent'] = round(a.get(want, 0) if want else (1 - native if v['native'] else a.get('English', 0)), 2)
            x['score'] = round(min(x['swing'], 16) / 4 + x['dyn'] / 4 + 4 * x['accent'] - 30 * max(0, .95 - x['match']) - 1.2 * off(x['f0'], v), 2)
        res.sort(key=lambda x: -x['score'])
        if not res: print('NO VOICE', n, flush=True); continue
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', res[0]['p'], '-af', 'loudnorm=I=-20:TP=-2', '-ac', '1', '-ar', '44100', f'{W}/refs/{n}.wav'], check=True)
        picked[n] = res[0]; print('VOICE', n, {k: res[0][k] for k in ('f0', 'swing', 'dyn', 'match', 'accent', 'score')}, flush=True)
    json.dump(picked, open(F, 'w')); return picked
refs()
def ref(name):
    d = V[name]['desc']
    if d[0] == '=': return ref(d[1:])
    if d.startswith('voice-zero'): return [(f'{W}/voices/{d}', KNOWN[d]['text'])]
    return [(f'{W}/refs/{name}.wav', DEMO)]

# --- lines
R = json.load(open(f'{W}/out/full.json')) if os.path.exists(f'{W}/out/full.json') else {}
lock = threading.Lock(); done = [0, 0]
def cut(p, parts):
    y, sr = librosa.load(p, sr=None, mono=True); H = hear(p); want = [words(plain(t)) for t in parts]; flat = sum(want, []); m = {}
    for a, b, k in difflib.SequenceMatcher(None, flat, [h[0] for h in H], autojunk=False).get_matching_blocks():
        for i in range(k): m[a + i] = b + i
    loud = float(np.mean(y ** 2)); edges = []; i = 0
    for t in want[:-1]:
        i += len(t); l = [j for j in range(max(0, i - 4), i) if j in m]; r = [j for j in range(i, min(len(flat), i + 4)) if j in m]
        if not l or not r: edges.append(None); continue
        a, b = max(0, H[m[l[-1]]][2] - .15), H[m[r[0]]][1] + .15; b = max(b, a + .1)
        s = y[int(a * sr):int(b * sr)]; w = int(.03 * sr)
        if len(s) <= w: edges.append(None); continue
        e = np.convolve(s ** 2, np.ones(w) / w, 'same'); quiet = e < max(1e-8, loud * .006)
        # middle of the longest quiet stretch, or failing that the quietest point
        best, run, at = 0, 0, int(np.argmin(e))
        for k, q in enumerate(quiet):
            run = run + 1 if q else 0
            if run > best: best, at = run, k - run // 2
        edges.append((a + at / sr, best / sr))
    out = []
    for n in range(1, len(parts) - 1):
        A, B = edges[n - 1], edges[n]
        if not A or not B or B[0] - A[0] < .15: out.append(None); continue
        c, _ = librosa.effects.trim(y[int(A[0] * sr):int(B[0] * sr)], top_db=45, frame_length=1024, hop_length=256)
        pad = int(.03 * sr); c = np.concatenate([np.zeros(pad), c, np.zeros(pad)]).astype('float32'); f = int(.01 * sr)
        c[pad:pad + f] *= np.linspace(0, 1, f); c[-pad - f:-pad] *= np.linspace(1, 0, f); out.append((c, sr, min(A[1], B[1])))
    return out
def perform(b):
    v = V[b['voice']]; L = b['lines']; first = re.match(r'\[[^\]]*\]', L[0]['directed'])[0]; last = re.findall(r'\[[^\]]*\]', L[-1]['directed'])[-1]
    parts = [f"{first} {J['lead']}"] + [l['directed'] for l in L] + [f"{last} {J['tail']}"]
    text = f"[strong {v['accent']} accent, theatrical, projecting to the back row] " + ' [long pause] '.join(parts); name = L[0]['key']
    for s in range(4):
        need = [l for l in L if R.get(l['key'], {}).get('score', -99) < 0]
        if time.time() > LIMIT or (s >= 1 and not need): break
        p = tts(text, ref(b['voice']), s * 53 + 7, f'{W}/out/raw/{name}-{s}.wav')
        try: C = cut(p, parts) if p else []
        except Exception as e: print('CUT', name, repr(e)[:150], flush=True); C = []
        for l, c in zip(L, C):
            if c is None: continue
            y, sr, gap = c; q = f"{W}/out/raw/{l['key']}-{s}-c.wav"; sf.write(q, y, sr); h = [w[0] for w in hear(q)]; w = words(l['say'])
            x = dict(match=round(match(w, h), 2), gap=round(gap, 2), dur=round(len(y) / sr, 2), take=s, heard=' '.join(h), **stats(y, sr)); rate = len(l['say']) / max(.1, x['dur'])
            # under nought is a take to do again: wrong words, clipped edge, or an odd pace
            x['score'] = round(min(x['swing'], 16) / 16 + min(x['dyn'], 12) / 12 - 12 * max(0, .9 - x['match']) - (2.5 if gap < .05 else 0) - (2.5 if rate > 32 or (rate < 5 and len(l['say']) > 12) else 0) - .15 * off(x['f0'], v), 2)
            with lock:
                if x['score'] > R.get(l['key'], {}).get('score', -99): R[l['key']] = x; sf.write(f"{W}/out/full/{l['key']}.wav", y, sr)
    with lock:
        done[0] += 1; json.dump(R, open(f'{W}/out/full.json', 'w'), ensure_ascii=False)
        if done[0] % 5 == 0: print(f"{done[0]}/{len(todo)} runs, {len(R)} lines, {sum(x['score'] < 0 for x in R.values())} poor, {round((LIMIT - time.time()) / 60)} min left", flush=True)
todo = [b for b in J['blocks'] if any(R.get(l['key'], {}).get('score', -99) < 0 for l in b['lines'])]
# a run of everyone first, so that a short night still leaves something from each
n = {}; todo.sort(key=lambda b: (n.__setitem__(b['voice'], n.get(b['voice'], 0) + 1), n[b['voice']])[1])
todo = [b for i, b in enumerate(todo) if i % OF == SHARE]
with Pool(4) as ex: list(ex.map(perform, todo))
json.dump(R, open(f'{W}/out/full.json', 'w'), ensure_ascii=False)
subprocess.run(f'cd {W}/out/full && for f in *.wav; do [ -f ../ogg/$f.flac ] || (mkdir -p ../ogg; ffmpeg -v error -y -i $f -c:a flac ../ogg/$f.flac); done; cd {W}/out && tar cf full.tar ogg full.json try.json -C {W} refs', shell=True)
print('FINISHED', len(R), 'lines,', sum(x['score'] < 0 for x in R.values()), 'poor', flush=True)
