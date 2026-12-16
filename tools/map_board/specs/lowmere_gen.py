"""Writes tools/map_board/specs/lowmere.json (region 4, small finale region). Usage: python lowmere_gen.py <out.json>.
Clone of wickwater_gen.py's shape. Settled story: DECISIONS 2026-12-16 (world brainstorm, round 3, and the flavour line)."""
import json, sys, re
SH = re.compile(r"^(block|cyl|roof)\s+([\d.]+)x([\d.]+)(?:x([\d.]+))?(?:\s*@\s*(-?[\d.]+):(-?[\d.]+))?(?:\s*\^\s*([\d.]+))?(.*)$")

def hero(props, k=1.8):
    out = []
    for tok in [t.strip() for t in props.split(",")]:
        m = SH.match(tok)
        if m and m.group(5) is not None and abs(float(m.group(5))) <= 3 and -3.5 <= float(m.group(6)) <= 1:
            f = lambda v: ("%g" % round(float(v) * k, 1))
            dims = "x".join(f(v) for v in m.group(2, 3, 4) if v)
            pos = "@%s:%s" % (f(m.group(5)), f(m.group(6)))
            up = (" ^" + f(m.group(7))) if m.group(7) else ""
            tok = "%s %s %s%s%s" % (m.group(1), dims, pos, up, m.group(8))
        out.append(tok)
    return ", ".join(out)

def S(key, name, shot, kind, props, purpose, pip, art, env="ext", notes="", overworld="", look=""):
    if shot == "close":
        props = hero(props)
    d = {"key": key, "name": name, "shot": shot, "kind": kind, "env": env, "props": props,
         "purpose": purpose, "pip": pip, "artPrompt": art}
    if notes: d["notes"] = notes
    if overworld: d["overworld"] = overworld
    if look: d["look"] = look
    return d

def T(type_, name, *scenes):
    return {"type": type_, "name": name, "scenes": list(scenes)}

basin = {
    "name": "Smoke Basin",
    "purpose": "A short descent into the drowned old town, where purple smoke pools like water and wisps take the shapes of the villagers Pip woke.",
    "notes": "Everything drains down here, and so does all the swirl-smoke that drifted off when a villager woke (story-all: Hub 4). The wisps are the three regions' villagers, one tail each; they only watch and point the way down. Nobody lives here. Pip arrives at the rim, walks down, and ends at the Arena gate. Hint only, never a confirmation, that the murk is behind the general (story-all: the murk as infection).",
    "style": ["a drowned old town at the bottom of a basin", "purple smoke pooling in the streets like water",
              "slate and grey broken walls", "pale wisps in the shapes of small creatures", "dread, hush, night"],
    "centre": S("c", "Rim Square", "wide", "plaza",
                "block 8x4x1.5 @0:-5, pillar x4, lowwall x4, lamp x2, rock x3",
                "The old town square at the rim of the basin, where the road ends and the smoke begins.",
                "Stops at the edge and looks down into the purple haze.",
                "Wide shot: a ruined cobbled square at the rim of a vast basin, broken roofless walls stepping down into a lake of slow purple smoke, a few pale wisps drifting over it.",
                look="square"),
    "tails": [
        T("landmark", "Way in",
          S("a1", "Rim Road", "wide", "lane", "lowwall x4, lamp x2, rock x3, sign x1",
            "The last stretch of road before the town, pebbled and cracked.",
            "Arrives from the overworld; the region's way in.",
            "Wide shot: a pebbled dirt road runs between low grey walls towards a basin full of purple smoke, a broken signpost at the verge.",
            notes="Main road to the 3D overworld: Pip first arrives here.", overworld="main")),
        T("street", "The descent",
          S("d1", "Broken Stair", "mid", "lane", "lowwall x4, pillar x2, heap x2, rock x3",
            "A wide stair of slate steps, half fallen, going down into the haze.",
            "Picks his way down the cracked steps.",
            "Mid shot: a broad broken staircase of grey slate descends between roofless walls into drifting purple smoke."),
          S("d2", "Drowned Lane", "mid", "lane", "lowwall x4, bush x2, log x1, pond x1",
            "A lane where smoke lies knee-deep like still water.",
            "Wades through smoke that is not quite water.",
            "Mid shot: a narrow pebbled lane between broken walls, purple smoke lying across it like a shallow pool, moss on the stones."),
          S("d3", "Bridge of Wisps", "mid", "lane", "bridge x1, lowwall x2, pillar x2, lamp x2",
            "A low stone bridge over the deepest smoke, last stop before the Arena.",
            "Crosses the bridge, wisps lining its rails.",
            "Mid shot: an arched slate bridge crosses a river of purple smoke, pale wisps perched along its rails, a great dark gate at the far end.",
            notes="Leads to the Arena.", look="overlook")),
        T("lore", "Wickwater's wisps",
          S("b1", "Frog Wisps", "mid", "yard", "lowwall x3, pillar x2, rock x2, bush x2",
            "A yard where pale wisps in the shapes of frogs and herons sit in rows, facing the haze.",
            "Recognises the villagers he woke at the festival.",
            "Mid shot: a ruined yard where pale glowing wisps shaped like frogs and herons sit in neat rows on broken steps, purple smoke at their feet."),
          S("b2", "Lantern Wisp", "close", "yard", "block 3x1.4x1.2 @0:-1, rock x2, lamp x1",
            "A single wisp holding a ghostly paper lantern on a broken plinth.",
            "Offers it a nod; it points down the stair.",
            "Close shot: a small pale wisp shaped like a frog holds up a faint glowing paper lantern on a cracked stone plinth, smoke curling round it.")),
        T("lore", "Tidesend and Tendwell wisps",
          S("c1", "Bayou Wisps", "mid", "yard", "lowwall x3, log x2, pond x1, stump x2",
            "A sunken yard where wisps shaped like otters and newts drift over a smoke-filled pool.",
            "Recognises the villagers from the bayou and the garden.",
            "Mid shot: a sunken ruined yard with a pool of purple smoke, pale wisps shaped like otters and newts floating over it, a rosette-shaped wisp among them."),
          S("c2", "Rosette Wisp", "close", "yard", "block 3x1.4x1.2 @0:-1, bush x2, stump x1",
            "A wisp wearing a ghostly prize rosette on a mossy stump.",
            "Smiles at it; it fades a little, pleased.",
            "Close shot: a small pale wisp shaped like a rabbit proudly wears a faint rosette on a mossy stump, purple smoke drifting behind it.")),
        T("vista", "Rim ledge",
          S("g1", "Rim Ledge", "wide", "clearing", "lowwall x3, rock x4, bush x3, tree x1",
            "A broken ledge high on the rim with the whole drowned town below.",
            "Sees the Arena at the bottom and takes a breath.",
            "Wide shot: from a high broken ledge the whole drowned town lies below, rooftops missing, smoke pooling to a great round arena at the bottom.",
            look="overlook")),
    ],
    "joins": [["d1", "g1"], ["b1", "c1"], ["d2", "b2"]],
}

arena = {
    "name": "The Arena",
    "purpose": "The old town's great round arena at the bottom of the basin, where the general waits and the three-phase fight is fought.",
    "notes": "Nobody lives here. The fight has one mechanic per phase: 1 music and lights (the Stage), 2 flooding the basin (the Sluice), 3 growing vines to bind him (the Vine Wall). The general twitches, as if listening, and escapes at the end (story-all: Hub 4: the general). The second road to the overworld opens both ways once the general has escaped.",
    "style": ["a round drowned arena of slate and grey stone", "purple smoke pooling on the floor",
              "broken tiers, a toppled stage, a rusted sluice, bare vine-choked walls", "night, dread"],
    "centre": S("c", "Arena Floor", "wide", "plaza",
                "block 10x5x1 @0:-5, pillar x6, lowwall x4, heap x2, lamp x2",
                "The great round floor of the arena, smoke pooling in its middle.",
                "Faces the general across the floor.",
                "Wide shot: a huge round arena floor of cracked slate ringed by broken tiers, purple smoke pooling in the middle, a toppled stage on one side and a rusted sluice on the other.",
                look="grand"),
    "tails": [
        T("street", "Gate in",
          S("a1", "Arena Gate", "wide", "lane", "arch x1, pillar x4, lowwall x2, lamp x2",
            "The great dark gate that opens from the bridge onto the arena floor.",
            "Steps through; the gate shuts behind.",
            "Wide shot: a huge slate gateway opens onto a round arena floor full of purple smoke, the bridge behind and a vast shape waiting in the middle.",
            notes="Gated from Smoke Basin's Bridge of Wisps.", look="grand")),
        T("quest", "Phase 1: music and lights",
          S("b1", "Toppled Stage", "mid", "yard", "block 6x3x1 @0:-5, pillar x2, lamp x4, bench x2",
            "A toppled stage ringed with dead lamps, where the music and the lights must be kept going.",
            "Keeps the music and lights going while the general swings.",
            "Mid shot: a toppled slate stage with rows of dark lamps and a heap of broken instruments, purple smoke creeping across it."),
          S("b2", "Lamp Wall", "close", "yard", "block 4x1.2x2.4 @0:-2, lamp x4, rock x2",
            "A wall of dead lamps that flare back to life with the music.",
            "Relights them one by one.",
            "Close shot: a wall of dark paper lanterns on a broken slate frame, one flaring back to life, purple smoke below.",
            notes="Phase 1 beat.")),
        T("quest", "Phase 2: the flood",
          S("c1", "Sluice Gate", "close", "yard", "block 4x1.6x2.6 @0:-2, pillar x2, rock x2",
            "A rusted sluice at the bottom of the basin that floods the arena when opened.",
            "Heaves the wheel and lets the basin drown the general's footing.",
            "Close shot: a huge rusted iron sluice gate set in a slate wall, a great wheel beside it, smoke and water seeping through the cracks.",
            notes="Phase 2 beat: flooding the basin."),
          S("c2", "Flood Steps", "mid", "lane", "lowwall x4, pond x1, rock x3, pillar x2",
            "Broken steps at the arena's edge that the rising water covers.",
            "Climbs as the water rises round the general.",
            "Mid shot: broken slate steps at the arena's edge with dark water rising across them, purple smoke floating on top.")),
        T("quest", "Phase 3: the vines",
          S("d1", "Vine Pillars", "mid", "yard", "pillar x6, bush x4, stump x2, lowwall x2",
            "Bare pillars round the rim where growing vines can bind the general.",
            "Grows the vines up the pillars and across the floor.",
            "Mid shot: a ring of broken slate pillars bare of leaves, a few green tendrils just starting to climb them, purple smoke below."),
          S("d2", "Old Trellis", "close", "yard", "block 4x1x2.4 @0:-2, bush x3, heap x1",
            "A rotted trellis where the first vine shoot takes hold.",
            "Waters the shoot and watches it climb.",
            "Close shot: a rotted slate and iron trellis with one bright green shoot climbing it, purple smoke curling round its base.",
            notes="Phase 3 beat: growing vines.")),
        T("landmark", "The general's seat",
          S("e1", "General's Seat", "close", "yard", "block 4.5x2.5x3 @0:-2, pillar x2, lamp x1",
            "A huge broken throne of slate where the general waits between phases.",
            "Watches the general pause, as if listening to something.",
            "Close shot: a huge cracked slate throne with a rusty mace leaning against it, purple smoke gathering at its foot.",
            notes="The general twitches here, mid-sentence, as if listening (clue, not confirmation).")),
        T("street", "Far gate",
          S("f1", "Far Gate", "wide", "lane", "arch x1, lowwall x4, rock x3, lamp x2",
            "The far gate on the arena's other side, a road climbing out of the basin.",
            "Leaves by the road once the general has escaped.",
            "Wide shot: a broken gateway on the far side of the arena opens onto a pebbled road climbing out of the smoke towards a distant horizon.",
            notes="Second road to the 3D overworld, far side of the region. Opens both ways once the general has escaped.", overworld="second")),
    ],
    "joins": [["b2", "c1"], ["c2", "d1"], ["a1", "e1"]],
}

region = {
    "name": "Lowmere",
    "flavour": "drowned",
    "purpose": "Region 4, the finale: a drowned old town at the bottom of a basin where the purple smoke pools, and where Pip faces the general.",
    "notes": "Proposal for the user to correct, from DECISIONS 2026-12-16. Small on purpose: two districts, a Smoke Basin descent into the Arena, about 20 scenes (the recipe's 60 to 80 is for full regions). Nobody lives here: only wisps, in the shapes of villagers Pip woke in Wickwater, Tidesend and Tendwell. Fight: music and lights, then flooding the basin, then growing vines, one mechanic per phase. Roads to the 3D overworld: main at Rim Road (Smoke Basin, first arrival), second at the Far Gate (the Arena's far side), opening both ways once the general has escaped.",
    "style": ["modern Ghibli hand-painted game screen", "night", "fixed camera raised about 45 degrees",
              "a drowned old town in a basin of slate and grey broken roofless walls and pebbled dirt",
              "purple smoke pooling like water", "dread, hush", "no people, no real-world signage"],
    "districts": [basin, arena],
    "districtLinks": [["Smoke Basin", "The Arena"]],
    "gates": [["Smoke Basin:d3", "The Arena:a1"]],
}
json.dump({"regions": [region]}, open(sys.argv[1], "w"), indent=1, ensure_ascii=False)
