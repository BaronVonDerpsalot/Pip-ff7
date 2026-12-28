"""Where on Tad each dot of his picture is, so things can be painted on him by place. (positions, base picture)"""
import io, json, struct
import numpy as np
from PIL import Image
GLB = 'assets/creatures/tad/tad_live.glb'
T = {5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}
W = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}

def load(size=None):
    raw = open(GLB, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]
    js, body = json.loads(raw[20:20 + n]), raw[28 + n:]
    def acc(i):
        a = js['accessors'][i]; v = js['bufferViews'][a['bufferView']]
        return np.frombuffer(body, T[a['componentType']], a['count'] * W[a['type']], v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(a['count'], -1)
    p = js['meshes'][0]['primitives'][0]
    pos, uv, tri = acc(p['attributes']['POSITION']).astype(float), acc(p['attributes']['TEXCOORD_0']).astype(float), acc(p['indices']).reshape(-1, 3).astype(int)
    if uv.max() > 2: uv = uv / 65535.0
    v = js['bufferViews'][js['images'][0]['bufferView']]
    pic = Image.open(io.BytesIO(body[v['byteOffset']:v['byteOffset'] + v['byteLength']])).convert('RGB')
    N = pic.width; at = np.full((N, N, 3), np.nan); q = uv * N - 0.5
    for t in tri:
        a, b, c = q[t]; lo = np.floor(np.min(q[t], 0) - 1.5).astype(int).clip(0, N - 1); hi = np.ceil(np.max(q[t], 0) + 1.5).astype(int).clip(0, N - 1)
        d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        u = ((b[1] - c[1]) * (X - c[0]) + (c[0] - b[0]) * (Y - c[1])) / d; w = ((c[1] - a[1]) * (X - c[0]) + (a[0] - c[0]) * (Y - c[1])) / d; z = 1 - u - w
        edge = 1.5 / max(np.sqrt(abs(d)), 1e-6)
        inside = (u > -edge) & (w > -edge) & (z > -edge); core = (u >= 0) & (w >= 0) & (z >= 0)
        cur = at[Y, X]; put = core | (inside & np.isnan(cur[..., 0]))
        cur[put] = (u[..., None] * pos[t[0]] + w[..., None] * pos[t[1]] + z[..., None] * pos[t[2]])[put]; at[Y, X] = cur
    return at, pic
