extends "res://scripts/towns/looks_district.gd"
## Cypress Banks (THE-486, docs/recipes/district-looks.md): a town in, on and hung from very old trees, going down a bank in three turns to black water, with
## the back of the Archduke's manor at the top of it. One of the trees in blossom is not in blossom. Its shape is tools/town_map/maps/cypress.json.

## The big trees: where, how thick a one to walk into, which, and how big. scratch/looks/cypress.json has the same ones, to keep houses off them.
const GIANTS: Array[Array] = [[50, 128, 2.9, 2, 1.0], [162, 126, 3.2, 1, 1.0], [46, 215, 3.0, 2, 1.1], [162, 224, 3.4, 1, 1.05], [96, 224, 3.0, 0, 1.0], [226, 124, 2.8, 0, 0.9],
	[246, 160, 3.0, 2, 1.1], [104, 130, 2.8, 2, 1.0], [262, 78, 3.2, 1, 0.9], [200, 264, 2.8, 0, 0.9], [118, 264, 2.6, 2, 0.95], [228, 272, 3.2, 1, 1.0], [84, 282, 3.0, 0, 1.1],
	[262, 200, 3.0, 1, 0.9], [34, 152, 2.5, 2, 0.9], [196, 128, 2.7, 0, 0.95]]
const BUTTERFLIES := Vector2(170, 184)
const ARCHES: Array[Vector3] = [Vector3(190, 98, PI * 0.5), Vector3(70, 97, PI * 0.5), Vector3(128, 247, PI * 0.5)]   ## x, z, turned

var _boughs: Array[Vector3] = []


func _map_id() -> String:
	return "cypress"


func _woods() -> Dictionary:
	return {"brown": "brown", "tan": "tan", "grey": "tan", "grey2": "brown"}


func _helping() -> HelpingQuest:
	return CypressHelping.new(self)


func _helping_spots() -> Array[Vector3]:
	return [Vector3(CypressHelping.PELLOW_AT.x, CypressHelping.PELLOW_AT.y, 3.0), Vector3(CypressHelping.HUT.x, CypressHelping.HUT.y, 5.0)]


func _keep_clear() -> Array[Vector3]:
	return [Vector3(BUTTERFLIES.x, BUTTERFLIES.y, 9.0), Vector3(160, 268, 10.0)]


func _scatter() -> Dictionary:
	return {"boulders": 2.0, "stones": 8.0, "bushes": 46.0, "flowers": 34.0}


func _things() -> Array[Array]:
	var out: Array[Array] = []
	for g in GIANTS:
		out.append([["giant", "giant_2", "giant_3"][g[3]], ["plum", "fox", "berry", "moss"][int(g[0]) % 4], Vector2(g[0], g[1]), float(int(g[0] * 7) % 6), g[4], g[2]])
	for a in ARCHES:
		out.append(["root_arch", "fox", Vector2(a.x, a.y), a.z, 1.0, 0.0, {"feet": 7.6, "foot": 1.2}])
	out.append(["butterfly_tree", "plum", BUTTERFLIES, 0.0, 1.0, 1.9])
	return out


func _lamp_rows() -> Array[Array]:
	var seed_ := {"light": Vector3(0, 2.45, 0.75), "colour": Color(1.0, 0.80, 0.42), "big": 2.8, "tall": 1.15}
	return [["w0", "seed_lamp", "fox", 10.0, seed_], ["w1", "seed_lamp", "fox", 10.0, seed_], ["w2", "seed_lamp", "fox", 10.0, seed_], ["w3", "seed_lamp", "fox", 17.0, seed_]]


func _stood(node: Node3D, thing: Array) -> void:
	if thing[0] == "butterfly_tree":
		for p: Array in _houses._models["butterfly_tree"].get("ends", []):
			_boughs.append(node.transform * Vector3(p[0], p[1], p[2]))


func _shows() -> void:
	var y := ground.height(BUTTERFLIES)
	_show(await _made_apart(func() -> Node3D: return ButterflyTree.new(self, Vector3(BUTTERFLIES.x, y + 9.5, BUTTERFLIES.y), _boughs, 1500, [Color("ff5fa2"), Color("ff9a2e"), Color("2fb4ff"), Color("ffd21f"), Color("a05cff"), Color("1fd6a8")])))
	await _breath()
	_show(await _made_apart(func() -> Node3D: return GlowCaps.new(self, 2000, [Color(0.25, 0.95, 0.82), Color(0.66, 0.45, 1.0), Color(1.0, 0.62, 0.25), Color(0.35, 0.7, 1.0)])))
	await _breath()
	var bars: Array[Vector3] = []
	for g in GIANTS:
		for i in 3:
			var p := Vector2(g[0], g[1]) + Vector2.from_angle(i * 2.1 + g[0]) * (6.0 + 2.5 * i)
			if ground.house_at(p, 0.5) < 0:
				bars.append(Vector3(p.x, ground.height(p), p.y))
	_show(await _made_apart(func() -> Node3D: return SunShafts.new(self, bars)))
	for g in GIANTS:   # what grows on their roots gives a light of its own
		for i in 3:
			var p := Vector2(g[0], g[1]) + Vector2.from_angle(i * 2.1 + g[1]) * (float(g[2]) + 1.3)
			_lamp(Vector3(p.x, ground.height(p) + 1.1, p.y), [Color(0.20, 0.95, 0.80), Color(0.62, 0.42, 1.0), Color(0.30, 0.65, 1.0)][(i + int(g[0])) % 3], 6.5, 0.7 + i * 0.1, ground.height(p), 0.0)
	_lamp(Vector3(200, ground.height(Vector2(200, 180)) + 2.4, 179.6), Color(1.0, 0.66, 0.28), 6.0, 0.05, ground.height(Vector2(200, 181)), 0.0)   # the pies are done
	for g in GIANTS:   # somebody is home up there
		if g[3] != 1:
			var at := Vector2(g[0], g[1])
			_lamp(Vector3(at.x, ground.height(at) + (9.9 if g[3] == 0 else 8.2) * g[4], at.y), Color(1.0, 0.70, 0.34), 7.0, 0.55, INF, 0.0)
