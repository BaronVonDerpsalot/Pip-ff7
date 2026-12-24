"""How strongly each invented voice has an accent, by Voxlect. Needs /opt/src/voxlect (record.sh)."""
import glob, json, sys
import librosa, torch
sys.path.insert(0, '/opt/src/voxlect')
from src.model.dialect.whisper_dialect import WhisperWrapper
m = WhisperWrapper.from_pretrained('tiantiaf/voxlect-english-dialect-whisper-large-v3').to('cuda').eval()
N = ['East Asia', 'English', 'Germanic', 'Irish', 'North America', 'Northern Irish', 'Oceania', 'Other', 'Romance', 'Scottish', 'Semitic', 'Slavic', 'South African', 'Southeast Asia', 'South Asia', 'Welsh']
R = {}
for p in sorted(glob.glob('/workspace/out/try/*.wav')):
    if '-n' in p.rsplit('/', 1)[1]: continue
    y, _ = librosa.load(p, sr=16000, mono=True); y = torch.tensor(y / max(1e-6, abs(y).max()) * .8)[None, :240000].float().cuda()
    with torch.no_grad(): R[p] = dict(zip(N, (round(v, 3) for v in m(y, return_feature=True)[0].float().softmax(-1)[0].tolist())))
json.dump(R, open('/workspace/out/accent.json', 'w'))
