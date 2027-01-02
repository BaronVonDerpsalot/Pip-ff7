extends "res://scripts/towns/looks_district.gd"
## Croaksworth's Reach, where the rich frogs live (THE-486, docs/recipes/district-looks.md): sugared-almond terraces up both shores, a manor at the top of
## them, and a white causeway between, with golden frogs along it who salute whoever walks by with a mouthful of water. Under it, grand houses that have
## sunk, and grand fronts that were never houses. Its shape is tools/town_map/maps/reach.json.

const GATE := Vector2(311, 130)
const HALF := 5.5                ## half the Causeway's width


func _map_id() -> String:
	return "reach"


func _woods() -> Dictionary:
	return {"brown": "tan", "tan": "cream", "grey": "cream", "grey2": "cream"}


func _earth() -> Array[String]:
	return ["Reach Terrace", "The Gilt Gate"]


func _helping() -> HelpingQuest:
	return ReachHelping.new(self)


func _helping_spots() -> Array[Vector3]:
	return [Vector3(ReachHelping.TIBBS_AT.x, ReachHelping.TIBBS_AT.y, 3.0), Vector3(ReachHelping.HEAD_AT.x, ReachHelping.HEAD_AT.y, 2.0)]


func _keep_clear() -> Array[Vector3]:
	return [Vector3(GATE.x, GATE.y, 11.0), Vector3(89, 130, 24.0), Vector3(66, 130, 12.0)]


func _scatter() -> Dictionary:
	return {"boulders": 1.0, "stones": 4.0, "bushes": 22.0, "flowers": 60.0}


func _things() -> Array[Array]:
	var out: Array[Array] = [["statue", "swan", Vector2(86, 130), -PI * 0.5, 1.0, 2.1]]
	for z: float in [112.0, 120.5, 139.5, 148.0]:     # clipped things, down both sides of his front garden
		for i in 2:
			out.append([["topiary_swan", "topiary_twist", "topiary_frog"][(i + int(z)) % 3], "swan", Vector2(72.0 + i * 11.0, z), (0.0 if z < 130.0 else PI), 1.0, 0.75])
	out.append(["swan_boat", "swan", Vector2(313, 68), 0.7, 1.0, 0.0, {"y": ground.still_at(Vector2(313, 68)) if ground != null else 0.8}])
	return out


## Raked every morning: white shell with a blush to it, and lawns.
func _lamp_rows() -> Array[Array]:
	var swan := {"light": Vector3(0.5, 3.3, 0), "colour": Color(1.0, 0.74, 0.36), "big": 3.0, "tall": 1.15, "turned": -PI * 0.5}
	return [["w2", "swan_lamp", "swan", 15.0, swan], ["w3", "swan_lamp", "swan", 15.0, swan], ["w0", "swan_lamp", "swan", 11.0, swan.merged({"both": true})]]


func _shows() -> void:
	_raise_gate()
	await _breath()
	_dress_causeway()
	await _breath()
	for i in 9:   # the manor is lit from its flower beds, in case anybody should miss it
		var p := Vector2(58.5, 130.0 + (i - 4) * 6.6)
		_lamp(Vector3(p.x - 1.0, ground.height(p) + 3.5, p.y), Color(1.0, 0.72, 0.38), 8.5, 0.6 + absf(i - 4.0) * 0.1, ground.height(p), 0.0)
	await _breath()
	_show(await _made_apart(func() -> Node3D: return NightLilies.new(self, 950, [Color(1.0, 0.45, 0.62), Color(1.0, 0.74, 0.34), Color(0.95, 0.92, 1.0)])))


func _raise_gate() -> void:
	var y := ground.stand(GATE)
	_houses.raise("gate", "swan", Vector3(GATE.x, y, GATE.y), PI * 0.5)
	for s: float in [-1.0, 1.0]:
		_lamp(Vector3(GATE.x, y + 7.4, GATE.y + s * 8.4), Color(1.0, 0.76, 0.40), 5.0, 0.0)
	for i: int in [3, 5, 7, 9, 11]:
		_lamp(Vector3(GATE.x, y + 4.4 + sin(PI * i / 14.0) * 4.0, GATE.y - cos(PI * i / 14.0) * 6.5), Color(1.0, 0.72, 0.32), 2.2, 0.05, y)


## A swan-necked lamp and a golden frog by turns, down both sides of it, and over the dance floor a chandelier.
func _dress_causeway() -> void:
	var w := ground.way("w1")
	var line: PackedVector2Array = w["line"]
	var long: float = w["at"][-1]
	var n := int(long / 8.0)
	var jets: Array[Transform3D] = []
	for i in n:
		var s := (i + 0.5) * long / n
		var k := 1
		while k < line.size() - 1 and float(w["at"][k]) < s:
			k += 1
		var t := inverse_lerp(w["at"][k - 1], w["at"][k], s)
		var mid := line[k - 1].lerp(line[k], t)
		var y := lerpf(w["y"][k - 1], w["y"][k], t)
		if ground.spaces.any(func(q: Dictionary) -> bool: return (q["box"] as Rect2).grow(1.0).has_point(mid) and q["name"] != "Gala dance floor"):
			continue
		for side: float in [-1.0, 1.0]:
			var p := mid + Vector2(0, side * (HALF + 0.55))
			var face := 0.0 if side < 0.0 else PI             # looks across the road
			if i % 2 == 0:
				_houses.stand("swan_lamp", "swan", Vector3(p.x, y - 0.1, p.y), face - PI * 0.5, 1.25)
				_lamp(Vector3(p.x, y + 4.1, p.y - side * 0.62), Color(1.0, 0.74, 0.36), 2.6, 1.0 - s / long * 0.9, y)
			elif absf(p.x - ReachHelping.STATUE.x) < 1.0 and side > 0.0:   # Desmond broke this one, and the water comes out of him
				jets.append(Transform3D(Basis(Vector3.UP, face), Vector3(ReachHelping.DESMOND_AT.x, y + 1.08, ReachHelping.DESMOND_AT.y - 0.42)))
			else:
				_houses.stand("spitter", "swan", Vector3(p.x, y - 0.1, p.y), face, 1.15)
				jets.append(Transform3D(Basis(Vector3.UP, face), Vector3(p.x, y + 1.95, p.y - side * 0.62)))
	_show(FrogSalute.new(self, jets))
	var hang := Vector2(198, 130)
	_houses.stand("chandelier", "swan", Vector3(hang.x, ground.stand(hang), hang.y), 0.0, 1.0)
	var y2 := ground.stand(hang)
	_lamp(Vector3(hang.x, y2 + 7.0, hang.y), Color(1.0, 0.76, 0.40), 9.0, 0.3, y2)
	for i in 8:
		_lamp(Vector3(hang.x, y2 + 7.1, hang.y) + Vector3(2.6, 0, 0).rotated(Vector3.UP, TAU * i / 8.0), Color(1.0, 0.72, 0.34), 1.3, 0.3)
