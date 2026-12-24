from common import *
import soundfile as sf,torch
from voxcpm import VoxCPM
m=VoxCPM.from_pretrained('/workspace/m/voxcpm',load_denoiser=False)
def f(x,s,p,st):
  torch.manual_seed(s)
  if st=='design': w=m.generate(text=f"({x['desc']}. {x['style']}){x['text']}",cfg_value=2.0,inference_timesteps=20)
  else: w=m.generate(text=f"({x['accent']} accent, {x['style']}){x['text']}",reference_wav_path=ref(x['ch'])[0],cfg_value=2.0,inference_timesteps=20)
  sf.write(p,w,m.tts_model.sample_rate)
for a in sys.argv[1:]:
  st,n=a.split(':');run(jobs(st,'voxcpm2',int(n)),lambda x,s,p:f(x,s,p,st))
