"""Reads a character's mesh and weights from its .glb, and writes changed weights (and joints) back in place."""
import json, struct
import numpy as np

TYPES = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
WIDTH = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}


class Glb:
    def __init__(self, path):
        self.path = path
        raw = open(path, 'rb').read()
        n = struct.unpack('<I', raw[12:16])[0]
        self.j = json.loads(raw[20:20 + n])
        self.bin = bytearray(raw[28 + n:])
        prim = self.j['meshes'][0]['primitives'][0]
        at = prim['attributes']
        self.pos = self.view(at['POSITION'])
        self.tri = self.view(prim['indices']).reshape(-1, 3).astype(int)
        self.joints = self.view(at['JOINTS_0'])
        self.weights = self.view(at['WEIGHTS_0'])
        skin = self.j['skins'][0]
        self.names = [self.j['nodes'][i]['name'] for i in skin['joints']]
        self.ibm = self.view(skin['inverseBindMatrices'])   # 16 numbers, column by column

    def view(self, accessor):
        """The accessor's numbers, as a window on the file: writing to it changes the file."""
        a = self.j['accessors'][accessor]
        v = self.j['bufferViews'][a['bufferView']]
        t = np.dtype(TYPES[a['componentType']])
        w = WIDTH[a['type']]
        start = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        assert v.get('byteStride', t.itemsize * w) == t.itemsize * w, 'interleaved'
        out = np.frombuffer(self.bin, dtype=t, count=a['count'] * w, offset=start)
        return out.reshape(-1, w) if w > 1 else out

    def dense(self):
        """Vertices by bones, each row adding up to 1."""
        w = self.weights.astype(float)
        if self.weights.dtype != np.float32:
            w /= np.iinfo(self.weights.dtype).max
        d = np.zeros((len(self.pos), len(self.names)))
        for k in range(4):
            np.add.at(d, (np.arange(len(d)), self.joints[:, k]), w[:, k])
        return d / np.maximum(d.sum(1, keepdims=True), 1e-9)

    def set_dense(self, d):
        top = np.argsort(-d, axis=1)[:, :4]
        w = np.take_along_axis(d, top, 1)
        w /= w.sum(1, keepdims=True)
        top = np.where(w > 0, top, 0)
        if self.weights.dtype != np.float32:
            w = np.round(w * np.iinfo(self.weights.dtype).max)
        self.joints[:] = top
        self.weights[:] = w

    def weld(self):
        """For each vertex, the number of the spot it is at: seams split one spot into several vertices."""
        _, spot = np.unique(np.round(self.pos, 5), axis=0, return_inverse=True)
        return spot.reshape(-1)

    def save(self, path=None):
        js = json.dumps(self.j, separators=(',', ':')).encode()
        js += b' ' * (-len(js) % 4)
        with open(path or self.path, 'wb') as f:
            f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(js) + len(self.bin)))
            f.write(struct.pack('<II', len(js), 0x4E4F534A) + js)
            f.write(struct.pack('<II', len(self.bin), 0x004E4942) + self.bin)
