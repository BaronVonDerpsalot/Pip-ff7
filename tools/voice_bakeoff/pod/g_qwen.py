from common import *
import soundfile as sf,torch
from qwen_tts import Qwen3TTSModel
m=Qwen3TTSModel.from_pretrained('/workspace/m/qwenvd',device_map='cuda:0',dtype=torch.bfloat16)
def f(x,s,p):
  torch.manual_seed(s);w,sr=m.generate_voice_design(text=x['text'],language='English',instruct=f"{x['desc']}. Delivery: {x['style']}.");sf.write(p,w[0],sr)
for a in sys.argv[1:]:
  st,n=a.split(':');run(jobs(st,'qwen3',int(n)),f)
