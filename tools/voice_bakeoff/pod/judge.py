"""Automatic listener: words (Whisper), swing (pitch and loudness range), accent and mood (Qwen2.5-Omni, yes/no odds)."""
from common import *
import glob,re,difflib,numpy as np,librosa,parselmouth,torch
st=sys.argv[1];Jf=f'{O}/judge_{st}.json';R=json.load(open(Jf)) if os.path.exists(Jf) else {}
from faster_whisper import WhisperModel
W=WhisperModel('/workspace/m/whisper',device='cuda',compute_type='float16')
from transformers import Qwen2_5OmniThinkerForConditionalGeneration as T,Qwen2_5OmniProcessor as P
m=T.from_pretrained('/workspace/m/omni',torch_dtype=torch.bfloat16,device_map='cuda',attn_implementation='sdpa').eval();pr=P.from_pretrained('/workspace/m/omni')
yes=[pr.tokenizer.encode(w)[0] for w in('Yes','yes')];no=[pr.tokenizer.encode(w)[0] for w in('No','no')]
@torch.inference_mode()
def ask(y,qs):
  ts=[pr.apply_chat_template([{'role':'system','content':[{'type':'text','text':'You are an expert voice and acting coach.'}]},{'role':'user','content':[{'type':'audio','audio':'x'},{'type':'text','text':q+' Answer only Yes or No.'}]}],add_generation_prompt=True,tokenize=False) for q in qs]
  ts=[t[0] if isinstance(t,list) else t for t in ts]
  i=pr(text=ts,audio=[y]*len(qs),return_tensors='pt',padding=True,padding_side='left',sampling_rate=16000).to('cuda').to(torch.bfloat16)
  l=m(**i).logits[:,-1].float();a=l[:,yes].logsumexp(-1);b=l[:,no].logsumexp(-1);return [round(v,3) for v in torch.sigmoid(a-b).tolist()]
norm=lambda s:re.sub(r"[^a-z ]","",s.lower().replace('-',' ')).split()
X={**{c:dict(V[c],id=c,ch=c,mood='lively and theatrical') for c in V},**{x['id']:x for x in L}}
t=time.time()
for p in sorted(glob.glob(f'{O}/{st}/*/*.wav')):
  k=p[len(f'{O}/{st}/'):-4]
  if k in R: continue
  try:
    x=X[k.split('/')[1].rsplit('-',1)[0]];ch=V[x['ch']]
    y,sr=librosa.load(p,sr=None,mono=True);pk=float(np.abs(y).max());y=y/max(pk,1e-6)*.8;y16=librosa.resample(y,orig_sr=sr,target_sr=16000)
    s,_=W.transcribe(y16,beam_size=3,language='en',condition_on_previous_text=False);h=' '.join(z.text.strip() for z in s)
    a,b=norm(x['text']),norm(h);match=sum(q.size for q in difflib.SequenceMatcher(None,a,b,autojunk=False).get_matching_blocks())/len(a)
    v=parselmouth.Sound(y.astype('float64'),sr).to_pitch(time_step=.01,pitch_floor=50,pitch_ceiling=600).selected_array['frequency'];v=v[v>0]
    e=20*np.log10(librosa.feature.rms(y=y)[0]+1e-6);e=e[e>e.max()-35]
    q=ask(y16[:16000*28],[f"Does this speaker have a clear {ch['accent']} accent in English?","Does this speaker sound like a native British or American English speaker?",f"Is this voice acting performed with this mood: {x['mood']}?","Does this sound like a real human actor rather than a computer voice?"])
    R[k]=dict(match=round(match,2),extra=len(b)-len(a),dur=round(len(y)/sr,1),f0=int(np.median(v)) if len(v) else 0,swing=round(float(12*np.log2(np.percentile(v,92)/np.percentile(v,8))),1) if len(v)>20 else 0,dyn=round(float(np.std(e)),1),accent=q[0],native=q[1],mood=q[2],human=q[3],heard=h)
    if len(R)%10==0: json.dump(R,open(Jf,'w'),ensure_ascii=False,indent=0);print(len(R),round(time.time()-t),flush=True)
  except Exception as e: print('FAIL',k,repr(e)[:300],flush=True)
json.dump(R,open(Jf,'w'),ensure_ascii=False,indent=0);print('JUDGED',len(R),round(time.time()-t),'s')
