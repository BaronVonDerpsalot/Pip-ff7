# The nonsense library: Qwen3-TTS VoiceDesign, one batch per voice and mood.
import random, time
from pathlib import Path
import torch, soundfile as sf
from huggingface_hub import snapshot_download as d
from qwen_tts import Qwen3TTSModel as M
out = Path("/home/user/bab/out/lib"); out.mkdir(parents=True, exist_ok=True)
VOICE = {"tad": "A silly cartoon rooster: an old-timey country gentleman, creaky, twangy and odd, not a polished voice actor.",
         "firefly": "A tiny odd cartoon creature with a squeaky, breathy, quirky little voice, not a polished voice actor."}
MOOD = {"neutral": "Chattering away, very bouncy, uneven rhythm, pitch swooping up and down.",
        "happy": "Wildly excited and giddy, gabbling, laughing through the words, huge pitch jumps.",
        "surprised": "Astonished and flustered, yelping, stuttering, shooting high.",
        "sad": "Glum and mumbling, slow, sighing, voice sinking and wobbling."}
def gibber(rng):
    on = ["b","d","g","m","n","l","v","z","p","k","br","fl","gw","sn","y","w","h","th"]
    vo = ["a","o","u","i","e","oo","ee","ai","ou","ay"]; co = ["","","","m","n","l","b","p","k","ff","zz"]
    word = lambda: "".join(rng.choice(on)+rng.choice(vo)+rng.choice(co) for _ in range(rng.choice([1,2,2,3])))
    s = []
    for end in ["!", ",", ".", "?", "!"]:
        s.append(" ".join(word() for _ in range(rng.randint(2,4))) + end)
    return " ".join(s).capitalize()
m = M.from_pretrained(d("Qwen/Qwen3-TTS-12Hz-1.7B-VoiceDesign"), device_map="cpu", dtype=torch.float32)
rng = random.Random(5); torch.manual_seed(5)
for who, v in VOICE.items():
    for mood, how in MOOD.items():
        for k in range(3):
            if (out/f"{who}_{mood}_{k}.wav").exists(): gibber(rng); continue
            t = time.time(); text = gibber(rng)
            w, sr = m.generate_voice_design(text=text, instruct=v+" "+how, language="English", max_new_tokens=200)
            sf.write(out/f"{who}_{mood}_{k}.wav", w[0], sr); print(who, mood, k, round(len(w[0])/sr,1), round(time.time()-t), flush=True)
