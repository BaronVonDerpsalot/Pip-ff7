import glob,json,numpy as np,librosa,parselmouth,sys
from faster_whisper import WhisperModel
from concurrent.futures import ThreadPoolExecutor,ProcessPoolExecutor
def feat(f):
  try:
    y,sr=librosa.load(f,sr=None,mono=True)
    s=parselmouth.Sound(y.astype('float64'),sr);p=s.to_pitch(time_step=.01,pitch_floor=60,pitch_ceiling=450).selected_array['frequency'];v=p[p>0]
    fr=librosa.feature.rms(y=y,frame_length=2048,hop_length=512)[0]+1e-9;db=20*np.log10(fr)
    c=librosa.feature.spectral_rolloff(y=y,sr=sr,roll_percent=.99).max()
    h=s.to_harmonicity().values;h=h[h>-100]
    return dict(f=f.split('voices/')[1],sr=sr,dur=round(len(y)/sr,1),f0=round(float(np.median(v))),iqr=round(float(12*np.log2(np.percentile(v,90)/np.percentile(v,10))),1),snr=round(float(np.percentile(db,90)-np.percentile(db,5))),hnr=round(float(h.mean()),1),roll=int(c))
  except Exception as e: return dict(f=f,err=str(e)[:80])
if __name__=='__main__':
  fs=sorted(glob.glob('/workspace/voices/**/*.wav',recursive=True)); fs=[f for f in fs if '_enhanced' not in f]
  with ProcessPoolExecutor(12) as ex: R=list(ex.map(feat,fs,chunksize=4))
  m=WhisperModel('large-v3',device='cuda',compute_type='float16',num_workers=4)
  def tr(r):
    if 'err' in r: return r
    seg,i=m.transcribe('/workspace/voices/'+r['f'],beam_size=3);seg=list(seg)
    r.update(text=' '.join(s.text.strip() for s in seg),lang=i.language,lp=round(float(np.mean([s.avg_logprob for s in seg])) if seg else -9,2));return r
  with ThreadPoolExecutor(6) as ex: R=list(ex.map(tr,R))
  json.dump(R,open('/workspace/out/refs.json','w'),ensure_ascii=False);print(len(R))
