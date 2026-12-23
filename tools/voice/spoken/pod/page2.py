import json,base64,subprocess,os,re,html
R=json.load(open('r2.json'));os.makedirs('c2',exist_ok=True)
o=[];tab=[]
order=['bulratha','firefly','fennick','toad','mistle','teeterlow','pellicott','nutley','twitch','squirrel','well','general']
def clip(i,t):
  w=f'c2/{i}.wav';m=w[:-3]+'mp3'
  if not os.path.exists(w): subprocess.run(['python3','j.py','get',f'workspace/out/r2/{i}.cut.wav',w],check=True)
  subprocess.run(['ffmpeg','-v','error','-y','-i',w,'-af','loudnorm=I=-17:TP=-1.5','-ar','44100','-ac','1','-b:a','80k',m],check=True)
  t=re.sub(r'\[([^\]]*)\]',r'<i>\1</i>',html.escape(t));return f'<p>{t}</p><audio controls preload="none" src="data:audio/mpeg;base64,{base64.b64encode(open(m,"rb").read()).decode()}"></audio>'
P={'voice-zero/peter_yearsley.wav':'the narrator from round one','voice-zero/stuart_bell.wav':'the narrator from round one','voice-zero/caro_davy.wav':'the voice you picked, now with the drama turned up'}
for c in order:
  rs=[]
  for r in R:
    if r['char']==c and r['ref'] not in rs: rs.append(r['ref'])
  if not rs: continue
  o.append(f'<h2>{"The well" if c=="well" else "The general" if c=="general" else "Post-runner squirrel" if c=="squirrel" else c.capitalize()}</h2>')
  for n,x in enumerate(rs):
    q=[r for r in R if r['char']==c and r['ref']==x]
    for r in q: tab.append((c,'ABCD'[n],r['line'],{k:r['takes'][0][k] for k in('wer','gap','dur','f0','iqr','dyn')},len(r['takes'])))
    o.append(f'<section><h3>{c.capitalize()} {"ABCD"[n]}</h3><p class=n>{html.escape(P.get(q[0]["desc"],q[0]["desc"]))}</p>'+''.join(clip(r['best'],r['text']) for r in q)+'</section>')
h=open('page.py').read();css=re.search(r'<style>.*?</style>',h,re.S)[0]
open('page2.html','w').write('<!DOCTYPE html><html lang=en><head><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Pip FF7 voice auditions, round two</title>'+css+'</head><body><h1>Voice auditions, round two</h1><p class=n>Theatre rules. Most of these voices are invented from the description under the name, so they belong to nobody. The words were checked by software. The acting was not.</p>'+''.join(o)+'<footer>Built with Fish Audio. Bulratha and two others are based on LibriVox readers (public domain).</footer><script>document.addEventListener("play",e=>document.querySelectorAll("audio").forEach(a=>a!==e.target&&a.pause()),true)</script></body></html>')
for t in tab: print(*t)
print(os.path.getsize('page2.html'))
