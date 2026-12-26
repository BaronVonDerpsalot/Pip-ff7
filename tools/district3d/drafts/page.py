"""Builds the comparison page from divide.py's shapes: python3 page.py out.json data/districts/wickwater.json index.html"""
import json, sys
maps = json.load(open(sys.argv[1]))
ww = json.load(open(sys.argv[2]))
sq = {s["id"]: s for s in ww["squares"] if s.get("district") == "Lantern Market"}
st = [s for s in ww["streets"] if s.get("district") == "Lantern Market"]
pt = lambda e: sq[e]["c"] if isinstance(e, str) else e
wick = {"discs": [[*s["c"], s["r"]] for s in sq.values()], "lines": [[*pt(s["a"]), *pt(s["b"])] for s in st if not (isinstance(s["a"], str) and s["a"] not in sq) and not (isinstance(s["b"], str) and s["b"] not in sq)]}
html = open(__file__.replace("page.py", "page.html")).read()
open(sys.argv[3], "w").write(html.replace("/*DATA*/", "const M=%s,WW=%s;" % (json.dumps(maps, separators=(",", ":")), json.dumps(wick))))
