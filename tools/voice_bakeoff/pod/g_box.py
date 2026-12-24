from common import *
sys.path.insert(0,'/opt/src/DramaBox/src')
from inference_server import TTSServer
M='/workspace/m/';comp=M+'dramabox/dramabox-audio-components.safetensors'
which=sys.argv[1];ck=M+'dramabox/dramabox-dit-v1.safetensors' if which=='dramabox' else M+'laion/LAION-Box-Emotional-v0.7_best1_step850.safetensors'
t=TTSServer(checkpoint=ck,full_checkpoint=comp,gemma_root=M+'gemma4',device='cuda',compile_model=False)
def f(x,s,p,st): t.generate_to_file(prompt=x['box'],output=p,voice_ref=None if st=='design' else ref(x['ch'])[0],cfg_scale=2.5,stg_scale=1.5,duration_multiplier=1.1,seed=s,denoise_ref=False)
for a in sys.argv[2:]:
  st,n=a.split(':');run(jobs(st,which,int(n)),lambda x,s,p:f(x,s,p,st))
