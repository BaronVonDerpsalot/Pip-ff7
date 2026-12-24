import json,os,sys,time
D=json.load(open('/workspace/cases.json'));V=D['voices'];L=D['lines'];O='/workspace/out'
def ref(ch): p=f'/workspace/refs/{ch}.wav';return p,V[ch]['text']
def jobs(stage,model,n):
  "design: one demo speech per voice, no reference. lines: every line."
  d=f'{O}/{stage}/{model}';os.makedirs(d,exist_ok=True)
  items=[dict(V[c],id=c,ch=c) for c in V] if stage=='design' else [dict(x,desc=V[x['ch']]['desc'],accent=V[x['ch']]['accent']) for x in L]
  for s in range(n):
    for x in items:
      p=f"{d}/{x['id']}-{s}.wav"
      if not(os.path.exists(p) and os.path.getsize(p)>2000): yield x,1000+s*77,p
def run(it,fn):
  t=time.time();k=0
  for x,s,p in it:
    try: fn(x,s,p);k+=1
    except Exception as e: print('FAIL',p,repr(e)[:400],flush=True)
  print('MADE',k,round(time.time()-t),'s',flush=True)
