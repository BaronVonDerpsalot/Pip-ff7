extends "res://scripts/towns/looks_district.gd"
## The Sunken Quarter (THE-486, docs/recipes/district-looks.md): a white stone city the sea took, and gives back for an hour at low tide. Coral in the windows,
## whale ribs over the street, and everything still behaving as if it were under water: the light on the ground, the kelp, and the fish.
## Its story's own four moments (tidesend-districts.md) are not here, and nothing here should be mistaken for them. Its shape is tools/town_map/maps/sunken.json.

const IDOL := Vector2(178, 194)
const RIBS: Array[Vector2] = [Vector2(141.5, 161.3), Vector2(148.2, 162.5), Vector2(154.9, 163.6), Vector2(161.6, 164.8), Vector2(168.3, 166.0), Vector2(175.0, 167.1)]
const RIBS_FACE := 1.40                 ## the way the street runs there


func _map_id() -> String:
	return "sunken"


## Its boards are the slabs of the old streets, still down.
func _woods() -> Dictionary:
	return {"grey": "grey", "grey2": "grey2", "brown": "cream", "tan": "cream"}


func _town() -> TownGround:
	var g := super()
	for w in g.ways:
		if w["kind"] == "mud path":
			w["board"] = float(w["w"]) * 0.62
	return g


func _dress_way(mi: MeshInstance3D, w: Dictionary) -> void:
	await super(mi, w)
	if w["kind"] == "mud path":   # stone: the tide leaves no green on it
		mi.material_override = PlankWays.floating_paint(_houses.paint("grey"))


func _earth() -> Array[String]:
	return ["Old Square"]


func _helping() -> HelpingQuest:
	return SunkenHelping.new(self)


func _helping_spots() -> Array[Vector3]:
	return [Vector3(SunkenHelping.DOOR.x, SunkenHelping.DOOR.y, 6.0), Vector3(SunkenHelping.STREET.x, SunkenHelping.STREET.y, 3.0), Vector3(SunkenHelping.TIDEWELL_AT.x, SunkenHelping.TIDEWELL_AT.y, 5.0), Vector3(SunkenHelping.WALL.x, SunkenHelping.WALL.y, 2.5)]


func _keep_clear() -> Array[Vector3]:
	return [Vector3(110, 240, 28), Vector3(118, 100, 14), Vector3(68, 190, 10)]


func _scatter() -> Dictionary:
	return {"boulders": 3.0, "stones": 22.0, "bushes": 0.0, "flowers": 0.0}


func _things() -> Array[Array]:
	var out: Array[Array] = [["idol", "chalk", IDOL, 2.5, 1.0, 3.2]]
	for i in RIBS.size():
		out.append([["ribs_2", "ribs", "ribs"][mini(mini(i, RIBS.size() - 1 - i), 2)], "chalk", RIBS[i], RIBS_FACE, 1.0, 0.0, {"feet": 6.7, "foot": 0.75}])
	var skins := ["chalk", "rose", "foam", "sand", "grey"]
	for g: Array in SPOTS:
		out.append([g[0], skins[int(g[1] + g[2]) % 5], Vector2(g[1], g[2]), fposmod(g[1] * 1.7, TAU), g[3], g[4]])
	return out


## Coral and fallen columns, where the houses leave room (scratch/looks/sunken.json keeps the same spots clear): what, x, z, how big, how thick.
const SPOTS: Array[Array] = [["coral_tree_3", 203, 42, 1.3, 1.0], ["coral_fan", 150, 50, 1.2, 0.9], ["column_up", 168, 72, 1.0, 0.8], ["column_up", 158, 72, 1.0, 0.8], ["column_stub", 148, 72, 1.0, 0.8],
		["coral_tree", 104, 54, 1.3, 1.0], ["sponges", 74, 88, 1.4, 1.1], ["column_down", 62, 100, 1.0, 1.4], ["coral_tree_2", 102, 128, 1.4, 0.9], ["coral_fan", 120, 166, 1.5, 1.0],
		["column_up", 200, 168, 1.1, 0.8], ["column_stub", 206, 198, 1.1, 0.8], ["coral_tree_3", 168, 200, 1.0, 1.0], ["column_up", 164, 180, 1.1, 0.8], ["column_up", 190, 208, 1.1, 0.8],
		["sponges", 186, 226, 1.5, 1.2], ["coral_tree", 158, 230, 1.5, 1.1], ["coral_fan", 152, 248, 1.6, 1.1], ["coral_tree_2", 176, 250, 1.5, 0.9], ["column_down", 142, 226, 1.0, 1.4],
		["coral_tree", 138, 98, 1.2, 1.0], ["sponges", 108, 100, 1.3, 1.1], ["coral_tree_2", 84, 176, 1.3, 0.9], ["coral_fan", 58, 180, 1.3, 1.0], ["coral_tree_3", 210, 146, 1.2, 1.0]]


func _lamp_rows() -> Array[Array]:
	var shell := {"light": Vector3(0, 2.7, 0.35), "colour": Color(0.55, 0.95, 0.90), "big": 3.4, "tall": 1.15, "wet": true}
	return [["w1", "shell_lamp", "rose", 13.0, shell], ["w0", "shell_lamp", "chalk", 11.0, shell], ["w4", "shell_lamp", "rose", 15.0, shell], ["w5", "shell_lamp", "chalk", 15.0, shell]]


func _stood(node: Node3D, thing: Array) -> void:
	if thing[0] == "idol":
		for s: float in [-1.0, 1.0]:
			_lamp(node.transform * Vector3(2.6 * s, 1.0, 3.2), Color(0.3, 0.9, 1.0), 6.0, 0.6, node.position.y, 0.0)


func _shows() -> void:
	for i in RIBS.size() - 1:   # the back of it, along the top
		var p := RIBS[i].lerp(RIBS[i + 1], 0.5)
		_houses.stand("spine", "chalk", Vector3(p.x, ground.height(p) + (7.5 if i > 0 and i < 4 else 7.0), p.y), RIBS_FACE, 1.5)
	_show(await _made_apart(func() -> Node3D: return SeaLight.new(self, ["w0", "w3", "w4", "w5"], 9.0, [Vector3(178, 194, 24), Vector3(110, 240, 34), Vector3(118, 104, 18)])))
	await _breath()
	_show(await _made_apart(func() -> Node3D: return SeaGarden.new(self, 700, ["w0", "w3", "w4", "w5"], [Color("ff6f7d"), Color("ffb03f"), Color("c662e0"), Color("3fd0c0"), Color("ff8fc0")],
			[Vector4(165, 92, 12, 110), Vector4(41, 110, 14, 90), Vector4(170, 267, 15, 80), Vector4(218, 112, 9, 40), Vector4(98, 176, 9, 40)])))
	await _breath()
	_show(await _made_apart(func() -> Node3D: return Shoal.new(self, [Vector3(212, 3.4, 55), Vector3(180, 3.0, 61), Vector3(150, 3.6, 60), Vector3(126, 2.6, 61), Vector3(100, 3.2, 69), Vector3(84, 3.6, 78), Vector3(74, 2.6, 104), Vector3(82, 3.0, 124),
			Vector3(100, 3.4, 144), Vector3(122, 2.6, 156), Vector3(145, 3.0, 162), Vector3(172, 3.0, 166.6), Vector3(198, 3.4, 176), Vector3(214, 3.0, 192), Vector3(212, 3.4, 220), Vector3(192, 3.0, 236), Vector3(166, 3.4, 236),
			Vector3(160, 4.0, 214), Vector3(150, 3.4, 190), Vector3(128, 4.4, 178), Vector3(106, 4.0, 160), Vector3(108, 9.0, 138), Vector3(134, 12.0, 128), Vector3(150, 9.0, 112), Vector3(146, 5.0, 88), Vector3(168, 4.0, 74), Vector3(200, 4.0, 66)], 900, 9,
			[Color("7fd8e8"), Color("ffb25e"), Color("ff8fa3"), Color("bfa2ff"), Color("ffe08a")])))
	for n in _houses.get_children():
		match n.get_meta("model", ""):
			"clam":   # the light in it is its own
				_lamp((n as Node3D).transform * Vector3(0, 2.2, 0.4), Color(1.0, 0.86, 0.62), 7.5, 0.35, n.position.y, 0.0)
			"conch", "conch_2":
				_lamp((n as Node3D).transform * Vector3(0, 12.1 if n.get_meta("model") == "conch" else 9.1, 0), Color(1.0, 0.75, 0.4), 3.4, 0.5)
			"glass_garden":
				for x: float in [-17.0, -8.5, 0.0, 8.5, 17.0]:   # lit from within, all down both sides, at the ends and up in the dome
					for z: float in [-14.2, 14.2]:
						_lamp((n as Node3D).transform * Vector3(x, 3.4, z), Color(0.35, 1.0, 0.82) if int(absf(x)) % 2 == 1 else Color(1.0, 0.62, 0.75), 9.0, 0.45, n.position.y, 0.0)
				for x: float in [-22.0, 22.0]:
					_lamp((n as Node3D).transform * Vector3(x, 4.0, 0), Color(0.35, 0.95, 1.0), 11.0, 0.45, n.position.y, 0.0)
				_lamp((n as Node3D).transform * Vector3(0, 13.0, 0), Color(0.5, 1.0, 0.85), 14.0, 0.5, INF, 0.0)
			"library":
				_lamp((n as Node3D).transform * Vector3(0, 13.5, -1.0), Color(0.45, 0.85, 1.0), 8.0, 0.55, INF, 0.0)
				for x: float in [-6.0, 0.0, 6.0]:
					_lamp((n as Node3D).transform * Vector3(x, 2.2, 7.0), Color(0.35, 0.8, 1.0), 6.0, 0.5, n.position.y, 0.0)
