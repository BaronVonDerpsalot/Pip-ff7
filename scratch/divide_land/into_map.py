"""Adds the picked landscape to data/town_maps/divide.json, as entries of its own.  python3 scratch/divide_land/into_map.py
The drawn map's own lines stay as they are, byte for byte: it is never baked again (docs/recipes/divide-quest.md). Run it again after changing LAND here."""
import json, re
MAP = "data/town_maps/divide.json"
def smooth(p, closed):
    n = len(p); out = []
    for i in range(n if closed else n-1):
        b, c = p[i], p[(i+1) % n]; a = p[i-1] if closed or i else b; d = p[(i+2) % n] if closed or i+2 < n else c
        for k in range(8):
            t = k/8; out.append([round(.5*(2*b[j]+(c[j]-a[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t+(3*b[j]-a[j]-3*c[j]+d[j])*t**3), 2) for j in (0, 1)])
    return out + ([] if closed else [p[-1]])
def blob(x, y, rx, ry): return [[x+rx*a, y+ry*b] for a, b in ((-1, 0), (-.6, -.75), (.1, -1), (.8, -.55), (1, .1), (.6, .8), (-.1, 1), (-.75, .6))]
def shape(id, layer, name, pts, **more): return {"id": id, "layer": layer, "name": name, "h": 0, "late": True, **more, "line": smooth(pts, True)}
def way(id, name, kind, w, pts, **more): return {"id": id, "name": name, "kind": kind, "w": w, "open": "", "up": 0, "late": True, **more, "line": smooth(pts, False)}
SHAPES = [
  shape("estuary", "water", "The estuary", [[-40, 128], [-16, 125], [2, 127], [9, 140], [10, 160], [13, 180], [18, 196], [27, 206], [23, 218], [30, 236], [20, 262], [-10, 290], [-40, 290]]),
  shape("estmud", "mud", "Estuary mud", [[11, 140], [4, 152], [1, 170], [0, 190], [4, 208], [12, 220], [22, 238], [32, 236], [25, 218], [29, 206], [20, 195], [15, 180], [12, 160], [13, 146]]),
  shape("estfar", "mud", "Far estuary mud", [[-34, 140], [-14, 142], [-10, 165], [-11, 195], [-9, 225], [-20, 250], [-40, 250]]),
  shape("isle1", "land", "Reed isle", blob(5, 161, 3.2, 5.5)), shape("isle2", "land", "Reed isle", blob(6, 184, 3.8, 5)), shape("isle3", "land", "Reed isle", blob(14, 208, 4.6, 4)),
  shape("lily", "pond", "Lily Pond", [[159, 62], [164, 56], [172, 55], [178, 59], [180, 67], [176, 75], [168, 78], [160, 75], [157, 68]], h=1.12),
  shape("pool", "pond", "Waterfall Pool", [[111, 8], [115, 2], [120.5, 0], [125.5, 1], [127.6, 6], [126, 12], [122, 16.5], [116, 17], [111.5, 13]], h=1.12),
  {**shape("cliff", "cliff", "The Broken Bluff", [[133, -27], [132, -14], [131.5, -4], [132.5, 5], [137, 13], [147, 17], [158, 15.5], [168, 15], [180, 18], [192, 20.5], [203, 20], [213, 16.5], [222, 14.5], [234, 15], [257, 17], [258, -27]], h=17),
   "cave": {"w": 5.4, "tall": 4.3, "line": smooth([[130, 6], [136, 5.5], [146, 6], [157, 9], [170, 6.5], [186, 9], [201, 10], [208, 14], [210.5, 22]], False)},
   "brook": {"w": 2.6, "to": [126.3, 5.6], "line": smooth([[172, -27], [168, -12], [158, 0], [147, 2], [138, 6.5], [133, 5.8]], False)}},
]
WAYS = [
  way("stream", "Pool stream", "stream", 3, [[113, 7], [103, 4], [92, 7], [80, 6], [66, 9], [55, 8]], h=1.12, to=-0.7),
  way("hop", "Reed Hop", "mud path", 2, [[18, 150], [11, 153], [5, 161], [4.5, 172], [6, 184], [9, 197], [14, 208], [23, 196]], open="low"),
  {**way("climb", "Lookout Climb", "bridge", 2.6, [[226, 32], [220, 28.6], [211, 27.6], [201, 28.4], [193, 28], [189, 25], [188.5, 19], [187, 13]], up=0.01), "climb": 0.74},
]
text = open(MAP).read()
text = re.sub(r',\n  \{[^\n]*"late": ?true[^\n]*\}(?=,?\n)', "", text)          # what an earlier run put in
def add(text, key, items):
    i = text.index(f'"{key}": ['); j = text.index("\n ]", i)
    return text[:j] + "".join(",\n  " + json.dumps(e, separators=(",", ":")) for e in items) + text[j:]
text = add(add(text, "shapes", SHAPES), "ways", WAYS)
text = text.replace('"id":"w0","name":"Mudflat Causeway"', '"id":"w0","over":"bridge","name":"Mudflat Causeway"')
json.loads(text); open(MAP, "w").write(text)
