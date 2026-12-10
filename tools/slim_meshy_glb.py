# Slims a Meshy .glb for the game: keeps mesh, rig and clips, drops the normal and metal/roughness maps
# (the toon fill ignores them) and shrinks the base colour.
# Usage: python3 -I tools/slim_meshy_glb.py in.glb out.glb 1024 [name]  (name labels the material and image; default mole)
# Recipe: docs/recipes/pip-blender.md, "Other characters".
import json,struct,io,sys
from PIL import Image
src,dst,size=sys.argv[1],sys.argv[2],int(sys.argv[3])
name=sys.argv[4] if len(sys.argv)>4 else 'mole'
f=open(src,'rb').read()
jl=struct.unpack('<I',f[12:16])[0]; j=json.loads(f[20:20+jl])
binstart=20+jl+8; bin_=f[binstart:]
# Meshy's "mixamo" rigs (account 2 on) name bones mixamorig:Spine etc.; give them the account-1 names the kit
# already uses (Spine02 lowest, Spine01, Spine top, neck, head_end), so bone builds, props and shared clips match.
MIXAMO_TO_KIT={'Spine':'Spine02','Spine1':'Spine01','Spine2':'Spine','Neck':'neck','HeadTop_End':'head_end'}
for n in j['nodes']:
    nm=n.get('name','')
    if nm.startswith('mixamorig:'):
        nm=nm[len('mixamorig:'):]; n['name']=MIXAMO_TO_KIT.get(nm,nm)
base_img=j['textures'][j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']
im=Image.open(io.BytesIO(bin_[j['bufferViews'][j['images'][base_img]['bufferView']].get('byteOffset',0):][:j['bufferViews'][j['images'][base_img]['bufferView']]['byteLength']]))
print('base image',im.size,im.mode)
im=im.convert('RGB').resize((size,size),Image.LANCZOS)
b=io.BytesIO(); im.save(b,'PNG',optimize=True); png=b.getvalue()
drop={j['images'][i]['bufferView'] for i in range(len(j['images']))}
out=bytearray(); remap={}
newviews=[]
for i,bv in enumerate(j['bufferViews']):
    if i in drop: continue
    data=bin_[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']]
    while len(out)%4: out.append(0)
    nb=dict(bv); nb['byteOffset']=len(out); out+=data; remap[i]=len(newviews); newviews.append(nb)
while len(out)%4: out.append(0)
imgview=len(newviews); newviews.append({'buffer':0,'byteOffset':len(out),'byteLength':len(png)}); out+=png
while len(out)%4: out.append(0)
for a in j['accessors']:
    if 'bufferView' in a: a['bufferView']=remap[a['bufferView']]
    if 'sparse' in a: raise SystemExit('sparse')
j['bufferViews']=newviews
j['images']=[{'bufferView':imgview,'mimeType':'image/png','name':name+'_base'}]
j['textures']=[{'source':0,**({'sampler':j['textures'][0]['sampler']} if 'sampler' in j['textures'][0] else {})}]
m=j['materials'][0]; m.pop('normalTexture',None); m['pbrMetallicRoughness']={'baseColorTexture':{'index':0},'metallicFactor':0.0,'roughnessFactor':1.0}
m['name']=name+'_body'
j['buffers']=[{'byteLength':len(out)}]
js=json.dumps(j,separators=(',',':')).encode()
while len(js)%4: js+=b' '
total=12+8+len(js)+8+len(out)
o=open(dst,'wb'); o.write(struct.pack('<III',0x46546C67,2,total)); o.write(struct.pack('<II',len(js),0x4E4F534A)); o.write(js); o.write(struct.pack('<II',len(out),0x004E4942)); o.write(out); o.close()
print('wrote',total/1e6,'MB')
