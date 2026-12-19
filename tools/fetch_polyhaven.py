# Fetches Poly Haven (CC0) models as 1k glTF with a 512 px colour texture. Usage: python3 -I tools/fetch_polyhaven.py <out dir> <id> [<id> ...]
import json,sys,os,urllib.request
from PIL import Image
ids=sys.argv[2:]; out=sys.argv[1]
def get(u): return urllib.request.urlopen(urllib.request.Request(u,headers={'User-Agent':'pip-ff7-asset-fetch'}),timeout=60).read()
lic=[]
for i in ids:
    f=json.loads(get(f'https://api.polyhaven.com/files/{i}'))['gltf']['1k']['gltf']
    info=json.loads(get(f'https://api.polyhaven.com/info/{i}'))
    d=os.path.join(out,i); os.makedirs(d,exist_ok=True)
    g=json.loads(get(f['url']))
    for name,v in f['include'].items():
        if name.endswith('.bin'): open(os.path.join(d,name),'wb').write(get(v['url']))
        elif '_diff_' in name:
            p=os.path.join(d,i+'_diff.jpg'); open(p,'wb').write(get(v['url']))
            im=Image.open(p).convert('RGB').resize((512,512),Image.LANCZOS); im.save(p,quality=85)
    for im in g['images']: im['uri']=i+'_diff.jpg'
    g['images']=g['images'][:1] if False else g['images']
    for m in g['materials']:
        pb=m.get('pbrMetallicRoughness',{}); pb.pop('metallicRoughnessTexture',None); m.pop('normalTexture',None)
        m.pop('occlusionTexture',None)
    # keep only the diffuse image: drop other images/textures by remap
    keep=[t for t in g['textures'] if g['images'][t['source']]['uri'].endswith('_diff.jpg')]
    json.dump(g,open(os.path.join(d,i+'.gltf'),'w'))
    print(i,info['name'],info['polycount'],info['authors'],[x['uri'] for x in g['images']],len(g['textures']))
