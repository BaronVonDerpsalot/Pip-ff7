"""Builds the page the user picks shapes on, from the baked drafts: python3 tools/town_map/drafts/page.py <dir> <out.html>
The words about each draft live here; the maps come from tidesend.py. Picks are saved in the page's own database: picks/<district>."""
import json, os, re, subprocess, sys

ORDER = ["reach", "quay", "sluice", "market", "cypress", "sunken"]
ABOUT = {  # what you do there (agreed), and the small stuff lying about, which no two districts share
    "reach": ("Where Pip has to behave. A stiff posh avenue, with crooked drowned lanes beside it. The huts quest is on Day 3.",
              "Box balls gone feral, cracked garden urns, yellow flag iris."),
    "quay": ("Where he climbs the tower and rings the bell that turns the tide. Stilt-lickers on Day 4, foes at the far end.",
             "Barnacled slabs, ship's ballast stones, sea kale and pink thrift."),
    "sluice": ("Where he breaks the plumbing. Reached by Tad's plane on Day 4 (the roads in stay shut until then), and the Clog lives here. It needs a long flat channel for the runway on Day 7.",
               "Gnawed stumps, split slate, alder saplings."),
    "market": ("Where he haggles by insult. The boats move with the tide, so the shop you want is always somewhere else. Mortlake the heron is at the end of it.",
               "Mussel-crusted stones, driftwood, reed tussocks."),
    "cypress": ("Ordinary people's homes up a wooded bank, and the heist on Day 5. It's the back of the hill the Reach is on the front of.",
                "Cypress knees, mossy stones, ferns."),
    "sunken": ("Where he explores quietly. Low tide only, after the bell. Four set pieces and nothing else. Try the tide buttons on this one.",
               "Shell heaps, bits of column, kelp and anemones."),
}
TEXT = {  # title, what walking it is like, the catch, favourite, goes round in a ring
    "reach_a": ("You come in along the water and turn a corner, and there's a dead straight avenue with a manor at the far end looking down its nose at you. The left side is lawns and a mirror pond. The right side is the drowned lanes, crooked as teeth, with one wall's worth of good manners between them. When the water's down, the lanes are the quick way to the manor.",
                "The avenue is 100 metres of nothing happening on purpose. That's the joke, but only if there's a hedge to be told off about.", 1, 0),
    "reach_b": ("The posh road is a causeway straight across a lagoon. The drowned huts are underneath it, on both sides, so everyone who lives there gets walked over daily by people in hats. The lanes duck under the road when the tide's out.",
                "You see the whole place from the first step, so there's less to find. The road round the edge is an oval.", 0, 1),
    "quay_a": ("A round harbour with the bell tower on a rock in the middle. You're always walking round it, it's always there, and there's one thin causeway out to it. At low tide you can cross the mud among the gnawed pilings.",
               "It's a ring round a pond. Very clear, slightly like being a bath toy.", 0, 1),
    "quay_b": ("One long breakwater curled like a beckoning finger, with the tower on the fingertip. You can see it straight across the water the moment you arrive, and have to walk all the way round to reach it: 45 seconds, or 29 over the mud at low tide.",
               "Houses only fit at the shoulder, so the rest is wind and rope. The bad end, where the foes are, is on your way to the tower.", 0, 0),
    "quay_c": ("The road is a figure of eight that crosses over itself, and the bell tower stands in the crook of the crossing. One half climbs round a hill of houses, the other goes round the harbour. You pass under the bridge, then twenty seconds later you're on top of it, wondering how. This is the one I'd most like to race.",
               "The crossing could confuse somebody on a first visit. The tower is right there to steer by, which should cure it.", 1, 0),
    "sluice_a": ("A straight canal in three steps, with a path down each side and catwalks over the top. You always know where you are: the Clog is at the top, the water comes down towards you, and with the locks drained you can walk along the bottom.",
                 "Two long straight paths, side by side. It's the least surprising map here, and it would lean on the machinery to be interesting.", 0, 0),
    "sluice_b": ("A beaver's lake held up by one big curved dam. Up top it's calm: water, trees, a lodge on an island. Then you walk to the edge of the dam and look down into a rock gorge with a catwalk strung across it and the Clog jammed in the bottom. When it bursts, the wave has somewhere properly horrible to go.",
                 "The road round the lake is a wobbly ring. The gorge floor only opens when the water's down.", 1, 1),
    "market_a": ("An old broken harbour wall with the whole market loose inside it, like a tea tray in a bath. You walk round the wall looking for wherever the boats have got to, and hop on at that tide's gangplank.",
                 "You spend a fair bit of time on the wall, which has no shops on it. Ring again.", 0, 1),
    "market_b": ("The market is one long string of boats tied to a post, and the tide swings it round like the hand of a clock. Low points it at the lantern boat, middle at the smuggler, high at Mortlake. Same stalls every time, but a different door at the end. It's the easiest one to understand by watching it once.",
                 "Only one string of boats, so a crowd would clog it. Getting to Mortlake means waiting for high tide, or ringing the bell.", 1, 0),
    "market_c": ("Four little clumps of boats. At low tide they huddle in the middle and you can step from one to the next. As the water rises they sulk off to the edges, each to its own corner, reached from the road on stilts.",
                 "The most to explore and the easiest to lose a shop in. The road round it is a ring.", 0, 1),
    "cypress_a": ("One road folding back on itself down the hill, with a terrace of homes on each fold and a rope walk dropping straight through the lot. Each fold is one level of the sneak, seen side on, which is what the fixed camera wants. The back of Croaksworth's manor is along the top, with the geese.",
                  "The folds are long and a bit alike. The crag, the pool and the porch have to do the work of telling you which one you're on.", 1, 0),
    "cypress_b": ("One absurdly big tree. A lane curls up round it like peel, with homes the whole way, and Croaksworth's private tree house at the top. You can see the tree from the other end of town.",
                  "This one gives him a second house, away from the manor. It's a ring with a curl in it, and hiding on a curve is harder to read from a fixed camera.", 0, 1),
    "cypress_c": ("Two banks facing each other over a black creek. Ordinary homes on one side, the back of the manor on the other, rope walks between. You can stand among the washing lines and watch his searchlights work before you try anything.",
                  "Lovely for spying, less of a climb. The road round both banks is a stretched ring.", 0, 1),
    "sunken_a": ("A tidy grid of old streets with pieces missing. You set off down a perfectly sensible road and it stops at a hole full of sea. The glass garden is off the bottom edge, seen through the gaps.",
                 "It's the only square-cornered place in town, which feels right for older people with rulers. You could walk past a set piece and never know.", 0, 0),
    "sunken_b": ("One long street, winding down and down from the steps, with the library, the kitchen and the old square met in that order, and the glass garden glowing at the very bottom. You can't miss anything and nothing tells you where to go. The sea wall takes you home.",
                 "Hardly any choice of route until the way back. For four set pieces and a hush, I think that's the point.", 1, 0),
}


def thin(l, e=.35):
    """Drops points that sit on the line anyway."""
    if len(l) < 3: return l
    (ax, ay), (bx, by) = l[0], l[-1]
    n = ((bx - ax) ** 2 + (by - ay) ** 2) ** .5
    d = [abs((bx - ax) * (ay - y) - (ax - x) * (by - ay)) / n if n > .01 else ((x - ax) ** 2 + (y - ay) ** 2) ** .5 for x, y in l]
    i = max(range(len(l)), key=d.__getitem__)
    return thin(l[:i + 1], e)[:-1] + thin(l[i:], e) if d[i] > e else [l[0], l[-1]]


def main(src, out):
    lap = os.path.join(os.path.dirname(__file__), "..", "lap.py")
    data = []
    for d in ORDER:
        drafts = []
        for f in sorted(f for f in os.listdir(f"{src}/baked") if f.startswith(d)):
            m = json.load(open(f"{src}/baked/{f}")); k = f[:-5]
            said = subprocess.run([sys.executable, lap, f"{src}/baked/{f}"], capture_output=True, text=True).stdout
            assert said.startswith("PASS"), said
            line = lambda l: [round(v, 1) for p in thin(l) for v in p]
            walk, catch, fav, ring = TEXT[k]
            drafts.append(dict(k=k, letter=m["draft"], title=m["title"], size=m["size"], walk=walk, catch=catch, fav=fav, ring=ring, start=m["start"],
                lap=[int(v) for v in re.search(r"(\d+) m, about (\d+) s", said).groups()], far=max(v for n, v in m["walks"]["low"].items() if v),
                shapes=[[s["layer"], line(s["line"] + s["line"][:1])] for s in m["shapes"]],
                ways=[[w["kind"], w["w"], w["open"], 1 if w["up"] else 0, line(w["line"])] for w in m["ways"]],
                houses=[[round(v, 1) for v in h[:4]] + [round(h[4] * 57.3)] for h in m["houses"]], scatter=m["scatter"],
                pins=[[p["kind"], p["name"], p["x"], p["y"], p.get("w", 0) or p.get("r", 0), p.get("d", 0), p.get("a", 0)] for p in m["pins"]]))
        data.append(dict(id=d, name=m["name"], does=ABOUT[d][0], small=ABOUT[d][1], drafts=drafts))
    page = open(os.path.join(os.path.dirname(__file__), "page.html")).read()
    open(out, "w").write(page.replace("/*DATA*/", json.dumps(data, separators=(",", ":"), ensure_ascii=False).replace("<", "\\u003c")))
    print(len(data), "districts,", os.path.getsize(out) // 1024, "KB")


if __name__ == "__main__":
    main(*sys.argv[1:3])
