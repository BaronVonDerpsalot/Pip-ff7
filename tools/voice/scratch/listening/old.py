# Three real old LibriVox voices (RPGForgeAI/librivox-character-voices, CC0 clips) cloned by Qwen3-TTS.
import json, random, sys, time
from pathlib import Path
import torch, soundfile as sf, requests
from huggingface_hub import snapshot_download as d
from qwen_tts import Qwen3TTSModel as M
sys.path.insert(0, str(Path(__file__).parent))
from lines import L
exec("def gibber" + (Path(__file__).parent/"lib.py").read_text().split("def gibber")[1].split("\nm = M.")[0].split('\nout = Path(')[0])
R = Path("/home/user/bab/out/old"); R.mkdir(parents=True, exist_ok=True)
GENTS = {"A": "data/V4rYQBnfIvvxZt0llbwS4.wav", "B": "data/t5O3B66P93KsDdy1DJ1MW.wav", "C": "data/Or8NycrzeTOXU5utQLHqT.wav"}
meta = {r["file_name"]: r for r in map(json.loads, open("/home/user/bab/olds/meta.jsonl"))}
m = M.from_pretrained(d("Qwen/Qwen3-TTS-12Hz-1.7B-Base"), device_map="cpu", dtype=torch.float32)
torch.manual_seed(3)
def gen(text, f, prompt, n):
    if f.exists(): return
    t = time.time(); w, sr = m.generate_voice_clone(text=text, language="English", voice_clone_prompt=prompt, max_new_tokens=n)
    sf.write(f, w[0], sr); print(f.name, round(len(w[0])/sr,1), round(time.time()-t), flush=True)
prompts = {}
for g, f in GENTS.items():
    ref = R/f"ref_{g}.wav"
    if not ref.exists():
        ref.write_bytes(requests.get("https://huggingface.co/datasets/RPGForgeAI/librivox-character-voices/resolve/main/"+f, timeout=60).content)
    prompts[g] = m.create_voice_clone_prompt(ref_audio=str(ref), ref_text=meta[f]["transcript"])
for g in GENTS:  # whole made-up lines first
    for i, who, _, made in L:
        if who == "tad": gen(made, R/f"line_{g}_{i}.wav", prompts[g], int(len(made)*2.2)+40)
for g in GENTS:  # then the library to chop
    rng = random.Random(21)
    for k in range(10): gen(gibber(rng), R/f"lib_{g}_{k:02}.wav", prompts[g], 160)
