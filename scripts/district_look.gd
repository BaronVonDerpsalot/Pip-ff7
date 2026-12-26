class_name DistrictLook
extends RefCounted
## The look of each Wickwater district: a small table of colours and picks the 3D builder (district_3d.gd) reads
## while it builds a chunk, so the districts differ without any new meshes or extra draw calls. Everything here is a colour,
## a pick from models we already load, or one shared material. Lantern Market is the reference look (nothing changed).
## The words behind each row are in docs/plans/district-looks.md.

## Indices into the town kit's `houses` (scripts/towns/): 0 single, 1 shop, 2 inn, 3 stilt, 4 Tiny Treats house_a, 5 house_b, 6 shop, 7 reed hut, 8 lily house, 9 toad cottage, 10 barrow shed, 11 terrace row (pinned only).
const DEFAULT := {
	"houses": [0, 1, 2, 3, 4, 5, 6],
	"house_tint": Color(1.0, 0.97, 0.92),
	"kit_pals": [],
	"dirt": [Color("c7a572"), Color("a98655")],
	"paving": [Color("bdb29c"), Color("968c7a")],
	"lane": Color("c9ab7a"),
	"bunting": [Color("d9402f"), Color("f2c14e"), Color("3f9bb0"), Color("f4efe2"), Color("7bb35a")],
	"banner": Color(0, 0, 0, 0),
	"tree_tint": Color(0.95, 1.0, 0.5),
	"npc_tint": Color.WHITE,
	"npc_hue": 0.0,
	"skins": [0, 1, 2, 3],
}

const TABLE := {
	# Brass and stone, the organ's pipes over everything: warm cream plaster, rust and gold, a pale flagstone floor.
	"Organ Courtyard": {
		"houses": [1, 2, 6, 5, 4],
		"house_tint": Color(1.06, 0.97, 0.84),
		"kit_pals": [[Color("e0d2a8"), Color("b8742e"), Color("8a5424")], [Color("d9cfa8"), Color("a8602e"), Color("7a4620")]],
		"dirt": [Color("c9b48a"), Color("aa9468")],
		"paving": [Color("d6cdb6"), Color("aea48c")],
		"bunting": [Color("e0a83a"), Color("f4efe2"), Color("b8742e"), Color("e0a83a")],
		"banner": Color("c98a2a"),
		"tree_tint": Color(1.0, 0.95, 0.55),
		"npc_tint": Color(1.0, 0.95, 0.84),
		"npc_hue": 0.03,
		"skins": [1, 3],
	},
	# The festival heart: the reference look, and the only district with the full red, gold and teal bunting.
	"Lantern Market": {},
	# Boardwalks over the pond: low, damp and green. Stilt houses, teal walls, grey-green planks and silty ground.
	"Reed Row": {
		"houses": [7, 3, 7, 0, 7, 9, 7, 3, 8, 7],
		"house_tint": Color(0.84, 1.0, 0.96),
		"kit_pals": [[Color("4a9a8a"), Color("5a7a6a"), Color("3a5a4c")], [Color("6aa08a"), Color("7a8a62"), Color("55663f")], [Color("3f8f78"), Color("5a7a6a"), Color("3a5a4c")]],
		"dirt": [Color("a89870"), Color("867a52")],
		"paving": [Color("8c8a68"), Color("626148")],
		"lane": Color("a39868"),
		"bunting": [Color("5aa68a"), Color("f4efe2"), Color("3f9bb0"), Color("a6c860")],
		"banner": Color("3f9a82"),
		"tree_tint": Color(0.7, 1.0, 0.6),
		"npc_tint": Color(0.9, 1.0, 0.95),
		"npc_hue": -0.04,
		"skins": [0, 2],
	},
	# A summer park: bright pastels, paler floors, big round trees, pink and yellow bunting.
	"Bandstand Green": {
		"houses": [4, 5, 10, 0, 4, 5, 10, 1],
		"house_tint": Color(1.08, 1.0, 1.0),
		"kit_pals": [[Color("e8c0b0"), Color("c9743e"), Color("9a5530")], [Color("f0dca0"), Color("d9805a"), Color("a85a3a")], [Color("c8dcb4"), Color("c9743e"), Color("9a5530")]],
		"dirt": [Color("d6b684"), Color("bf9a68")],
		"paving": [Color("e6c8b0"), Color("c29e86")],
		"lane": Color("d4b684"),
		"bunting": [Color("ee7aa0"), Color("f6d860"), Color("f4efe2"), Color("7ac0e0")],
		"banner": Color("e8709a"),
		"tree_tint": Color(1.0, 1.0, 0.6),
		"npc_tint": Color(1.05, 1.0, 1.0),
		"npc_hue": 0.08,
		"skins": [0, 3, 1],
	},
	# Officialdom up the hill: cool slate floor, cream and grey plaster, few house kinds, navy and white flags.
	"Committee Hall": {
		"houses": [2, 10, 2, 1, 6],
		"house_tint": Color(0.9, 0.95, 1.05),
		"kit_pals": [[Color("d8d6c8"), Color("55607a"), Color("3a4258")], [Color("c4c8cc"), Color("4a5870"), Color("343e52")]],
		"dirt": [Color("a8a290"), Color("8a8472")],
		"paving": [Color("7f8794"), Color("565c68")],
		"lane": Color("a8a290"),
		"bunting": [Color("34457a"), Color("f4efe2"), Color("34457a"), Color("c8a850")],
		"banner": Color("34457a"),
		"tree_tint": Color(0.8, 0.95, 0.7),
		"npc_tint": Color(0.88, 0.92, 1.0),
		"npc_hue": 0.02,
		"skins": [3, 1],
	},
	# Tiled bathhouses in the steam: deep brick red roofs, dark wet stone, white and blue cloth.
	"Steam Baths": {
		"houses": [0, 1, 6, 5, 3],
		"house_tint": Color(1.05, 0.9, 0.84),
		"kit_pals": [[Color("e6d8c0"), Color("b84a32"), Color("8a3426")], [Color("d8b8a0"), Color("a83e2c"), Color("782a1e")], [Color("9ab8b0"), Color("b84a32"), Color("8a3426")]],
		"dirt": [Color("b09478"), Color("8a7258")],
		"paving": [Color("6c6a68"), Color("4a4846")],
		"lane": Color("b09478"),
		"bunting": [Color("f4efe2"), Color("5aa0d0"), Color("f4efe2"), Color("c8483a")],
		"banner": Color("c8483a"),
		"tree_tint": Color(0.7, 0.95, 0.65),
		"npc_tint": Color(1.0, 0.92, 0.9),
		"npc_hue": 0.06,
		"skins": [2, 0],
	},
}


## The look of a district by name; anything unnamed (the country lanes between districts) gets the default.
static func of(district: String) -> Dictionary:
	var out := DEFAULT.duplicate()
	if TABLE.has(district):
		out.merge(TABLE[district], true)
	out["name"] = district
	return out
