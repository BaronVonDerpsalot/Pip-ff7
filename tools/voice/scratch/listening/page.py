import base64, html, json, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from lines import L
R = Path("/home/user/bab")
def mp3(src, raw=False):
    inp = (["-f","f32le","-ar","48000","-ac","1"] if raw else []) + ["-i", str(src)]
    b = subprocess.run(["ffmpeg","-loglevel","error",*inp,"-af","loudnorm=I=-18:TP=-2","-ar","44100","-ac","1","-b:a","96k","-f","mp3","-"],capture_output=True,check=True).stdout
    return "data:audio/mpeg;base64," + base64.b64encode(b).decode()
A = {i: [mp3(R/f"out/now/{i}.wav"), mp3(R/f"out/qwen/{i}.wav"), mp3(R/f"out/be/{i}.f32", True), mp3(R/f"out/mid2/{i}.wav")] for i,*_ in L}
names = ["What we have now", "1. Voice model (Qwen3-TTS)", "2. Babble Engine", "3. Middle ground, take two"]
GENTS = {"A": "Old gent A", "B": "Old gent B", "C": "Old gent C"}
for g in GENTS:
    A["ref_"+g] = [mp3(R/f"out/old/ref_{g}.wav")]
    for i,w,*_ in L:
        if w == "tad":
            A[f"{g}_{i}"] = [mp3(R/f"out/old/line_{g}_{i}.wav"), mp3(R/f"out/mid2/{g}_{i}.wav")]
chat = lambda g, v: " ".join(f"{g}_{i}:{v}" if w == "tad" else f"{i}:3" for i,w,*_ in L)
old = "".join(f'<li><p><b>{n}</b></p><div><button data-i="ref_{g}" data-v="0">▶ The real reader</button>'
    f'<button data-seq="{chat(g,0)}">▶ Chat, whole lines</button><button data-seq="{chat(g,1)}">▶ Chat, chopped</button></div></li>' for g,n in GENTS.items())
rows = "".join(f'<li><p><b>{w.title()}</b> {html.escape(t)}</p><div>' + "".join(
    f'<button data-i="{i}" data-v="{v}">▶ {n}</button>' for v,n in enumerate(["Now","1","2","3"])) + '</div></li>' for i,w,t,_ in L)
page = f'''<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Babble listening test</title><meta name="claude:search" content="A listening page comparing three kinds of gibberish game voices for a rooster and a firefly. Press play on each line, or play the whole chat in one style.">
<style>:root{{--bg:#f6f1e7;--fg:#2b2620;--card:#fff;--line:#d8cfbd;--hi:#b4541f}}@media(prefers-color-scheme:dark){{:root{{--bg:#1d1b18;--fg:#ece5d8;--card:#292622;--line:#47413a;--hi:#f0954f}}}}
body{{margin:0;padding:20px;background:var(--bg);color:var(--fg);font:16px/1.45 system-ui,sans-serif}}main{{max-width:640px;margin:auto}}
h1{{font-size:1.4rem}}h2{{font-size:1.15rem;margin-top:24px}}ul{{list-style:none;padding:0}}li{{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:10px 14px;margin:10px 0}}p{{margin:4px 0 8px}}
div{{display:flex;gap:8px;flex-wrap:wrap}}button{{font:inherit;color:var(--fg);background:var(--bg);border:1px solid var(--line);border-radius:8px;padding:8px 14px;cursor:pointer}}button.on{{background:var(--hi);color:var(--bg);border-color:var(--hi)}}</style></head>
<body><main><h1>Babble listening test: Tad and Firefly</h1>
<h2>New: grizzled old Tads</h2><p>Three real older readers, copied by Qwen. In the chats, Firefly is her take 3. "Whole lines" is one made-up sentence per line; "chopped" is jumbled snippets.</p><ul>{old}</ul><button id="stop">■ Stop</button>
<h2>Earlier rounds</h2><p>The words shown are what each line means. You should hear only gibberish.</p>
<p><b>Play the whole chat</b></p><div>{"".join(f'<button data-all="{v}">▶ {n}</button>' for v,n in enumerate(names))}</div>
<p><b>Or compare line by line</b> (Now, 1 = voice model, 2 = Babble Engine, 3 = one voice model voice, chopped and jumbled)</p><ul>{rows}</ul></main>
<script>const A={json.dumps(A)},ids={json.dumps([l[0] for l in L])},p=new Audio();let run=0,on=null;
function mark(b){{on&&on.classList.remove('on');on=b;b&&b.classList.add('on')}}
function play(i,v){{p.src=A[i][v];return p.play().catch(()=>{{}})}}
document.addEventListener('click',e=>{{const b=e.target.closest('button');if(!b)return;const me=++run;p.pause();p.onended=null;
if(b.id==='stop')return mark(null);mark(b);
const q=b.dataset.seq?b.dataset.seq.split(' ').map(x=>x.split(':')):b.dataset.all!==undefined?ids.map(i=>[i,b.dataset.all]):null;
if(q){{let k=0;const next=()=>{{if(me!==run)return;if(k>=q.length)return mark(null);play(q[k][0],+q[k++][1])}};p.onended=()=>setTimeout(next,350);next()}}
else{{p.onended=()=>mark(null);play(b.dataset.i,+b.dataset.v)}}}})</script></body></html>'''
(R/"page.html").write_text(page)
