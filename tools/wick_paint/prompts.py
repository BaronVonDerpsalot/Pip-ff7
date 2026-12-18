"""Prompt for one board scene, built from its blockout (THE-161). Order (docs/plans/region-looks.md): shot words,
the named blockout kinds and roads (anything unnamed gets repainted as something else), then the scene's own art prompt from the board, the region's materials,
the shared ending, light last. Day prompts drop glow and lit words; people words are dropped (people come from the engine)."""
import re
HI = "High-angle wide shot looking down from above, three-quarter overhead view"
LOW = "Low wide shot at eye level looking across the scene"
MID = "Mid shot at slightly raised eye level, looking along the scene"
CLOSE = "Close shot at slightly raised eye level, looking straight ahead"
KINDS = [("wall", "timber houses with flared tiered roofs of green clay tiles and vermilion-red posts and trim"),
         ("stall", "festival market stalls with cloth awnings"), ("awning", "cloth awnings"), ("lamp", "lamp posts"),
         ("log", "wooden benches"), ("fence", "low wooden fences"), ("bush", "round green bushes"), ("canopy", "leafy trees with thick trunks"),
         ("crate", "wooden crates"), ("barrel", "wooden barrels"), ("rock", "grey rocks"), ("stone", "a carved stone"),
         ("water", "still pond water"), ("deck", "a plank deck")]
REGION = "a festival lantern town, strings of unlit red and white paper lanterns, cloth bunting, steam rising from vents"
ENDING = ("moss and grass softening the roof edges and kerbs, potted plants and everyday clutter, towering white cumulus clouds in a deep blue sky, "
          "distant hills fading blue in the haze, hand-painted animated-film background, visible brush texture, crisp and high definition, no grain, no people")
LIGHT = "golden late afternoon, low warm sun, long soft shadows"
TRIG = "Ghibli Art, GHIBSKY style painting, "
DROP = r"\b(glowing|lantern-lit|lit|bathers[^,.]*|a few figures[^,.]*|figures[^,.]*|people[^,.]*|crowd[^,.]*|cheering[^,.]*)\b"
def shot(cam, env):
    h, d = cam.get("h"), cam.get("d")
    if h == "high": return HI
    if h == "low": return LOW
    return CLOSE if d == "close" else MID
def build(m):
    art = re.sub(r"^(Wide|Mid|Close) shot:\s*", "", (m.get("artPrompt") or "").strip())
    art = re.sub(DROP, "", art, flags=re.I); art = re.sub(r"\s*,\s*(,\s*)+", ", ", art).strip(" ,.")
    r = m["roles"]; names = [t for k, t in KINDS if r.get(k)]
    if not r.get("wall"): art = re.sub(r"\b(houses?|cottages?|buildings?)\b", "", art)
    np_ = r.get("path", 0)
    roads = ("paved stone roads leading off like the spokes of a wheel, the roads run out of the picture" if np_ >= 5
             else "a paved stone road that runs out of the picture")
    env = "indoors, " if m.get("env") == "int" else ""
    # blockout kinds first: they hold the layout; the board's art prompt only adds flavour (it can name things the blockout lacks)
    return TRIG + f"{shot(m.get('cam') or {}, m.get('env'))}: {env}{roads}, {', '.join(names)}; {art}; {REGION}, {ENDING}, {LIGHT}"
if __name__ == "__main__":
    import json, sys
    M = json.load(open(sys.argv[1]))
    for s in (sys.argv[2:] or list(M)[:3]): print(s, "\n ", build(M[s]), "\n")
