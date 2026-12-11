"""Turns a web export (../builds/web/site) into files a Claude artifact can serve: index.wasm and index.pck as
base64 .txt parts under 32 MiB, and an index.html whose fetch joins them again. How-to: docs/recipes/delivery.md,
"An artifact can host the web build".
    python3 tools/build/web_to_artifact.py <site dir> <out dir>
Then publish every file in <out dir> to the artifact, at most 64 MiB per publish call.
"""
import base64
import json
import pathlib
import shutil
import sys

PART = 22_000_000  # raw bytes per part; base64 makes it about 29.3 MB

PATCH = """<script>
// The two big files are served as base64 text in parts (an artifact file can be 32 MiB at most) and joined here on load.
(()=>{const PARTS=%s;const real=window.fetch.bind(window);
window.fetch=async(input,init)=>{const url=typeof input==='string'?input:input.url;const name=Object.keys(PARTS).find(k=>url.split('?')[0].endsWith(k));
if(!name)return real(input,init);const bufs=[];for(const p of PARTS[name]){const r=await real(p);if(!r.ok)return r;
const t=await r.text();const b=atob(t);const u=new Uint8Array(b.length);for(let i=0;i<b.length;i++)u[i]=b.charCodeAt(i);bufs.push(u);}
const blob=new Blob(bufs,{type:name.endsWith('.wasm')?'application/wasm':'application/octet-stream'});
return new Response(blob,{status:200,headers:{'Content-Type':blob.type,'Content-Length':String(blob.size)}});};})();
</script>
"""


def main(site: pathlib.Path, out: pathlib.Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("*.part*.txt"):
        old.unlink()
    parts = {}
    for name, prefix in (("index.wasm", "wasm"), ("index.pck", "pck")):
        data = (site / name).read_bytes()
        parts[name] = []
        for n, i in enumerate(range(0, len(data), PART)):
            part = f"{prefix}.part{n}.txt"
            (out / part).write_bytes(base64.b64encode(data[i:i + PART]))
            parts[name].append(part)
    for f in site.iterdir():
        if f.suffix in (".js", ".png"):
            shutil.copy(f, out / f.name)
    html = (site / "index.html").read_text()
    tag = '<script src="index.js"></script>'
    assert tag in html, "index.html no longer loads index.js the way this script expects"
    html = html.replace(tag, PATCH % json.dumps(parts) + tag, 1)
    html = html.replace("<title>Pip FF7</title>", '<title>Pip FF7 slice</title>\n<meta name="claude:search" content="A playable '
                        'test build of a small hand-painted adventure game. Walk a chibi creature through a marsh with an '
                        'on-screen stick or the keyboard. Browser game built with Godot.">', 1)
    (out / "index.html").write_text(html)
    for f in sorted(out.iterdir()):
        print(f"{f.stat().st_size:>12}  {f.name}")


if __name__ == "__main__":
    main(pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2]))
