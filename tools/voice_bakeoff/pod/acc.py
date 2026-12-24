"""Second listener for accents: Voxlect (Whisper large-v3 trained on accented English). p = share given to the wanted family."""
import sys,json,glob,os,torch,librosa
sys.path.insert(0,'/opt/src/voxlect')
from src.model.dialect.whisper_dialect import WhisperWrapper
st=sys.argv[1];O='/workspace/out';F=f'{O}/acc_{st}.json';R=json.load(open(F)) if os.path.exists(F) else {}
m=WhisperWrapper.from_pretrained('tiantiaf/voxlect-english-dialect-whisper-large-v3').to('cuda').eval()
N=['East Asia','English','Germanic','Irish','North America','Northern Irish','Oceania','Other','Romance','Scottish','Semitic','Slavic','South African','Southeast Asia','South Asia','Welsh']
W=dict(firefly='Romance',mistle='Romance',well='Romance',general='Romance',fennick='Germanic',teeterlow='Germanic',bulratha='Slavic',toad='Slavic')
C=json.load(open('/workspace/cases.json'));ch={**{c:c for c in W},**{l['id']:l['ch'] for l in C['lines']}}
for p in sorted(glob.glob(f'{O}/{st}/*/*.wav')):
  k=p[len(f'{O}/{st}/'):-4]
  if k in R: continue
  try:
    y,_=librosa.load(p,sr=16000,mono=True);y=torch.tensor(y/max(1e-6,abs(y).max())*.8)[None,:16000*15].float().cuda()
    with torch.no_grad(): q=m(y,return_feature=True)[0].float().softmax(-1)[0].tolist()
    d=dict(zip(N,q));c=ch[k.split('/')[1].rsplit('-',1)[0]]
    f=d['Romance']+d['Germanic']+d['Slavic'];R[k]=dict(want=W[c],p=round(d[W[c]],3),foreign=round(f,3),nat=round(d['English']+d['North America']+d['Irish']+d['Oceania']+d['Scottish']+d['Welsh']+d['Northern Irish'],3),top=max(d,key=d.get),sexok=0)
  except Exception as e: print('FAIL',k,repr(e)[:300],flush=True)
json.dump(R,open(F,'w'));print('ACC',len(R))
