import json,base64,subprocess,os,re,html
J={j['id']:j for j in json.load(open('aud.json'))};R=json.load(open('aud_res.json'))
g={}
for r in R: g.setdefault(r['id'].rsplit('_',1)[0],[]).append(r)
best={k:sorted(v,key=lambda r:(r['wer']>min(x['wer'] for x in v)+.05,-min(r['iqr'],16)))[0] for k,v in g.items()}
os.makedirs('clips',exist_ok=True)
acc={236:'Manchester',253:'Cardiff',266:'Irish',262:'Edinburgh',282:'Newcastle',258:'southern English',225:'southern English',276:'Oxford',270:'Yorkshire',287:'York',234:'Scottish',264:'Scottish',228:'southern English',257:'southern English',227:'Cumbria',256:'Birmingham',286:'Newcastle',226:'Surrey',281:'Edinburgh',245:'Dublin',269:'Newcastle'}
def src(ref):
  m=re.search(r'vctk/p(\d+)',ref)
  if m: return acc.get(int(m[1]),'London-ish')
  return {'peter':'old English narrator','stuar':'English narrator','caro_':'older English woman','merch':'acted merchant'}[re.sub(r'.*/','',ref)[:5]]
def clip(k):
  i=best[k]['id'];w=f'clips/{i}.wav';m=w[:-3]+'mp3'
  if not os.path.exists(w): subprocess.run(['python3','j.py','get',f'workspace/out/aud/{i}.wav',w],check=True)
  subprocess.run(['ffmpeg','-v','error','-y','-i',w,'-af','loudnorm=I=-17:TP=-1.5','-ar','44100','-ac','1','-b:a','80k',m],check=True)
  t=html.escape(J[i]['text']);t=re.sub(r'\[([^\]]*)\]',r'<i>\1</i>',t)
  return f'<p>{t}</p><audio controls preload="none" src="data:audio/mpeg;base64,{base64.b64encode(open(m,"rb").read()).decode()}"></audio>'
o=[]
def sec(t,n=''): o.append(f'<h2>{t}</h2>'+(f'<p class=n>{n}</p>' if n else ''))
def card(l,b): o.append(f'<section><h3>{l}</h3>{b}</section>')
sec('Firefly','Five voices, the same three lines each. She has a third of the script, so this pick matters most.')
for n,k in enumerate(['manchester','cardiff','athlone','edinburgh','newcastle']):
  ks=[f'firefly-{k}-{x}' for x in 'abc' if f'firefly-{k}-{x}' in best]
  if ks: card(f'Firefly {"ABCDE"[n]} · {src(J[best[ks[0]]["id"]]["ref"])}',''.join(clip(x) for x in ks))
sec('Everyone else','Plain human voices. The creature treatment (croak, size, echo) goes on after you pick.')
for k in best:
  if k.startswith(('firefly','stress')): continue
  c,n=k.rsplit('-',1); card(f'{c.capitalize()} {"ABC"[int(n)-1]} · {src(J[best[k]["id"]]["ref"])}',clip(k))
sec('Emotional stress test','None of this is in the game. Italics are the direction it was given.')
for k in best:
  if k.startswith('stress'): card(k[7:].replace('-',' ').capitalize(),clip(k))
open('page.html','w').write('''<!DOCTYPE html><html lang=en><head><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Pip FF7 voice auditions</title><style>
:root{color-scheme:light dark;--b:#f3f1e8;--c:#fffdf6;--t:#26302a;--m:#5f6d62;--l:#d6d6c4}@media(prefers-color-scheme:dark){:root{--b:#161d19;--c:#1f2823;--t:#e8ebe0;--m:#a3b0a5;--l:#35423a}}
body{margin:0 auto;max-width:640px;padding:20px 16px 60px;background:var(--b);color:var(--t);font:16px/1.5 system-ui,sans-serif}h1{font-size:26px;margin:0}h2{margin:36px 0 4px;font-size:21px}h3{margin:0 0 6px;font-size:16px}section{background:var(--c);border:1px solid var(--l);border-radius:10px;padding:14px;margin:12px 0}p{margin:8px 0}.n,i{color:var(--m)}i{font-size:14px}i::before{content:"("}i::after{content:")"}audio{width:100%;height:40px}footer{margin-top:32px;color:var(--m);font-size:14px}</style></head><body><h1>Voice auditions</h1><p class=n>Tell me your picks like "Firefly B, Toad A". First takes, straight off the machine. Nobody has listened to them yet.</p>'''+''.join(o)+'<footer>Built with Fish Audio. Reference voices: VCTK corpus (CC BY 4.0), Alba MacKenna (CC BY 4.0), LibriVox readers (public domain).</footer><script>document.addEventListener("play",e=>document.querySelectorAll("audio").forEach(a=>a!==e.target&&a.pause()),true)</script></body></html>')
for k,r in best.items(): print(k,r['id'][-1],r['wer'],r['f0'],r['iqr'],r['dur'],r['heard'][:70] if r['wer']>.12 else '')
print(os.path.getsize('page.html'))
