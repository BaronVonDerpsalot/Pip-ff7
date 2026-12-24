"""Accent trick: invent each voice speaking its own language, then clone that voice into English so the accent comes with it."""
from common import *
import soundfile as sf,torch,requests,ormsgpack
from concurrent.futures import ThreadPoolExecutor as TP
N=dict(
firefly="Alors, asseyez-vous, tous, je vais vous raconter comment c'est arrivé. Il l'a mangé ! Tout entier ! Et puis, le pauvre chéri, il a demandé pardon à l'assiette.",
mistle="Oh! Oh no. Mamma mia, sta succedendo di nuovo! Mi guardano tutti, tutti quanti! Va bene. Va tutto benissimo, ve lo giuro!",
fennick="Vierzig Jahre stehe ich nun auf diesem kleinen Podest! Vierzig! Und in all dieser Zeit, Posaune, haben Sie ein einziges Mal richtig gespielt. Aus Versehen!",
bulratha="Можете подойти. Нет. Ближе. Нет! Это уже слишком близко. Кто передвинул моё кресло? Ах, это был малыш. Ну что же, тогда пусть стоит там.",
toad="Nie. Nie, i na wszystko, co powiesz dalej, też nie. Oni tam mają trąbkę. Trąbkę! A ja planowałem sobie drzemkę.",
well="Ah. Una moneda. Qué maravilla. Otra moneda. ¿Y en qué me la voy a gastar? ¡Soy un agujero! Nadie me tira nunca una carta.",
teeterlow="Jag tittade upp, en enda gång. Där var en gren. Och ovanför den, en gren till! Den bara fortsatte! Jag var tvungen att sätta mig ner en liten stund.",
general="Stai pe loc. Ai fugit. Nimeni nu fuge de mine. V-am numărat, pe fiecare dintre voi. Înapoi la rând! Acum!")
def fish(t,p,s,R=[]):
  b=dict(text=t,references=R,format='wav',streaming=False,seed=s,max_new_tokens=1000,temperature=.9,top_p=.9,use_memory_cache='off')
  r=requests.post('http://127.0.0.1:8080/v1/tts',params={'format':'msgpack'},data=ormsgpack.packb(b),headers={'content-type':'application/msgpack'},timeout=300)
  if r.ok: open(p,'wb').write(r.content)
  else: print('FAIL',p,r.text[:200],flush=True)
for d in('native/v','native/d','design/voxnat','design/drnat','design/mixnat'): os.makedirs(f'{O}/{d}',exist_ok=True)
D={c:v['desc'].replace(', speaking English with','').split(' a strong')[0] for c,v in V.items()}
from voxcpm import VoxCPM
def vox():
  m=VoxCPM.from_pretrained('/workspace/m/voxcpm',load_denoiser=False);sr=m.tts_model.sample_rate
  for c in V:
    for s in(0,1):
      torch.manual_seed(50+s);p=f'{O}/native/v/{c}-{s}.wav';desc=V[c]['desc'].split(', speaking English')[0]+'.'+V[c]['desc'].split('accent',1)[1].lstrip('.')
      sf.write(p,m.generate(text=f"({desc}. {V[c]['style']}){N[c]}",cfg_value=2.0,inference_timesteps=10),sr)
      for z in(0,1):
        torch.manual_seed(z);sf.write(f'{O}/design/voxnat/{c}-{s}{z}.wav',m.generate(text=V[c]['text'],prompt_wav_path=p,prompt_text=N[c],reference_wav_path=p,cfg_value=2.0,inference_timesteps=10),sr)
    print(c,flush=True)
def one(a):
  c,s=a;p=f'{O}/native/d/{c}-{s}.wav';desc=V[c]['desc'].split(', speaking English')[0]+'.'+V[c]['desc'].split('accent',1)[1].lstrip('.')
  fish(f'[{desc}] '+N[c],p,70+s);R=[dict(audio=open(p,'rb').read(),text=N[c])];e=V[c]['fish'].split('] ',1)[1]
  fish(e,f'{O}/design/drnat/{c}-{s}0.wav',1,R)
t=time.time()
with TP(3) as e:
  h=e.submit(vox);list(e.map(one,[(c,s) for s in(0,1) for c in V]));h.result()
print('NATIVE DONE',round(time.time()-t))
