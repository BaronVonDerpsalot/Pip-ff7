"""Takes a stray purple patch out of Tad's picture (Meshy painted one on the back of the strap; purple is the murk's).
python3 scratch/tad_look/repaint.py in.glb out.glb   Run between ready.py and tools/mangle_check/rebind.py."""
import io, json, struct, sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1:3]
raw = open(src, 'rb').read()
n = struct.unpack('<I', raw[12:16])[0]
js, body = json.loads(raw[20:20 + n]), raw[28 + n:]
views = js['bufferViews']
blobs = [body[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']] for v in views]
img = js['images'][0]
a = np.array(Image.open(io.BytesIO(blobs[img['bufferView']])).convert('RGB')).astype(int)
r, g, b = a[..., 0], a[..., 1], a[..., 2]
bad = (b > g - 6) & (r > g + 20) & (b > 50) & (r < 180)
grown = bad.copy()
for _ in range(3):
    grown[1:] |= grown[:-1].copy(); grown[:-1] |= grown[1:].copy()
    grown[:, 1:] |= grown[:, :-1].copy(); grown[:, :-1] |= grown[:, 1:].copy()
grown &= b > g - 14
a[grown] = (92, 51, 29)
print('repainted', int(grown.sum()), 'of', bad.size)
buf = io.BytesIO()
Image.fromarray(a.astype('uint8')).save(buf, 'PNG' if 'png' in img['mimeType'] else 'JPEG', **({} if 'png' in img['mimeType'] else {'quality': 92}))
blobs[img['bufferView']] = buf.getvalue()
out = b''
for v, blob in zip(views, blobs):
    v['byteOffset'], v['byteLength'] = len(out), len(blob)
    out += blob + b'\0' * (-len(blob) % 4)
js['buffers'][0]['byteLength'] = len(out)
t = json.dumps(js, separators=(',', ':')).encode()
t += b' ' * (-len(t) % 4)
open(dst, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28 + len(t) + len(out)) + struct.pack('<II', len(t), 0x4E4F534A) + t + struct.pack('<II', len(out), 0x004E4942) + out)
Image.fromarray(np.where(grown[..., None], [255, 0, 255], a).astype('uint8')).save('/tmp/tad_repaint.png')
