extends "res://scripts/towns/looks_district.gd"
## The Sluice Works (THE-486, docs/recipes/district-looks.md): two long hills of brick and copper down either side of three locks, under the great doors that
## hold the murk back. Everything still goes: wheels in the overflow, buckets on a rope over the roofs, and down the tow paths an organ that plays steam.
## Its shape is tools/town_map/maps/sluice.json.

const WHEELS: Array[Vector2] = [Vector2(112.6, 128), Vector2(147.4, 128), Vector2(112.6, 200), Vector2(147.4, 200)]
const PYLONS: Array[Vector2] = [Vector2(92, 100), Vector2(92, 150), Vector2(92, 232), Vector2(168, 214), Vector2(200, 196), Vector2(197, 140), Vector2(168, 118)]
const ROPE := 12.85                 ## metres up a pylon
const BUCKETS := 16
const HALL := Vector2(76, 118)      ## the Winch Hall, which looks east
const BOW: Array[Color] = [Color("ff8a80"), Color("ffb866"), Color("ffe27a"), Color("9fe09a"), Color("7fd6e8"), Color("a5a8ff"), Color("f0a0e0")]

var turning: Turning               ## the wheels, and the buckets on their rope
var _pipes: Array[Dictionary] = []  ## where the rings of steam come out


func _map_id() -> String:
	return "sluice"


func _woods() -> Dictionary:
	return {"grey": "grey2", "grey2": "brown", "tan": "brown"}


func _earth() -> Array[String]:
	return ["Sluice Yard"]


func _helping() -> HelpingQuest:
	return SluiceHelping.new(self)


func _helping_spots() -> Array[Vector3]:
	return [Vector3(SluiceHelping.LEVER.x, SluiceHelping.LEVER.y, 3.0), Vector3(SluiceHelping.DOWN.x, SluiceHelping.DOWN.y, 3.0), Vector3(SluiceHelping.TREADLE_AT.x, SluiceHelping.TREADLE_AT.y, 2.0)]


func _keep_clear() -> Array[Vector3]:
	return [Vector3(130, 128, 16), Vector3(130, 200, 16), Vector3(96, 118, 10)]


func _scatter() -> Dictionary:
	return {"boulders": 3.0, "stones": 26.0, "bushes": 20.0, "flowers": 14.0}


func _things() -> Array[Array]:
	var out: Array[Array] = []
	for w in WHEELS:
		out.append(["wheel_house", "brick", w, PI, 1.0, 2.0, {"feet": 0.0}])
	for p in PYLONS:
		out.append(["pylon", "grey", p, 0.0, 1.0, 1.7])
	for a: Array in [[Vector2(103, 196), 0.0], [Vector2(157, 82), 0.0], [Vector2(103, 246), 0.0], [Vector2(157, 250), 0.0]]:
		out.append(["pipe_arch", "brick", a[0], a[1], 1.0, 0.0, {"feet": 7.4, "foot": 1.3}])
	for side in 2:   # the organ: three sizes of pipe in a wave down the water side of both paths
		for i in 27:
			var at := Vector2(109.4 if side == 0 else 150.6, 62.0 + i * 8.0)
			if WHEELS.any(func(w: Vector2) -> bool: return absf(at.y - w.y - 2.0) < 7.0 and absf(at.x - w.x) < 8.0) or absf(at.y - 196) < 4.0 or absf(at.y - 82) < 4.0 or absf(at.y - 246) < 4.0 \
					or absf(at.y - 108) < 2.5 or absf(at.y - 166) < 2.5 or absf(at.y - 232) < 2.5:
				continue
			out.append([["organ", "organ_2", "organ_3"][[0, 1, 2, 1][i % 4]], ["brick", "glazed"][side], at, PI * 0.5 if side == 1 else -PI * 0.5, 1.0, 0.6, {"note": i}])
	return out


func _lamp_rows() -> Array[Array]:
	var gas := {"light": Vector3(0, 3.3, 0), "colour": Color(1.0, 0.78, 0.36), "big": 3.2, "tall": 1.15}
	return [["w0", "gas_lamp", "brick", 9.0, gas], ["w1", "gas_lamp", "brick", 9.0, gas], ["w9", "gas_lamp", "brick", 12.0, gas]]


func _stood(node: Node3D, thing: Array) -> void:
	var model: String = thing[0]
	if model.begins_with("organ"):
		var tall: float = {"organ": 2.6, "organ_2": 3.3, "organ_3": 4.0}[model]
		_pipes.append({"at": node.position + Vector3.UP * (tall + 0.1), "colour": BOW[int(thing[6]["note"]) % BOW.size()], "big": 0.75})
	elif model == "pipe_arch":
		for x: float in [-2.6, 0.0, 2.6]:
			_pipes.append({"at": node.transform * Vector3(x, 7.7, 0), "colour": Color("fff6e6"), "big": 1.0})


func _shows() -> void:
	turning = Turning.new(self)
	for w in WHEELS:
		var y := maxf(ground.stand(w), ground.height(w))
		turning.wheel(_houses.stand("water_wheel", "brick", Vector3(w.x, y + 4.1, w.y), 0.0), Vector3.RIGHT, 0.55)
	# the cogs on the front of the Winch Hall: one drives the other two, so they turn by their sizes
	var hall := _standing("winch_hall")
	if hall != null:
		for c: Array in [[Vector3(0, 6.35, 6.55), 1.0, "buff", 0.30], [Vector3(3.55, 4.4, 6.6), 0.42, "brick", -0.72], [Vector3(-3.3, 8.15, 6.6), 0.36, "glazed", -0.84]]:
			turning.wheel(_houses.stand("big_cog", c[2], hall.transform * (c[0] as Vector3), hall.rotation.y, c[1]), Vector3.BACK, c[3])
	await _breath()
	var posts: Array[Vector3] = []
	for p in PYLONS:
		var mid := Vector2(140, 155)
		var out := (p - mid).normalized() * 1.6
		posts.append(Vector3(p.x + signf(out.x) * 1.6, ground.height(p) + ROPE, p.y))
	var buckets: Array[Node3D] = []
	for i in BUCKETS:
		buckets.append(_houses.stand("bucket", ["brick", "glazed", "pale", "buff"][i % 4], posts[0], 0.0))
	var rope := StandardMaterial3D.new()
	rope.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rope.albedo_color = Color("3a2c33")
	turning.ride(posts, buckets, rope)
	_show(turning)
	await _breath()
	_show(await _made_apart(func() -> Node3D: return Weir.new(self, [{"from": Vector2(130, 120.5), "to": Vector2(130, 135.5), "half": 11.5, "top": 6.2, "foot": 1.8},
			{"from": Vector2(130, 196.5), "to": Vector2(130, 209), "half": 11.5, "top": 1.8, "foot": 0.0}])))
	var smoke: Array[Vector3] = []
	var hot: Array[Vector3] = []
	for n in _houses.get_children():
		for s: Array in (_houses._models.get(n.get_meta("model", ""), {}) as Dictionary).get("smoke", []):
			var at: Vector3 = (n as Node3D).transform * Vector3(s[0], s[1], s[2])
			if (smoke.size() + hot.size()) % 2 == 0 or String(n.get_meta("model")).begins_with("kiln"):
				smoke.append(at)
			if String(n.get_meta("model")).begins_with("kiln") or n.get_meta("model") == "winch_hall":
				hot.append(at)
				if String(n.get_meta("model")) == "kiln":   # and the glow of it out of the door
					var door := (n as Node3D).transform * Vector3(0, 1.2, 4.2)
					_lamp(door, Color(1.0, 0.45, 0.15), 6.5, 0.4, door.y - 1.1, 0.0)
	_show(await _made_apart(func() -> Node3D: return Steam.new(self, smoke, hot, _pipes)))
	for i in 5:   # the doors, lit from below as if somebody were watching them
		var p := Vector2(117.2 + i * 6.4, 42.0)
		_lamp(Vector3(p.x, ground.height(p) + 1.5, p.y), Color(0.72, 0.38, 1.0), 9.0, 0.3 + i * 0.08, INF, 0.0)


func _standing(model: String) -> Node3D:
	for n in _houses.get_children():
		if n.get_meta("model", "") == model:
			return n
	return null
