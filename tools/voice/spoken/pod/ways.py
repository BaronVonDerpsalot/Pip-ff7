"""On the card: performs test.json (from ways_jobs.py), three tries each, and keeps the one nearest its pitch range and words."""
import json,os,re,sys,time
sys.argv=['record.py','0','0','1']
src=open('/workspace/record.py').read().split('# --- voices')[0];exec(src)
T=json.load(open(f'{W}/test.json'));os.makedirs(f'{W}/out/t2',exist_ok=True)
def go(a):
    i,x=a;best=None
    for s in range(3):
        p=tts(f"[strong {x['accent']} accent] {x['directed']}",[(x['wav'],x['words'])],s+11,f'{W}/out/t2/{i}-{s}.wav',.9)
        if not p: continue
        y,sr=librosa.load(p,sr=None,mono=True);q=stats(y,sr);q.update(i=i,s=s,match=round(match(words(x['say']),[w[0] for w in hear(p)]),2));o=off(q['f0'],dict(low=x['lo'],high=x['hi']))
        q['score']=round(-o/2-20*max(0,.95-q['match'])+min(q['swing'],14)/14,2);print(x['who'],x['how'],q,flush=True)
        if not best or q['score']>best['score']: best=q
    return best
with Pool(4) as ex: R=list(ex.map(go,enumerate(T)))
json.dump(R,open(f'{W}/out/t2.json','w'));print('DONE',flush=True)
