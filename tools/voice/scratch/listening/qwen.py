import sys, time
from pathlib import Path
import torch, soundfile as sf
from huggingface_hub import snapshot_download as d
from qwen_tts import Qwen3TTSModel as M
sys.path.insert(0, str(Path(__file__).parent))
from lines import L
out = Path("/home/user/bab/out/qwen"); out.mkdir(parents=True, exist_ok=True)
load = lambda n: M.from_pretrained(d("Qwen/Qwen3-TTS-12Hz-1.7B-"+n), device_map="cpu", dtype=torch.float32)
voices = {
 "tad": ("A warm Southern American gentleman in his forties, slow unhurried drawl, courtly, gentle good humour, expressive storytelling intonation.",
         "Wella now, hai dorra! Mu-leeve ah, sho vimmin' a vay lornin' fo bimmin' about."),
 "firefly": ("A young woman with a small, light, high voice. Dry, understated and wry, but warm and protective. Soft, close to the microphone.",
             "Mi tova shen. Nu pimmas ai vo ta lee, ond ai zist fay ut blaily.")}
torch.manual_seed(7)
vd = load("VoiceDesign"); t = time.time()
for who, (desc, ref) in voices.items():
    w, sr = vd.generate_voice_design(text=ref, instruct=desc, language="English")
    sf.write(out/f"ref_{who}.wav", w[0], sr); print("ref", who, len(w[0])/sr, time.time()-t, flush=True)
del vd
base = load("Base")
for who, (desc, ref) in voices.items():
    prompt = base.create_voice_clone_prompt(ref_audio=str(out/f"ref_{who}.wav"), ref_text=ref)
    for i, w_, text, made in L:
        if w_ != who: continue
        t = time.time()
        w, sr = base.generate_voice_clone(text=made, language="English", voice_clone_prompt=prompt, max_new_tokens=int(len(made)*2.2)+40)
        sf.write(out/f"{i}.wav", w[0], sr); print(i, round(len(w[0])/sr,1), "s in", round(time.time()-t), flush=True)
