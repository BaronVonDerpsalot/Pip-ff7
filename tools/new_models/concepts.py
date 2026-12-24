#!/usr/bin/env python3
"""Paints the 2D concepts for the 23 Dec 2026 model batch (THE-293) on the RunPod ComfyUI pod, for Meshy to build from.

  python3 tools/new_models/concepts.py --dry-run
  python3 tools/new_models/concepts.py --pod <podId> --out <dir> [--ids a,b] [--seeds 101,202]

The painting itself (FLUX, the Ghibli stack, retries, skipping finished files) is tools/art/prop_concepts.py's.
Meshy bakes in whatever shading the picture has, so everything is asked for flat, evenly lit and alone on white."""
import argparse, json, os, sys, time, urllib.parse
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art"))
import prop_concepts as pc

LEAD = "Ghibli Art, GHIBSKY style painting, "
PROP = ("a single game prop concept, flat cel-shaded cartoon colours, simple chunky shapes, sparse dark red-brown ink lines, even soft front lighting, "
        "one object only, the whole object visible and centred, three-quarter view from slightly above, alone on an empty plain white background, ")
WHO = ("full body character design sheet of one single character, flat 2D cel shading, clean dark ink outlines, simple chunky shapes, no gradients, "
       "standing straight upright facing the viewer in a T-pose, both arms stretched straight out to the sides, empty open hands, legs slightly apart, "
       "whole body visible from ears to feet, alone on an empty plain white background, ")
WICK = ", Wickwater festival-town style, vermilion-red lacquered wood, jade-green glazed clay tiles, dark stained timber and brass fittings"
END = ", clean simple readable silhouette, nothing else in the picture"

WHO_IDS = {
    "squirrel_lady": "a friendly plump squirrel woman with rust-red fur and a cream face, big bushy tail behind her tied with a red ribbon, long mustard-yellow dress with a white apron",
    "squirrel_gent": "a cheerful upright squirrel man with grey-brown fur and a cream belly, bushy tail behind him, teal waistcoat, red neckerchief, short brown trousers",
    "otter": "a sturdy smiling otter with sleek dark brown fur and a pale throat, thick short tail, blue striped sleeveless shirt and a long canvas apron",
    "hedgehog": "a round old hedgehog grandmother with short brown spines down her back, cream face, small round spectacles, a knitted lilac shawl and a long green skirt",
    "mouse_child": "a small mouse child with big round ears and soft grey fur, red and cream striped jumper, short blue trousers, thin tail",
    "frog_granny": "a short stout old frog grandmother with olive-green skin and a pale belly, a spotted red headscarf tied under her chin, a long brown dress with a cream apron",
    "frog_slim": "a tall thin elegant frog gentleman with bright green skin, a small round vermilion hat with a turned-up brim, a gold festival sash over a cream shirt, long dark trousers",
}
# The grim batch: the shrooms and their minions, spoiled things that never explain themselves (docs/story: "The shrooms").
GRIM = ("grim dark fairytale mushroom monster, stocky squat proportions with a huge head and short thick legs, one giant fleshy mushroom cap growing straight out of the skull, "
        "pale gills under the cap, no neck, no hat, menacing and rotten, matte muted sickly colours of bone, bruise purple, mould green and rust, ")
GRIM_IDS = {
    "shroom_warlord": "a hulking mushroom warlord, a vast cracked black-red toadstool cap, two pale burning eyes in deep shadow under it, spiked rusted iron shoulder plates, a torn dark red loincloth, huge iron gauntlets",
    "shroom_priest": "a sinister mushroom priest, a tall drooping bone-white bell-shaped toadstool cap that covers the eyes, a thin grim stitched mouth, long ragged purple-black robe over short legs, long pale fingers",
    "shroom_butcher": "a fat bloated mushroom butcher, a lumpy wide brown toadstool cap covered in blisters, tiny mean white eyes, a wide jaw of blunt teeth, grey-green skin, a stained leather apron over a huge belly, massive forearms",
    "shroom_captain": "a cruel mushroom army captain, a tall dark-red toadstool cap with pale warts, one glowing eye and one eye sewn shut, pale fungus skin, long dark military coat with tarnished brass buttons, tall boots",
    "shroom_jailer": "a heavy mushroom jailer, stacked grey shelves of bracket fungus growing out of the head, a rusted iron mask bolted over the whole face with one glowing eye slit, bare grey arms wrapped in chains, ring of keys on the belt",
    "shroom_stalker": "a creeping mushroom stalker, a tall ink-black ink-cap toadstool head melting and dripping at the edges, two round blank white eyes, black wiry body wrapped in torn grey rags, long clawed hands",
    "shroom_brute": "a giant mushroom brute, a swollen mould-green toadstool cap grown over with little orange mushrooms, small glowing eyes, a wide crooked jaw of tusks, enormous fists, tiny legs, ragged shorts",
    "shroom_witch": "a hunched old mushroom witch, a wide ragged violet toadstool cap with a curled frilly rim, long crooked nose, glowing sickly yellow eyes, shawl of cobweb and roots, bony hands",
    "minion_sporeling": "a small nasty mushroom goblin child, an oversized spotted sickly-yellow cap, a huge grin of tiny sharp teeth, round black eyes, skinny little arms and legs, a loincloth of dead leaves",
    "minion_rotcap": "a small hunched mushroom goblin, a dark rotten split cap with a bite out of it, one big bulging pale eye and one tiny one, long arms, bandy legs, a rope belt",
    "minion_bonecap": "a small skeletal mushroom creature, a bleached white cap shaped like a skull with dark hollow eyes, thin stick body with ribs showing, knobbly knees",
    "minion_mouldling": "a small squat furry mould creature, covered in shaggy grey-green mould fur, a tiny red mushroom growing on top of its head, wide mouth, angry little orange eyes, stubby arms and legs",
}
PROP_IDS = {
    # the dev log's ending (THE-263): the sky pilot's plane
    "biplane": "a small chunky toy-like 1940s biplane, vermilion-red fuselage with cream wings, two stacked straight wings joined by dark timber struts, one big empty open cockpit with a leather rim, a wooden two-blade propeller on a rounded nose, two fat black wheels, a small tail fin, no pilot, seen from the side and slightly above",
    # foes for the platformer and the battles
    "foe_burr": "a grumpy round chestnut burr creature covered in thick blunt purple-brown spikes, two angry yellow eyes, two stubby little feet",
    "foe_puff": "a fat round spore puffball mushroom creature, pale lilac with darker spots, sleepy cross eyes, puffed cheeks, two tiny feet, a small frilly cap",
    "foe_crab": "a small squat swamp crab creature with a mossy dark teal shell, two big round claws and grumpy eyes",
    # story
    "piano": "a small cream-painted grand piano with its lid propped open, gold trim, three turned legs, seen from the keyboard side" ,
    "festival_drum": "a big round festival barrel drum lying on a short wooden cradle, vermilion lacquered sides, a cream drum skin fixed with a ring of brass studs" + WICK,
    "toad_gate": "a firmly shut garden gate of dark planks set in a short section of tall clipped green hedge, coloured rags stuffed in every gap, a blank wooden board hung crooked on it by one nail",
    "treaty_stone": "a tall unpainted grey standing stone with one webbed footprint carved into its face, the left half dark wet stone covered in green moss, the right half pale dry stone, plain natural stone colours only",
    "nutkeep": "a giant thick old hollow tree trunk with no branches, cut off flat at the top, a small round wooden door at the bottom, two tiny lit windows higher up, a rope ladder hanging down its side, thick roots spreading at the base",
    "listening_horn": "a huge brass listening horn with a wide flared bell mounted on a dark timber stand with a turning wheel" + WICK,
    "foot_bath": "a round stone foot bath basin full of pale blue water, a rim of flat stones to sit on, mossy rocks round one side",
    "clock_tower": "a tall slender timber clock tower building, one big round cream clock face, a curved jade-green tiled roof with upturned eaves, vermilion corner posts, stone base" + WICK,
    "festival_stove": "a big outdoor brick stove with two arched fire mouths, stacked high with copper pots and pans, a stubby chimney",
    "registration_desk": "a small dark timber trestle desk with three rubber stamps on a little stand, three inkpots in a row, a tin cash box and a neat pile of paper",
    "glow_reed": "a botanical plant, a tall clump of cattail bulrushes: straight thick green stems, long blade leaves, and one much bigger glowing golden cattail head in the middle, plant only, no animal",
    # the town's own kit: these stand in every square
    "barrel": "a dark timber barrel with two brass hoops and one painted vermilion band, a round wooden lid",
    "crate": "a plain square timber crate with rope handles on the sides and a slatted lid",
    "bench": "a long slatted dark timber bench with curved vermilion-lacquered arms and short sturdy legs, front view",
    "stall_a": "a small timber market stall with a counter, a sloping cloth awning in vermilion and cream stripes on four poles, front view" ,
    "stall_b": "a small timber market stall with a counter, a sloping cloth awning in jade green and cream stripes on four poles, small paper lanterns along the front edge",
    "dumpling_cart": "a dumpling stand on two wheels with a tall stack of round bamboo steamers on a small stove, a vermilion cloth hood over it",
    "lantern_rack": "a tall wooden rack hung with round paper lanterns in red, white and gold",
    "ice_cream_counter": "an ice cream counter with red and cream stripes, a glass-fronted case of round tubs of coloured ice cream, a big model ice cream cone on top",
    "rock_mossy": "one rounded grey boulder with a cap of green moss and two small stones beside it, plain natural stone colours",
    "stone_frog": "a small round-bellied frog statue carved from plain weathered grey stone, sitting on a low stone plinth, eyes shut tight, both hands pressed over its ears, a patch of moss on its head, a little vermilion cloth bib round its neck",
    "festival_arch": "a wide timber festival archway of two tall vermilion posts and a crossbar wound with gold and cream cloth bunting, three round paper lanterns hanging from it, front view",
    "well": "a round stone water well with a small jade-green tiled roof on two vermilion posts and a wooden bucket on a rope",
    # festival and treats
    "game_stall": "a festival game stall with bright red and yellow cloth curtains on both sides and three stepped shelves of small wooden prize toys",
    "ring_toss": "a ring toss stand of stepped wooden shelves holding rows of green glass bottles, wooden rings hanging from a peg on the side",
    "float_lantern": "a square paper lantern sitting on a small floating raft of folded green leaves, warm cream paper",
    "ice_cream_cone": "a big ice cream cone with two round scoops, strawberry pink and mint green, a red cherry on top, a crisp golden waffle cone, front view",
    "sundae": "a tall glass ice cream sundae with three coloured scoops, whipped cream, a red cherry and a wafer stick",
    "sym_mushroom": "one chubby red toadstool with big white spots and a thick cream stalk, front view",
    "sym_lily": "one round green lily pad with a notch cut in it and a big pink water lily flower sitting in the middle",
    "sym_cattail": "one short chubby cattail bulrush with a fat brown velvet head and two curved green leaves, front view",
    "sym_acorn": "one big glossy brown acorn with a textured cup hat and a little stem, standing upright, front view",
    "sym_pompom": "one round fluffy violet wool pom-pom with a small gold bell and a loop of string on top",
    "sym_frog": "one cute round green frog sitting, big eyes on top of its head, wide smile, front view, very simple toy shape",
    "sym_firefly": "one cute round firefly toy with two small pale wings, dark head with big eyes, a glowing yellow round tail, front view",
    "sym_snail": "one cute snail toy with a big orange spiral shell and a cream body, two eye stalks, side view",
}
EXTRA = {"woman": LEAD + "a single character concept, flat 2D cel shading, clean outlines, a gentle young woman with long wavy light brown hair sitting on the ground with "
         "her legs folded under a very wide spread pale lavender dress, hands resting in her lap, calm kind face, front three-quarter view, the whole figure visible, "
         "alone on an empty plain white background, clean simple readable silhouette, nothing else in the picture"}


def prompts():
    out = {k: LEAD + WHO + v + END for k, v in WHO_IDS.items()}
    out.update({k: LEAD + PROP + v + END for k, v in PROP_IDS.items()})
    out.update({k: LEAD + GRIM + WHO + v + END for k, v in GRIM_IDS.items()})
    out.update(EXTRA)
    return out


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--ids", default=""); a.add_argument("--seeds", default="101,202"); a.add_argument("--pod"); a.add_argument("--out", default="concepts")
    a.add_argument("--dry-run", action="store_true")
    a = a.parse_args()
    all_ = prompts()
    ids = a.ids.split(",") if a.ids else list(all_)
    jobs = [(i, int(s)) for s in a.seeds.split(",") for i in ids]
    print(len(ids), "ids,", len(jobs), "images")
    if a.dry_run or not a.pod:
        return
    base = f"https://{a.pod}-8188.proxy.runpod.net"
    os.makedirs(a.out, exist_ok=True)
    queued = []
    for i, s in jobs:
        name = f"{i}_s{s}"
        f = os.path.join(a.out, name + ".png")
        if not (os.path.exists(f) and os.path.getsize(f)):
            queued.append((f, pc.call(base, "/prompt", {"prompt": pc.graph(all_[i], "the293_" + name, s, "stack")})["prompt_id"]))
    print("queued", len(queued), flush=True)
    for f, pid in queued:
        while pid not in (h := pc.call(base, f"/history/{pid}")):
            time.sleep(3)
        for o in h[pid]["outputs"].values():
            for im in o.get("images", []):
                q = urllib.parse.urlencode({"filename": im["filename"], "subfolder": im.get("subfolder", ""), "type": im.get("type", "output")})
                open(f, "wb").write(pc.call(base, "/view?" + q, raw=True))
        print("saved", os.path.basename(f), flush=True)


if __name__ == "__main__":
    main()
