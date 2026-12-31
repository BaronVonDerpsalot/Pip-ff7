"""Rough drafts for Tidesend's other six districts, two or three each, in the town map's own format (docs/recipes/town-map.md).

  python3 tools/town_map/drafts/tidesend.py out_dir      # one <district>_<letter>.json each
  NODE_PATH=$(npm root -g) node tools/town_map/drafts/bake_all.js out_dir

x runs east, y runs south, metres. An exit sits on the side opposite the one it joins next door (docs/recipes/district-joins.md):
Reach is west of The Divide, the Quay east, the Sluice Works north, the Market south; Cypress Banks is behind the Reach.
"""
import json, math, os, random, sys

MAPS = []


class M:
    def __init__(s, id, letter, name, title, size):
        s.d = dict(format=1, id=id, town="tidesend", name=name, draft=letter, title=title, size=list(size), shapes=[], ways=[], pins=[])
        MAPS.append(s.d)

    def shape(s, layer, name, pts, h=0, smooth=True, **k):
        s.d["shapes"].append(dict(id=f"s{len(s.d['shapes'])}", layer=layer, name=name, h=h, smooth=smooth, houses=0, pts=[list(p) for p in pts], **k))

    def space(s, name, pts, houses=0, smooth=False):
        s.shape("space", name, pts, smooth=smooth)
        s.d["shapes"][-1]["houses"] = houses

    def way(s, name, pts, w=5, kind="street", houses=0, tide="", **k):
        s.d["ways"].append(dict(id=f"w{len(s.d['ways'])}", name=name, kind=kind, w=w, tide=tide, houses=houses, pts=[[round(x, 1), round(y, 1)] for x, y in pts], **k))

    def exit(s, id, name, x, y):
        s.d["pins"].append(dict(id=id, kind="exit", name=name, x=x, y=y))

    def build(s, name, x, y, w, d, a=0, **k):
        s.d["pins"].append(dict(id=f"b{len(s.d['pins'])}", kind="building", name=name, x=x, y=y, w=w, d=d, a=a, fixed=True, **k))

    def place(s, name, x, y, **k):
        s.d["pins"].append(dict(id=f"p{len(s.d['pins'])}", kind="place", name=name, x=x, y=y, **k))

    def raft(s, name, tide, cx, cy, turn, decks, w=7):
        """One set of lashed boats at one tide: `decks` are lines about its own middle."""
        c, q = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        for d in decks:
            s.way(name, [(cx + x * c - y * q, cy + x * q + y * c) for x, y in d], w, "planks", tide=tide)


def lump(cx, cy, rx, ry=None, seed=0, n=8):
    """A lumpy round thing: the same seed gives the same lump."""
    ry, q = ry or rx, random.Random(f"{cx},{cy},{seed}")
    return [(round(cx + rx * k * math.cos(t), 1), round(cy + ry * k * math.sin(t), 1)) for i in range(n) for t, k in [((i + q.uniform(-.25, .25)) * 2 * math.pi / n, q.uniform(.78, 1.12))]]


def nature(m, rocks=(), boulders=(), gravel=(), thickets=()):
    """The big natural things the streets go round. Rocks and patches are (name, x, y, half width, half depth), boulders (x, y, radius)."""
    for n, x, y, a, b in rocks: m.shape("cliff", n, lump(x, y, a, b), 3, rock=True)
    for n, x, y, a, b in gravel: m.shape("gravel", n, lump(x, y, a, b))
    for n, x, y, a, b in thickets: m.shape("thicket", n, lump(x, y, a, b))
    for x, y, k in boulders: m.d["pins"].append(dict(id=f"r{len(m.d['pins'])}", kind="boulder", name="Boulder", x=x, y=y, r=k))


def ring(cx, cy, a, b, t0, t1, n=9):
    """Part of an oval, in degrees, clockwise on the page from east."""
    return [(cx + a * math.cos(math.radians(t0 + (t1 - t0) * i / (n - 1))), cy + b * math.sin(math.radians(t0 + (t1 - t0) * i / (n - 1)))) for i in range(n)]


def rect(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


# ---------------------------------------------------------------- Croaksworth's Reach
m = M("reach", "A", "Croaksworth's Reach", "The Long Approach", (320, 270))
m.shape("high", "The bank behind", [(-40, -40), (-40, 34), (50, 26), (110, 14), (212, 14), (262, 34), (360, 44), (360, -40)], 8)
m.shape("water", "The channel", [(-40, 226), (40, 222), (120, 226), (200, 226), (262, 212), (320, 196), (380, 190), (380, 320), (-40, 320)])
m.shape("mud", "The drowned lanes", [(184, 104), (206, 84), (250, 82), (298, 96), (330, 118), (330, 150), (300, 162), (262, 178), (206, 184), (186, 160)])
m.shape("pond", "The Mirror", [(68, 112), (92, 100), (118, 112), (120, 142), (94, 154), (68, 144)], 1)
m.space("Reach Terrace", rect(116, 48, 204, 78))
m.space("The Archduke's kart yard", [(246, 200), (272, 192), (278, 206), (252, 213)])
m.space("Gala dance floor", rect(98, 244, 134, 262))
m.way("Channel Front", [(320, 172), (282, 182), (230, 200), (160, 206), (90, 206), (40, 194)], 9, houses=.45, side=-1)
m.way("The Avenue", [(160, 172), (160, 74)], 12)
m.way("West Sweep", [(160, 172), (152, 192), (126, 207)], 10)
m.way("East Sweep", [(160, 172), (170, 192), (196, 204)], 10)
m.way("Hedge Walk", [(122, 62), (84, 58), (44, 64), (16, 100), (12, 150), (40, 194)], 9, houses=.3, side=1)
m.way("Root Stair", [(200, 62), (228, 56), (240, 36), (226, 18), (232, 0)], 5)
m.way("Flooded Lane", [(230, 200), (234, 178), (216, 154), (240, 134), (224, 108), (208, 92), (198, 74)], 5, houses=.85, tide="low")
m.way("Slop Alley", [(286, 180), (284, 156), (262, 142), (240, 134)], 4.5, houses=.85, tide="low")
m.way("Tilt Row", [(224, 108), (256, 102), (280, 120), (284, 156)], 4.5, houses=.85, tide="low")
m.way("Gala Pier", [(116, 206), (116, 246)], 8, "bridge")
m.way("Reach Pier", [(58, 199), (54, 236), (52, 270)], 4.5, "bridge")
m.exit("xDivide", "The Divide", 320, 172); m.exit("xMarket", "Floating Market", 52, 270); m.exit("xCypress", "Cypress Banks", 232, 0)
m.build("The manor", 160, 32, 66, 20); m.build("Title Office", 178, 190, 11, 9)
m.place("The most flooded hut", 262, 142)

m = M("reach", "B", "Croaksworth's Reach", "The Causeway", (340, 260))
m.shape("high", "The headland", [(-40, -40), (-40, 220), (20, 204), (38, 170), (40, 90), (62, 44), (110, 14), (200, 4), (200, -40)], 9)
m.shape("water", "The channel", [(-40, 240), (120, 238), (220, 242), (300, 224), (380, 216), (380, 320), (-40, 320)])
m.shape("mud", "The lagoon", [(124, 74), (150, 52), (200, 48), (252, 66), (276, 100), (276, 160), (256, 186), (208, 206), (156, 200), (124, 172)])
m.shape("pond", "Swan hole", [(300, 60), (318, 54), (328, 70), (314, 82), (300, 76)], .8)
m.space("The Gilt Gate", rect(284, 116, 306, 144)); m.space("Reach Terrace", rect(66, 104, 112, 156))
m.space("Gala dance floor", rect(184, 116, 212, 144))
m.way("Road in", [(340, 130), (304, 130)], 9)
m.way("The Causeway", [(286, 130), (110, 130)], 11, "bridge", up=3)
m.way("Under Shore", [(294, 142), (284, 186), (244, 214), (200, 224), (150, 216), (112, 186), (102, 152)], 9, houses=.55, side=1)
m.way("Over Shore", [(294, 118), (284, 78), (250, 44), (200, 30), (150, 34), (114, 62), (102, 108)], 9, houses=.55, side=-1)
m.way("Flooded Lane", [(246, 212), (236, 186), (206, 168), (200, 130), (212, 92), (200, 32)], 5, houses=.8, tide="low")
m.way("Slop Alley", [(152, 214), (158, 178), (180, 162), (206, 168)], 4.5, houses=.8, tide="low")
m.way("Tilt Row", [(212, 92), (180, 96), (156, 78), (152, 36)], 4.5, houses=.8, tide="low")
m.way("Reach Pier", [(196, 224), (192, 260)], 4.5, "bridge")
m.way("Root Stair", [(120, 56), (104, 36), (82, 24), (78, 0)], 5)
m.exit("xDivide", "The Divide", 340, 130); m.exit("xMarket", "Floating Market", 192, 260); m.exit("xCypress", "Cypress Banks", 78, 0)
m.build("The manor", 48, 130, 20, 62); m.build("Title Office", 312, 108, 11, 9)
m.place("The most flooded hut", 180, 162)

# ---------------------------------------------------------------- Bell Tower Quay
m = M("quay", "A", "Bell Tower Quay", "The Bell Ring", (320, 280))
m.shape("high", "Rope Hill", [(-40, -40), (-40, 60), (40, 50), (90, 28), (180, 22), (250, 30), (360, 60), (360, -40)], 7)
m.shape("water", "Open water", [(-40, 250), (90, 240), (150, 232), (230, 236), (300, 222), (380, 210), (380, 340), (-40, 340)])
m.shape("water", "The basin", ring(165, 138, 90, 56, 0, 330, 12))
m.shape("water", "Harbour mouth", rect(186, 180, 212, 246), smooth=False)
m.shape("mud", "Basin mud", ring(130, 138, 52, 50, 0, 330, 12))
m.shape("land", "Bell Rock", ring(165, 138, 17, 14, 0, 330, 10))
m.shape("cliff", "The Nose", [(284, 96), (300, 80), (330, 84), (330, 176), (300, 180), (286, 150)], 12)
m.way("Quay Round", ring(165, 138, 106, 72, 100, 292, 11), 10, houses=.8, side=-1)
m.way("Fish Dock", ring(165, 138, 106, 72, 292, 410, 8), 10, houses=.55, side=-1)
m.way("Mouth Bridge", ring(165, 138, 106, 72, 50, 100, 5), 10, "bridge")
m.way("Bell Causeway", [(66, 160), (110, 152), (150, 142)], 5, "bridge")
m.way("Piling Row", [(98, 100), (118, 112), (120, 138), (112, 166), (128, 206)], 4, "mud path", tide="low")
m.way("From The Divide", [(0, 150), (28, 148), (60, 146)], 7, houses=.7)
m.way("Net Bridge", [(0, 40), (40, 50), (84, 90)], 5)
m.way("Bell Steps", [(206, 0), (200, 30), (208, 74)], 5, houses=.5)
m.way("The Boneyard", [(262, 178), (280, 200), (306, 204)], 6)
m.way("Quay Pontoons", [(128, 206), (120, 240), (124, 280)], 5, "planks")
m.exit("xDivide", "The Divide", 0, 150); m.exit("xCypress", "Cypress Banks", 0, 40); m.exit("xSluice", "Sluice Works", 206, 0); m.exit("xMarket", "Floating Market", 124, 280)
m.build("Bell tower", 166, 136, 12, 12); m.build("Listing House", 108, 88, 8, 7, 14); m.place("Boat graveyard, with foes", 306, 204)

m = M("quay", "B", "Bell Tower Quay", "The Hook", (300, 260))
m.shape("high", "Rope Hill", [(-40, -40), (-40, 80), (20, 66), (44, 40), (70, 10), (80, -40)], 7)
m.shape("water", "The bay", [(84, -40), (70, 24), (62, 60), (60, 110), (66, 170), (40, 214), (-40, 226), (-40, 320), (360, 320), (360, -40)])
m.shape("mud", "Licker Flats", [(66, 122), (96, 104), (150, 102), (186, 118), (190, 142), (160, 164), (110, 176), (70, 172)])
m.shape("land", "The Hook", [(30, 60), (70, 48), (120, 30), (186, 28), (242, 56), (268, 110), (258, 168), (212, 204), (164, 204), (158, 172), (192, 160), (212, 140), (208, 106), (180, 82), (124, 82), (88, 100), (50, 124)])
m.shape("cliff", "The Hook's rocks", [(262, 34), (282, 40), (290, 70), (278, 82), (266, 62)], 7)
m.space("Bell Point", [(170, 168), (188, 166), (206, 186), (196, 198), (172, 196)])
m.way("Fish Dock", [(54, 108), (68, 115), (88, 100), (124, 78), (176, 78), (206, 100), (208, 140), (200, 162), (188, 174)], 9, houses=.35, side=-1)
m.way("Harbour Wall", [(54, 108), (46, 90), (54, 70), (80, 54), (122, 44), (180, 42), (226, 66), (244, 112), (238, 156), (224, 182), (204, 194), (188, 189), (188, 174)], 9, houses=.6, side=1)
m.way("From The Divide", [(0, 134), (30, 128), (54, 108)], 7, houses=.8)
m.way("Old Town", [(30, 128), (44, 160), (40, 196)], 5, houses=.9)
m.way("Net Bridge", [(0, 46), (28, 60), (52, 76)], 5)
m.way("Bell Steps", [(44, 0), (40, 30), (52, 76)], 5, houses=.5)
m.way("Piling Row", [(48, 160), (90, 150), (134, 142), (172, 172)], 4, "mud path", tide="low")
m.way("Quay Pontoons", [(40, 196), (52, 226), (48, 260)], 5, "planks")
m.exit("xDivide", "The Divide", 0, 134); m.exit("xCypress", "Cypress Banks", 0, 46); m.exit("xSluice", "Sluice Works", 44, 0); m.exit("xMarket", "Floating Market", 48, 260)
m.build("Bell tower", 171, 188, 12, 12); m.build("Listing House", 76, 136, 8, 7, 14); m.place("The bad end, with foes", 239, 150)

m = M("quay", "C", "Bell Tower Quay", "The Knot", (320, 280))
m.shape("high", "Rope Hill", [(-40, -40), (-40, 50), (30, 44), (90, 30), (150, 30), (190, 10), (200, -40)], 7)
m.shape("water", "Open water", [(-40, 250), (60, 232), (130, 226), (170, 212), (210, 216), (262, 212), (300, 180), (312, 130), (304, 60), (320, -40), (400, -40), (400, 340), (-40, 340)])
m.shape("water", "The basin", [(214, 112), (240, 106), (262, 112), (266, 136), (252, 160), (222, 158), (202, 138)])
m.shape("mud", "Basin mud", [(210, 116), (238, 110), (246, 134), (232, 156), (206, 146)])
m.shape("pond", "Bell pool", [(70, 122), (90, 114), (108, 126), (100, 146), (76, 146)], 1.5)
m.way("Over the Arch", [(120, 176), (142, 156), (160, 134), (178, 112), (202, 92)], 10, "bridge", up=4)
m.way("Basin Row", [(202, 92), (234, 82), (264, 92), (278, 130), (264, 170), (236, 184), (202, 176)], 10, houses=.7, side=-1)
m.way("Under the Arch", [(202, 176), (180, 156), (160, 134), (140, 112), (118, 92)], 10)
m.way("Net Hill", [(118, 92), (86, 82), (56, 92), (42, 132), (56, 172), (86, 186), (120, 176)], 10, houses=.85, side=1)
m.way("From The Divide", [(0, 140), (42, 136)], 7, houses=.5)
m.way("Net Bridge", [(0, 48), (30, 58), (54, 86)], 5)
m.way("Bell Steps", [(150, 0), (146, 40), (124, 90)], 5, houses=.6)
m.way("Piling Row", [(206, 178), (226, 150), (234, 122), (232, 82)], 4, "mud path", tide="low")
m.way("Quay Pontoons", [(184, 159), (174, 196), (152, 236), (150, 280)], 5, "planks")
m.way("The Boneyard", [(272, 170), (286, 196), (268, 206)], 6)
m.exit("xDivide", "The Divide", 0, 140); m.exit("xCypress", "Cypress Banks", 0, 48); m.exit("xSluice", "Sluice Works", 150, 0); m.exit("xMarket", "Floating Market", 150, 280)
m.build("Bell tower", 160, 104, 11, 11); m.build("Listing House", 222, 168, 8, 6, 14); m.place("Boat graveyard, with foes", 268, 204)

# ---------------------------------------------------------------- Sluice Works
m = M("sluice", "A", "Sluice Works", "The Staircase", (260, 340))
m.shape("high", "Spoil heaps", [(-40, 60), (20, 64), (44, 110), (40, 200), (20, 260), (-40, 270)], 8)
m.shape("mud", "The far channel", rect(16, 10, 250, 30), smooth=False)
m.shape("water", "Top lock", rect(118, 64, 142, 128), smooth=False)
m.shape("mud", "Middle lock", rect(118, 128, 142, 206), smooth=False)
m.shape("water", "Bottom lock", rect(118, 206, 142, 278), smooth=False)
m.shape("water", "The flooded road", [(80, 316), (130, 308), (180, 316), (186, 380), (70, 380)])
m.shape("pond", "Settling pond", [(200, 96), (224, 90), (238, 108), (226, 128), (202, 122)], 1); m.shape("pond", "Beaver pond", [(58, 226), (76, 220), (84, 240), (72, 258), (56, 250)], 1)
m.space("Sluice Yard", [(60, 58), (94, 54), (96, 86), (62, 88)])
m.way("West Tow", [(130, 47), (112, 50), (103, 66), (103, 110), (103, 170), (103, 230), (103, 274), (112, 290), (130, 294)], 10, houses=.55, side=-1)
m.way("East Tow", [(130, 47), (148, 50), (157, 66), (157, 110), (157, 170), (157, 230), (157, 274), (148, 290), (130, 294)], 10, houses=.55, side=-1)
for y, n in ((108, "Top catwalk"), (166, "Chain Gallery"), (232, "Low catwalk")):
    m.way(n, [(103, y), (130, y), (157, y)], 2.8, "bridge", up=5)
m.way("The locks' floor", [(130, 80), (130, 266)], 5, "mud path", tide="low")
m.way("The runway", [(18, 20), (248, 20)], 14, "mud path", tide="low")
m.way("Outflow Causeway", [(196, 0), (196, 36), (180, 54), (150, 52)], 7, "bridge")
m.way("Drain Walk", [(130, 294), (128, 318), (130, 340)], 5, "mud path", tide="low")
m.way("Bell Road", [(157, 230), (190, 236), (222, 262), (236, 300), (232, 340)], 6, houses=.4)
m.way("Yard gate", [(92, 72), (103, 72)], 6)
m.exit("xDivide", "The Divide", 130, 340); m.exit("xQuay", "Bell Tower Quay", 232, 340); m.exit("xOutflow", "Sea road, after the Clog", 196, 0)
m.build("Main Sluice: the Clog", 130, 36, 26, 8); m.build("Winch Hall", 78, 118, 14, 24); m.build("Keeper's Lodge", 78, 206, 13, 11)
m.place("Tad lands here", 60, 20)

m = M("sluice", "B", "Sluice Works", "The Beaver's Lake", (330, 290))
m.shape("high", "Timber hill", [(-40, -40), (-40, 200), (10, 190), (34, 150), (30, 80), (60, 30), (120, 12), (130, -40)], 9)
m.shape("mud", "The far channel", rect(276, 14, 298, 214), smooth=False)
m.shape("water", "The lake", [(56, 106), (66, 72), (94, 56), (124, 76), (152, 74), (184, 52), (222, 68), (230, 100), (220, 128), (190, 152), (142, 160), (92, 148)])
m.shape("land", "Lodge Isle", [(118, 92), (138, 86), (152, 98), (144, 114), (122, 112)])
m.shape("water", "The gorge", [(136, 196), (158, 194), (164, 224), (150, 252), (152, 320), (120, 320), (126, 250), (138, 226)])
m.shape("cliff", "West wall", [(76, 196), (124, 198), (126, 226), (112, 250), (108, 276), (84, 270), (74, 236)], 11)
m.shape("cliff", "East wall", [(176, 196), (226, 190), (232, 230), (222, 268), (172, 274), (166, 250), (178, 226)], 11)
m.space("Sluice Yard", [(228, 140), (256, 136), (260, 168), (234, 172)])
m.way("The Dam", [(60, 136), (84, 166), (142, 178), (198, 170), (232, 142)], 11, "bridge")
m.way("Lakeside", [(60, 136), (38, 108), (50, 66), (92, 40), (138, 56), (184, 36), (232, 54), (246, 98), (232, 142)], 10, houses=.4, side=-1)
m.way("Lodge planks", [(82, 164), (104, 134), (126, 108)], 4, "bridge")
m.way("Gorge floor", [(240, 170), (242, 200), (246, 262), (206, 284), (162, 278), (148, 250), (150, 214), (146, 188)], 5, "mud path", tide="low")
m.way("Chain Gallery", [(100, 214), (148, 212), (202, 210)], 2.8, "bridge", up=11)
m.way("West steps", [(92, 170), (92, 190), (100, 214)], 3.5, climb=.8); m.way("East steps", [(206, 168), (208, 190), (202, 210)], 3.5, climb=.8)
m.way("The runway", [(287, 16), (287, 212)], 15, "mud path", tide="low")
m.way("Outflow Causeway", [(242, 82), (262, 60), (262, 24), (250, 0)], 7)
m.way("Channel bank", [(256, 150), (287, 150)], 6)
m.way("Drain Walk", [(150, 252), (142, 272), (138, 290)], 5, "mud path", tide="low")
m.way("Bell Road", [(258, 160), (266, 200), (262, 244), (270, 290)], 6, houses=.5)
m.exit("xDivide", "The Divide", 138, 290); m.exit("xQuay", "Bell Tower Quay", 270, 290); m.exit("xOutflow", "Sea road, after the Clog", 250, 0)
m.build("Main Sluice: the Clog", 148, 189, 22, 8); m.build("Winch Hall", 216, 184, 16, 12, -20); m.build("Keeper's Lodge", 136, 98, 13, 11)
m.place("Tad lands here", 287, 60)

# ---------------------------------------------------------------- Floating Market. Every way in is from the north: the town is behind it, and in front is only sea
CLUMP = [[(-30, 0), (0, 2), (30, 0)], [(-18, 0), (-22, -20)], [(-6, 1), (-4, 22)], [(14, 1), (18, -20)], [(26, 0), (30, 20)]]
m = M("market", "A", "Floating Market", "Loose in the Bath", (330, 270))
m.shape("water", "The bay", [(-40, 44), (60, 34), (160, 38), (260, 30), (380, 42), (380, 330), (-40, 330)])
m.shape("mud", "Bath mud", [(84, 116), (130, 96), (170, 104), (176, 150), (150, 184), (104, 180), (82, 150)])
m.way("The Old Wall", [(117, 208), (76, 192), (58, 150), (70, 112), (112, 92), (142, 72), (186, 74), (214, 90), (250, 98), (268, 134), (256, 176), (213, 208)], 10)
m.way("Boom Bridge", [(213, 208), (166, 216), (117, 208)], 10, "bridge")
for n, x0, x1, y1 in (("Reach Gangway", 24, 78, 104), ("Pontoon Walk", 118, 132, 76), ("Strand Gangway", 232, 212, 89), ("Quay Pontoons", 304, 260, 110)):
    m.way(n, [(x0, 0), (x0 + (x1 - x0) * .3, 34), (x1, y1)], 5, "bridge")
m.raft("The market", "low", 122, 142, -24, CLUMP); m.way("Gangplank", [(94, 154), (66, 158)], 4, "planks", tide="low")
m.raft("The market", "mid", 168, 118, 8, CLUMP); m.way("Gangplank", [(186, 101), (190, 76)], 4, "planks", tide="mid")
m.raft("The market", "high", 212, 160, 62, CLUMP); m.way("Gangplank", [(226, 186), (228, 200)], 4, "planks", tide="high")
m.way("Out to the barge", [(98, 198), (72, 222), (66, 236)], 4, "planks", tide="low")
m.exit("xReach", "Croaksworth's Reach", 24, 0); m.exit("xDivide", "The Divide", 118, 0); m.exit("xStrand", "Spawnbury's Strand", 232, 0); m.exit("xQuay", "Bell Tower Quay", 304, 0)
m.build("Smuggler's barge", 62, 244, 20, 9, 12); m.place("Mortlake", 165, 216)

m = M("market", "B", "Floating Market", "The Clock Hand", (330, 290))
m.shape("water", "The bay", [(-40, 76), (30, 90), (70, 72), (120, 58), (176, 54), (232, 60), (272, 84), (300, 92), (380, 80), (380, 350), (-40, 350)])
m.shape("mud", "West flats", [(48, 160), (84, 150), (140, 162), (136, 190), (96, 220), (56, 212)])
m.shape("land", "Lantern Rock", [(56, 208), (78, 200), (88, 216), (76, 232), (56, 228)]); m.shape("land", "The Bar", [(148, 264), (170, 258), (192, 264), (184, 278), (156, 278)])
m.shape("land", "Heron's Perch", [(248, 210), (266, 202), (280, 214), (272, 230), (252, 228)]); m.shape("land", "The Post", ring(166, 160, 13, 11, 0, 330, 9))
m.way("Shore Row", [(44, 78), (80, 56), (130, 40), (180, 36), (234, 42), (278, 68)], 10, houses=.7)
m.way("The Long Bridge", [(278, 68), (296, 104), (270, 138), (220, 148), (166, 150), (110, 146), (56, 136), (30, 106), (44, 78)], 10, "bridge")
HAND = [[(0, 0), (34, 3), (58, -3), (93, 0)], [(28, 2), (32, 20)], [(44, 0), (42, -20)], [(62, -2), (68, 16)], [(76, 0), (76, -16)]]
m.way("The Post", [(166, 149), (166, 163)], 12, "bridge")
for t, a in (("low", 146), ("mid", 88), ("high", 32)):
    m.raft("The market", t, 166, 162, a, HAND)
m.way("Reach Gangway", [(22, 0), (28, 40), (44, 78)], 5); m.way("Pontoon Walk", [(116, 0), (122, 42)], 5, houses=.6)
m.way("Strand Gangway", [(218, 0), (212, 38)], 5, houses=.6); m.way("Quay Pontoons", [(308, 0), (300, 40), (278, 68)], 5)
m.exit("xReach", "Croaksworth's Reach", 22, 0); m.exit("xDivide", "The Divide", 116, 0); m.exit("xStrand", "Spawnbury's Strand", 218, 0); m.exit("xQuay", "Bell Tower Quay", 308, 0)
m.build("Lantern boat", 70, 218, 16, 6, 30); m.build("Smuggler's barge", 172, 269, 18, 7); m.build("Mortlake", 266, 217, 9, 8, 20)

m = M("market", "C", "Floating Market", "The Huddle", (330, 280))
m.shape("water", "The bay", [(-40, 40), (80, 30), (170, 34), (270, 28), (380, 40), (380, 340), (-40, 340)])
m.shape("mud", "The middle mud", [(96, 126), (150, 104), (214, 110), (238, 142), (214, 182), (160, 194), (112, 176)])
m.shape("land", "Tea Isle", [(28, 80), (56, 66), (84, 80), (76, 108), (44, 114)]); m.shape("land", "Rope Isle", [(244, 66), (276, 58), (300, 78), (290, 104), (256, 104)])
m.shape("land", "Bone Isle", [(140, 216), (178, 208), (204, 222), (192, 246), (150, 246)])
m.way("The Pile Road", [(58, 92), (110, 66), (164, 60), (220, 66), (270, 84), (286, 128), (264, 176), (222, 212), (172, 228)], 10, "bridge")
m.way("The Pile Road, west", [(172, 228), (118, 218), (68, 190), (42, 144), (58, 92)], 10, "bridge")
X = [[(-16, 0), (16, 0)], [(0, -14), (0, 14)]]
for t, spots in (("low", [(132, 142, 10), (166, 134, -14), (200, 144, 6), (166, 168, 20)]), ("mid", [(108, 118, 30), (138, 132, 10), (222, 146, -20), (194, 166, 14)]), ("high", [(76, 132, 30), (166, 82, 6), (254, 128, -16), (176, 198, 10)])):
    for n, (x, y, a) in zip(("Fruit and spice", "Gadgets", "Hats and nets", "The auction"), spots):
        m.raft(n, t, x, y, a, X, 9)
m.way("Low planks", [(166, 180), (170, 216)], 4, "planks", tide="low"); m.way("Mid planks", [(100, 106), (90, 78)], 4, "planks", tide="mid"); m.way("Mid planks", [(236, 144), (280, 142)], 4, "planks", tide="mid")
for l in ([(72, 131), (46, 126)], [(166, 82), (164, 62)], [(254, 128), (284, 130)], [(176, 198), (174, 226)]): m.way("High planks", l, 4, "planks", tide="high")
m.way("Reach Gangway", [(20, 0), (32, 40), (58, 86)], 5, "bridge"); m.way("Pontoon Walk", [(126, 0), (130, 62)], 5, "bridge"); m.way("Strand Gangway", [(222, 0), (216, 66)], 5, "bridge"); m.way("Quay Pontoons", [(310, 0), (300, 40), (272, 82)], 5, "bridge")
m.exit("xReach", "Croaksworth's Reach", 20, 0); m.exit("xDivide", "The Divide", 126, 0); m.exit("xStrand", "Spawnbury's Strand", 222, 0); m.exit("xQuay", "Bell Tower Quay", 310, 0)
m.build("Smuggler's barge", 68, 78, 14, 7, 20); m.build("Mortlake", 172, 240, 9, 7); m.build("Auction house", 284, 74, 11, 8, 10)

# ---------------------------------------------------------------- Cypress Banks. The back of the hill the Archduke's manor is on, so the top is in the south
m = M("cypress", "A", "Cypress Banks", "The Switchbacks", (290, 310))
m.shape("high", "The top", [(-40, 226), (60, 224), (200, 228), (260, 210), (340, 214), (340, 360), (-40, 360)], 12)
m.shape("high", "The middle", [(-40, 132), (60, 136), (180, 134), (250, 150), (340, 150), (340, 214), (260, 210), (200, 228), (60, 224), (-40, 226)], 7)
m.shape("water", "Black water", [(-40, -40), (-40, 56), (40, 60), (110, 46), (180, 54), (250, 40), (340, 52), (340, -40)])
m.shape("mud", "Root mud", [(20, 56), (110, 42), (190, 50), (230, 44), (226, 66), (150, 72), (60, 74)])
m.shape("pond", "Drip pool", [(214, 176), (232, 170), (244, 182), (232, 196), (216, 192)], 7)
m.way("Top Terrace", [(48, 252), (100, 246), (160, 248), (212, 242), (230, 222), (208, 203), (150, 200), (92, 200)], 9, houses=.6, side=1)
m.way("Upper Terrace", [(92, 200), (56, 192), (44, 172), (62, 154), (110, 150), (166, 152), (212, 150)], 9, houses=.6, side=-1)
m.way("Root Lane", [(212, 150), (240, 138), (244, 116), (222, 100), (160, 96), (96, 98), (40, 96)], 9, houses=.6, side=-1)
m.way("The Long Haul", [(40, 96), (20, 120), (16, 172), (22, 226), (48, 252)], 9)
m.way("Halfway Cut", [(44, 172), (17, 176)], 10)
m.way("Root Stair", [(48, 310), (44, 280), (48, 252)], 6)
m.way("Net Bridge", [(290, 112), (266, 110), (244, 116)], 5, "bridge")
m.way("Crown Walk", [(150, 247), (134, 222), (142, 176), (130, 130), (140, 97)], 2.8, "bridge", up=6)
m.way("Low roots", [(98, 98), (110, 62), (170, 62), (180, 97)], 3.5, "mud path", tide="low")
m.exit("xReach", "Croaksworth's Reach", 48, 310); m.exit("xQuay", "Bell Tower Quay", 290, 112)
m.build("Back of the manor", 160, 286, 66, 20); m.build("Old Frog's Porch", 78, 176, 11, 9); m.build("Pie Window", 200, 176, 8, 7); m.place("The geese", 160, 264)

m = M("cypress", "B", "Cypress Banks", "The Big Tree", (290, 290))
m.shape("high", "The mound", ring(145, 146, 78, 72, 0, 330, 12), 9)
m.shape("water", "Black water", [(-40, -40), (-40, 60), (30, 50), (90, 30), (160, 22), (230, 34), (340, 28), (340, -40)]); m.shape("water", "Side water", [(-40, 60), (22, 60), (24, 130), (14, 200), (30, 330), (-40, 330)])
m.shape("mud", "Root mud", [(10, 70), (40, 58), (44, 110), (36, 170), (22, 200), (10, 150)])
m.shape("cliff", "The Big Tree", ring(145, 146, 20, 19, 0, 330, 9), 30)
m.way("Root Round", ring(145, 146, 92, 86, 90, 270, 9), 10, houses=.75, side=1); m.way("Root Round, east", ring(145, 146, 92, 86, 270, 450, 9), 10, houses=.75, side=1)
sp = [(145 + (86 - 46 * i / 16) * math.cos(math.radians(100 + 26 * i)), 146 + (80 - 42 * i / 16) * math.sin(math.radians(100 + 26 * i))) for i in range(17)]
m.way("The Curl", sp, 6, houses=.7)
m.way("Root Stair", [(150, 290), (146, 260), (145, 232)], 6)
m.way("Net Bridge", [(290, 120), (262, 124), (236, 134)], 5, "bridge")
m.way("Crown Walk", [(236, 160), (206, 190), (168, 178)], 2.8, "bridge", up=8)
m.exit("xReach", "Croaksworth's Reach", 150, 290); m.exit("xQuay", "Bell Tower Quay", 290, 120)
m.build("Croaksworth's tree house", 176, 146, 14, 13); m.build("Old Frog's Porch", 60, 250, 11, 9, -30); m.build("Pie Window", 250, 226, 8, 7, 30); m.place("The geese", 186, 130)

m = M("cypress", "C", "Cypress Banks", "The Ravine", (320, 280))
m.shape("high", "The manor side", [(-40, 186), (40, 182), (110, 172), (200, 172), (262, 184), (360, 190), (360, 340), (-40, 340)], 12)
m.shape("high", "The homes' side", [(-40, -40), (-40, 100), (40, 98), (110, 88), (200, 86), (262, 74), (360, 70), (360, -40)], 9)
m.shape("water", "The black creek", [(-40, 134), (40, 128), (110, 120), (180, 124), (250, 116), (360, 120), (360, 134), (250, 134), (180, 142), (110, 140), (40, 148), (-40, 154)])
m.shape("mud", "Root mud", [(70, 116), (120, 108), (190, 110), (236, 106), (240, 146), (190, 154), (110, 154), (70, 154)])
m.shape("pond", "Drip pool", [(216, 40), (236, 34), (248, 46), (236, 58), (218, 54)], 9)
m.way("Manor Rim", [(56, 192), (110, 204), (170, 206), (228, 198), (262, 172)], 9, houses=.35, side=-1)
m.way("Low Bridge", [(262, 172), (276, 146), (274, 108), (258, 84)], 10, "bridge")
m.way("Lantern Bank", [(258, 84), (210, 72), (150, 70), (96, 74), (54, 92)], 10, houses=.9)
m.way("High Bridge", [(54, 92), (38, 116), (38, 164), (56, 192)], 10, "bridge")
m.way("Upper homes", [(210, 72), (196, 44), (150, 34), (104, 44), (96, 74)], 5, houses=.85)
m.way("Rope walk", [(120, 74), (124, 130), (118, 204)], 2.8, "bridge", up=9); m.way("Basket line", [(196, 72), (186, 130), (192, 203)], 2.8, "bridge", up=9)
m.way("Root path", [(270, 130), (224, 112), (160, 112), (104, 114), (44, 128)], 3.5, "mud path", tide="low")
m.way("Root Stair", [(44, 280), (50, 234), (56, 192)], 6); m.way("Net Bridge", [(320, 128), (296, 126), (275, 128)], 5, "bridge")
m.exit("xReach", "Croaksworth's Reach", 44, 280); m.exit("xQuay", "Bell Tower Quay", 320, 128)
m.build("Back of the manor", 160, 254, 72, 22); m.build("Old Frog's Porch", 150, 52, 11, 9); m.build("Pie Window", 82, 60, 8, 7, -20); m.place("The geese", 160, 228); m.place("Drain mouth", 120, 158)

# ---------------------------------------------------------------- Sunken Quarter: all of it bare at low tide only
m = M("sunken", "A", "Sunken Quarter", "The Missing Grid", (300, 260))
m.shape("mud", "The sea floor", [(-40, 20), (340, 16), (340, 300), (-40, 300)], smooth=False)
m.shape("water", "The first hole", [(136, 98), (160, 92), (180, 104), (182, 134), (164, 146), (140, 140), (130, 120)]); m.shape("water", "The deep", [(-40, 226), (40, 232), (90, 250), (200, 252), (260, 236), (340, 230), (340, 320), (-40, 320)])
m.shape("land", "The steps", [(40, -40), (100, -40), (98, 18), (72, 30), (44, 20)])
m.way("High Row", [(60, 116), (58, 74), (72, 56), (110, 52), (170, 52), (226, 54), (244, 70), (248, 112)], 10, houses=.7, tide="low")
m.way("Low Row", [(60, 116), (60, 162), (74, 182), (120, 186), (180, 186), (228, 184), (246, 166), (248, 112)], 10, houses=.7, tide="low")
m.way("Broken cross street", [(60, 118), (112, 118)], 6, houses=.8, tide="low"); m.way("Other half of it", [(196, 118), (248, 114)], 6, houses=.8, tide="low")
m.way("Kitchen lane", [(88, 118), (90, 136)], 5, tide="low"); m.way("Bell Street", [(116, 52), (114, 96)], 6, houses=.7, tide="low"); m.way("Library Street", [(196, 186), (194, 150), (196, 118)], 6, houses=.7, tide="low")
m.way("Garden path", [(150, 187), (152, 206)], 7, tide="low"); m.way("Tide Steps", [(68, 0), (70, 30), (80, 56)], 6)
m.space("Old Square", rect(122, 58, 160, 84))
m.exit("xStrand", "Spawnbury's Strand", 68, 0)
m.build("The glass garden", 152, 220, 40, 24); m.build("Drowned Library", 214, 146, 14, 18); m.build("The kitchen", 88, 148, 11, 10); m.place("Culvert to the Sluice Works", 254, 60)

m = M("sunken", "B", "Sunken Quarter", "The Long Street Down", (300, 300))
m.shape("mud", "The sea floor", [(-40, 24), (340, 20), (340, 340), (-40, 340)], smooth=False)
m.shape("water", "The deep", [(-40, 60), (10, 70), (16, 150), (10, 230), (40, 280), (120, 290), (220, 292), (282, 262), (290, 180), (340, 170), (340, 360), (-40, 360)])
m.shape("land", "The steps", [(190, -40), (258, -40), (254, 18), (226, 32), (196, 22)]); m.shape("cliff", "The fallen wall", [(150, 118), (190, 108), (204, 122), (190, 138), (156, 140)], 6)
m.way("The Long Street", [(224, 48), (180, 60), (126, 60), (86, 74), (72, 106), (92, 138), (134, 160), (180, 168), (214, 186), (216, 216), (190, 238)], 10, houses=.8, tide="low")
m.way("Sea Wall", [(224, 48), (248, 66), (254, 112), (250, 160), (248, 204), (230, 236), (190, 238)], 10, houses=.25, side=1, tide="low")
m.way("Tide Steps", [(224, 0), (222, 28), (224, 48)], 6)
m.way("Library Steps", [(126, 60), (130, 84), (124, 104)], 5, houses=.4, tide="low"); m.way("Kitchen Yard", [(92, 138), (70, 164), (70, 194)], 4.5, houses=.6, tide="low")
m.way("Garden path", [(190, 238), (164, 240), (138, 238)], 7, tide="low")
m.space("Old Square", [(156, 172), (196, 182), (196, 208), (160, 206)])
m.exit("xStrand", "Spawnbury's Strand", 224, 0)
m.build("The glass garden", 110, 240, 42, 28, 8); m.build("Drowned Library", 118, 118, 18, 14); m.build("The kitchen", 68, 202, 11, 9); m.place("Culvert to the Sluice Works", 266, 100)

# ---------------------------------------------------------------- The big natural things. What small stuff lies about is each district's own (SCATTER in page.py)
D = {(d["id"], d["draft"]): d for d in MAPS}
def at(id, letter):
    m = M.__new__(M); m.d = D[id, letter]
    return m

nature(at("reach", "A"), rocks=[("The Archduke's rockery", 142, 122, 9, 13), ("Weeping rocks", 286, 74, 15, 8)], gravel=[("Raked gravel", 184, 124, 12, 30), ("Shingle bar", 230, 234, 26, 7)],
       thickets=[("Escaped hedge", 46, 122, 9, 22), ("Reeds", 296, 146, 9, 13), ("Bramble bank", 66, 40, 22, 7)], boulders=[(160, 197, 3), (134, 150, 2.5), (258, 122, 3), (238, 160, 2.5), (268, 92, 3), (214, 128, 2), (24, 214, 3)])
nature(at("reach", "B"), rocks=[("Swan rocks", 256, 128 + 24, 9, 7), ("Headland crag", 40, 74, 16, 10)], gravel=[("Raked gravel", 89, 176, 14, 9), ("Lagoon shingle", 140, 104, 10, 12)],
       thickets=[("Escaped hedge", 88, 80, 12, 9), ("Reeds", 238, 104, 11, 9), ("Reeds", 140, 180, 9, 9)], boulders=[(168, 116, 2.5), (232, 140, 2.5), (182, 196, 3), (174, 60, 2.5), (226, 66, 3), (320, 180, 3.5), (28, 230, 3)])
nature(at("quay", "A"), rocks=[("Gull ledge", 60, 238, 18, 7), ("Slab steps", 238, 132, 8, 12)], gravel=[("Ballast beach", 262, 226, 26, 7), ("Ballast heap", 40, 186, 14, 11)],
       thickets=[("Sea kale", 28, 100, 14, 10), ("Thorn bank", 148, 36, 24, 7)], boulders=[(98, 124, 2.5), (136, 170, 3), (200, 118, 3), (212, 160, 2.5), (280, 66, 4), (92, 236, 3), (296, 226, 3)])
nature(at("quay", "B"), rocks=[("The knuckles", 150, 60, 16, 6), ("Gull ledge", 226, 128, 5, 14)], gravel=[("Ballast beach", 90, 66 + 12, 11, 7), ("Shingle spit", 164, 128, 14, 9)],
       thickets=[("Sea kale", 16, 166, 12, 14), ("Thorn bank", 24, 88, 14, 8)], boulders=[(108, 118, 3), (134, 124, 2.5), (86, 166, 3), (206, 60, 2.5), (218, 84, 2.5), (268, 140, 4), (258, 176, 3.5), (232, 212, 3)])
nature(at("quay", "C"), rocks=[("Under-arch rocks", 160, 164, 6, 7), ("The Nose", 302, 216, 13, 9), ("Slab steps", 84, 108, 8, 6)], gravel=[("Ballast beach", 100, 218, 26, 8), ("Ballast heap", 188, 134 + 2, 6, 8)],
       thickets=[("Thorn bank", 96, 48, 24, 9), ("Sea kale", 22, 196, 14, 16), ("Net thorns", 86, 160, 10, 6)], boulders=[(64, 120, 2.5), (116, 134, 3), (246, 98, 2.5), (218, 130, 2.5), (292, 60, 4), (190, 58, 3), (60, 218, 3), (238, 204, 3)])
nature(at("sluice", "A"), rocks=[("Slate face", 206, 178, 18, 11), ("The Snag", 78, 160, 9, 12)], gravel=[("Slate spoil", 204, 70, 26, 9), ("Clay flat", 66, 290, 20, 12)],
       thickets=[("Alder scrub", 214, 150, 18, 8), ("Alder scrub", 30, 300, 16, 14)], boulders=[(130, 146, 2.5), (126, 188, 2.5), (180, 90, 3.5), (186, 204, 3), (80, 270, 3), (46, 80, 3), (242, 200, 3)])
nature(at("sluice", "B"), rocks=[("Dam shoulder", 34, 178, 14, 11), ("Lake teeth", 190, 88, 8, 5), ("Beaver point", 138, 34, 12, 6)], gravel=[("Slate spoil", 266, 118, 7, 14), ("Gorge shingle", 146, 236, 7, 16), ("Clay flat", 40, 250, 20, 16)],
       thickets=[("Alder scrub", 30, 40, 18, 12), ("Alder scrub", 312, 130, 9, 30), ("Drowned alders", 84, 112, 9, 12)], boulders=[(170, 98, 2.5), (204, 116, 3), (108, 130, 2.5), (140, 206, 2.5), (156, 228, 3), (62, 188, 3), (230, 30, 4), (60, 222, 3)])
nature(at("market", "A"), rocks=[("Broken wall", 40, 196, 11, 9), ("Mussel rocks", 284, 188, 13, 9)], gravel=[("Shell bank", 110, 172, 14, 7), ("Landing shingle", 182, 30, 26, 5)],
       thickets=[("Reed raft", 262, 232, 14, 9), ("Reed raft", 24, 130, 9, 16)], boulders=[(94, 176, 2.5), (142, 176, 3), (124, 108, 2.5), (290, 214, 3), (50, 220, 3), (206, 238, 3)])
nature(at("market", "B"), rocks=[("Mussel rocks", 20, 170, 11, 14), ("The Teeth", 226, 246, 11, 6)], gravel=[("Shell bank", 104, 204, 18, 8), ("Landing shingle", 172, 62, 34, 5)],
       thickets=[("Reed raft", 296, 172, 10, 14), ("Reeds", 74, 84, 13, 6), ("Reeds", 266, 90, 11, 6)], boulders=[(60, 168, 2.5), (90, 164, 2.5), (128, 256, 3), (210, 262, 3), (300, 224, 3.5), (150, 90, 3), (196, 104, 3.5)])
nature(at("market", "C"), rocks=[("Bone Rocks", 214, 240, 9, 7), ("Mussel rocks", 28, 158, 9, 14)], gravel=[("Shell bank", 128, 168, 14, 8), ("Shell bank", 218, 128, 9, 9)],
       thickets=[("Reed raft", 306, 170, 9, 15), ("Reeds", 38, 92, 7, 9)], boulders=[(136, 166, 2.5), (184, 116, 2.5), (150, 184, 3), (262, 72, 2.5), (104, 244, 3.5), (250, 226, 3), (184, 236, 2.5)])
nature(at("cypress", "A"), rocks=[("Moss crag", 116, 175, 15, 9), ("The Overhang", 262, 236, 11, 12), ("Root knuckle", 84, 122, 13, 7)], gravel=[("Leaf litter", 176, 224, 15, 6), ("Creek gravel", 208, 72, 20, 7)],
       thickets=[("Fern bank", 174, 124, 20, 7), ("Fern bank", 110, 222, 14, 7), ("Bog myrtle", 266, 78, 13, 10)], boulders=[(150, 178, 3), (188, 178, 2.5), (70, 226, 3), (122, 122, 2.5), (206, 124, 3), (56, 72, 3), (264, 160, 4), (250, 270, 4)])
nature(at("cypress", "B"), rocks=[("Moss crag", 34, 226, 11, 13), ("Root knuckle", 256, 74, 14, 9)], gravel=[("Leaf litter", 118, 146, 7, 12), ("Creek gravel", 170, 42, 24, 6)],
       thickets=[("Fern bank", 230, 264, 24, 10), ("Bog myrtle", 58, 44, 16, 7), ("Fern bank", 98, 268, 18, 9)], boulders=[(150, 116, 2.5), (272, 176, 4), (206, 50, 3), (32, 170, 3), (272, 240, 3.5)])
nature(at("cypress", "C"), rocks=[("Moss crag", 86, 176, 14, 7), ("The Overhang", 226, 164, 13, 7), ("Root knuckle", 88, 96, 11, 6)], gravel=[("Creek gravel", 156, 148, 22, 5), ("Leaf litter", 262, 224, 18, 9)],
       thickets=[("Fern bank", 156, 92, 14, 6), ("Fern bank", 158, 180, 18, 6), ("Bog myrtle", 294, 176, 11, 14), ("Fern bank", 24, 60, 14, 12)], boulders=[(84, 134, 3), (140, 122, 2.5), (206, 130, 3), (236, 128, 2.5), (232, 96, 3), (290, 60, 4), (74, 230, 4), (240, 250, 3)])
nature(at("sunken", "A"), rocks=[("Fallen gatehouse", 100, 82, 9, 7), ("Reef", 276, 200, 12, 18)], gravel=[("Shell drift", 152, 164, 20, 9), ("Shell drift", 28, 150, 11, 24)],
       thickets=[("Kelp bed", 78, 90, 8, 11), ("Kelp bed", 222, 90, 13, 11), ("Kelp bed", 70, 214, 20, 9)], boulders=[(108, 140, 3), (124, 150, 2.5), (182, 80, 3), (178, 160, 2.5), (30, 90, 4), (270, 130, 3), (226, 212, 3)])
nature(at("sunken", "B"), rocks=[("Reef", 36, 220, 12, 18), ("Fallen gatehouse", 226, 96, 11, 9)], gravel=[("Shell drift", 212, 146, 17, 8), ("Shell drift", 120, 200, 20, 9)],
       thickets=[("Kelp bed", 166, 92, 18, 9), ("Kelp bed", 40, 110, 11, 22), ("Kelp bed", 170, 268, 26, 8)], boulders=[(98, 94, 3), (146, 104, 2.5), (218, 126, 3), (124, 182, 3), (150, 222, 3), (46, 160, 4), (270, 230, 4), (92, 262, 3)])

def ground_ready(d):
    """A picked draft as the game needs it: a street that is only there at low tide lies on the sea bed, which is what a mud path does
    (town_ground.gd lays an ordinary street over water as a deck)."""
    for w in d["ways"]:
        if w["kind"] == "street" and w["tide"] == "low":
            w["kind"] = "mud path"
    d = {k: v for k, v in d.items() if k not in ("draft", "title")}
    lines = [f' "{k}": ' + ("[\n  " + ",\n  ".join(json.dumps(e) for e in v) + "\n ]" if k in ("shapes", "ways", "pins") else json.dumps(v)) for k, v in d.items()]
    return "{\n" + ",\n".join(lines) + "\n}\n"


if __name__ == "__main__":
    if sys.argv[1] == "--map":   # --map reach B: the picked one becomes tools/town_map/maps/reach.json. From then on that file is the map: edit it there
        m = at(sys.argv[2], sys.argv[3]).d
        open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "maps", m["id"] + ".json"), "w").write(ground_ready(m))
        sys.exit()
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for d in MAPS:
        json.dump(d, open(f"{out}/{d['id']}_{d['draft'].lower()}.json", "w"))
    print(len(MAPS), "drafts")
