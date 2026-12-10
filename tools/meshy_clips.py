# Packs Meshy animation clips bought on one rig into one small .glb: the first clip's rig and mesh (untextured,
# so it doubles as a grey stand-in) plus every clip's animation, renamed. Bones get the kit's names, as
# slim_meshy_glb.py gives them. KitCreature retargets these clips onto any biped in the kit at load.
# Usage: python3 -I tools/meshy_clips.py out.glb idle=idle.glb hit=hit.glb ...
# Every clip must come from the same rig (one rig_model task), so the node lists match.
# Recipe: docs/recipes/pip-blender.md, "The creature kit".
import json, struct, sys

MIXAMO_TO_KIT = {'Spine': 'Spine02', 'Spine1': 'Spine01', 'Spine2': 'Spine', 'Neck': 'neck', 'HeadTop_End': 'head_end'}


def read(path):
    f = open(path, 'rb').read()
    jl = struct.unpack('<I', f[12:16])[0]
    j = json.loads(f[20:20 + jl])
    b = f[20 + jl + 8:]
    return j, b


def view_bytes(j, b, view):
    bv = j['bufferViews'][view]
    o = bv.get('byteOffset', 0)
    return b[o:o + bv['byteLength']]


out_path = sys.argv[1]
pairs = [a.split('=', 1) for a in sys.argv[2:]]
base, base_bin = read(pairs[0][1])
names = [n.get('name') for n in base['nodes']]

# Rebuild the buffer from the views the base keeps (everything but its images), then append each clip.
out = bytearray()
views = []
remap = {}
image_views = {im['bufferView'] for im in base.get('images', []) if 'bufferView' in im}


def add_view(data, src):
    while len(out) % 4:
        out.append(0)
    v = {k: val for k, val in src.items() if k not in ('byteOffset', 'buffer')}
    v['buffer'] = 0
    v['byteOffset'] = len(out)
    v['byteLength'] = len(data)
    out.extend(data)
    views.append(v)
    return len(views) - 1


for i, bv in enumerate(base['bufferViews']):
    if i in image_views:
        continue
    remap[i] = add_view(view_bytes(base, base_bin, i), bv)
for a in base['accessors']:
    if 'bufferView' in a:
        a['bufferView'] = remap[a['bufferView']]
    if 'sparse' in a:
        raise SystemExit('sparse accessors not handled')
base['bufferViews'] = views
for key in ('images', 'textures', 'samplers'):
    base.pop(key, None)
for m in base.get('materials', []):
    m.pop('normalTexture', None)
    m.pop('emissiveTexture', None)
    m.pop('occlusionTexture', None)
    m['pbrMetallicRoughness'] = {'baseColorFactor': [0.6, 0.6, 0.6, 1.0], 'metallicFactor': 0.0, 'roughnessFactor': 1.0}

anims = []
for clip_name, path in pairs:
    j, b = read(path)
    if [n.get('name') for n in j['nodes']] != names:
        raise SystemExit(f'{path}: not the same rig as {pairs[0][1]}')
    if len(j.get('animations', [])) != 1:
        raise SystemExit(f'{path}: expected one animation, found {len(j.get("animations", []))}')
    anim = j['animations'][0]
    acc_map = {}
    for s in anim['samplers']:
        for key in ('input', 'output'):
            ai = s[key]
            if ai not in acc_map:
                acc = dict(j['accessors'][ai])
                acc['bufferView'] = add_view(view_bytes(j, b, acc['bufferView']), j['bufferViews'][acc['bufferView']])
                base['accessors'].append(acc)
                acc_map[ai] = len(base['accessors']) - 1
            s[key] = acc_map[ai]
    # Scale keys fight the bone builds and carry nothing in Meshy's clips; drop them.
    keep = [c for c in anim['channels'] if c['target']['path'] != 'scale']
    anim['channels'] = keep
    anim['name'] = clip_name
    anims.append(anim)
base['animations'] = anims

for n in base['nodes']:
    nm = n.get('name', '')
    if nm.startswith('mixamorig:'):
        nm = nm[len('mixamorig:'):]
        n['name'] = MIXAMO_TO_KIT.get(nm, nm)

while len(out) % 4:
    out.append(0)
base['buffers'] = [{'byteLength': len(out)}]
js = json.dumps(base, separators=(',', ':')).encode()
while len(js) % 4:
    js += b' '
total = 12 + 8 + len(js) + 8 + len(out)
with open(out_path, 'wb') as o:
    o.write(struct.pack('<III', 0x46546C67, 2, total))
    o.write(struct.pack('<II', len(js), 0x4E4F534A))
    o.write(js)
    o.write(struct.pack('<II', len(out), 0x004E4942))
    o.write(out)
print('wrote', out_path, round(total / 1e6, 2), 'MB,', len(anims), 'clips:', ', '.join(a['name'] for a in anims))
