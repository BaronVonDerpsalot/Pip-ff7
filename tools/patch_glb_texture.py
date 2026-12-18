# Replaces the base colour image inside a .glb (kit models carry one embedded PNG) with a repainted PNG, keeping
# everything else: python3 -I tools/patch_glb_texture.py model.glb new_base.png
# After it, delete the model's extracted <model>_<name>_base.png and its .import and re-import, so Godot
# extracts the new one (recipes/pip-blender.md, "Commit the textures Godot extracts").
import json, struct, sys
src, png = sys.argv[1], sys.argv[2]
f = open(src, 'rb').read()
jl = struct.unpack('<I', f[12:16])[0]
j = json.loads(f[20:20 + jl])
bs = 20 + jl + 8
bin_ = f[bs:]
img = j['textures'][j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
bv_i = j['images'][img]['bufferView']
new = open(png, 'rb').read()
out = bytearray()
for i, bv in enumerate(j['bufferViews']):
    start = bv.get('byteOffset', 0)
    data = new if i == bv_i else bin_[start:start + bv['byteLength']]
    while len(out) % 4:
        out.append(0)
    bv['byteOffset'] = len(out)
    bv['byteLength'] = len(data)
    out += data
while len(out) % 4:
    out.append(0)
j['buffers'][0]['byteLength'] = len(out)
js = json.dumps(j, separators=(',', ':')).encode()
while len(js) % 4:
    js += b' '
total = 12 + 8 + len(js) + 8 + len(out)
open(src, 'wb').write(b'glTF' + struct.pack('<II', 2, total) + struct.pack('<I', len(js)) + b'JSON' + js +
                      struct.pack('<I', len(out)) + b'BIN\x00' + bytes(out))
print('patched', src, len(new), 'byte image')
