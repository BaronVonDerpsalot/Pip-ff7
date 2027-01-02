extends "res://scripts/towns/looks_district.gd"
## The Floating Market (THE-486, docs/recipes/district-looks.md): every shop is a boat, every boat was something else first, and ashore they live in what was
## left over. The boats go up and down with the tide and sit on the mud without it. Its shape is tools/town_map/maps/market.json.

const AFLOAT: Array[String] = ["teapot", "teacup", "boot", "carp", "galleon", "junk", "snail", "tophat", "pumpkin", "cheese", "paddler", "gramophone", "pie", "lantern_boat", "barge"]
const LOUD: Array[Color] = [Color("f46a4e"), Color("ffc13b"), Color("2fa9a6"), Color("c9457f"), Color("7fbf55"), Color("9a6fc4"), Color("4b86d8")]


func _map_id() -> String:
	return "market"


func _woods() -> Dictionary:
	return {"grey2": "grey2", "brown": "brown"}


func _helping() -> HelpingQuest:
	return MarketHelping.new(self)


func _helping_spots() -> Array[Vector3]:
	return [Vector3(MarketHelping.BUNDLE_AT.x, MarketHelping.BUNDLE_AT.y, 3.0), Vector3(MarketHelping.SHELL_AT.x, MarketHelping.SHELL_AT.y, 2.0)]


func _keep_clear() -> Array[Vector3]:
	return [Vector3(166, 156, 12)]


func _scatter() -> Dictionary:
	return {"boulders": 2.0, "stones": 18.0, "bushes": 20.0, "flowers": 26.0}


func _things() -> Array[Array]:
	return [["gate", "grey", Vector2(166, 153.5), PI, 1.0, 0.0, {"feet": 6.95, "foot": 0.5, "y": -0.4}],
			["crates", "jam", Vector2(173.5, 158), 0.6, 1.1, 1.3], ["crates", "parrot", Vector2(158.5, 158.5), 2.2, 1.0, 1.3],
			["crates", "custard", Vector2(60, 76), 1.0, 1.2, 1.4], ["crates", "fig", Vector2(262, 50), 4.0, 1.2, 1.4]]


func _lamp_rows() -> Array[Array]:
	var paper := {"light": Vector3(0, 2.85, 0.55), "colour": Color(1.0, 0.70, 0.30), "big": 3.2, "tall": 1.2}
	return [["w0", "lantern_pole", "jam", 8.0, paper], ["w18", "lantern_pole", "fig", 11.0, paper], ["w19", "lantern_pole", "parrot", 11.0, paper], ["w20", "lantern_pole", "jam", 11.0, paper], ["w21", "lantern_pole", "custard", 11.0, paper]]


func _shows() -> void:
	var boats: Array[Node3D] = []
	# what is on the boats, by what they sit on when the water goes: deep water, the flats, dry land
	var lamps: Array = [[], [], []]
	var steams: Array = [[], [], []]
	var smoke: Array[Vector3] = []
	var tied: Array[Vector3] = []
	for c in _houses.get_children():
		var n := c as Node3D
		var model: String = n.get_meta("model", "")
		var float_ := model in AFLOAT
		var bed := ground.height(Vector2(n.position.x, n.position.z)) + Fleet.DRAUGHT
		var on := 2 if bed > TownGround.LEVELS["high"] else 1 if bed > TownGround.LEVELS["low"] else 0
		var lit: Array = lamps[on]
		if float_:
			boats.append(n)
			n.position.y = bed if on == 2 else 0.0
			# a light over its counter, and one behind it
			var big := {"lantern_boat": 2.0}.get(model, 1.0) as float
			lit.append({"at": n.transform * Vector3(0.9, 2.3, 2.5 if model != "teacup" else 1.6), "colour": Color(1.0, 0.68, 0.30), "big": 5.0 * big, "order": 0.2 + 0.1 * (boats.size() % 7), "floor": INF, "core": 0.6})
			lit.append({"at": n.transform * Vector3(-1.2, 1.9, -2.9), "colour": LOUD[boats.size() % 7].lerp(Color(1.0, 0.8, 0.5), 0.3), "big": 3.6, "order": 0.3 + 0.1 * (boats.size() % 6), "floor": INF, "core": 0.5})
			if boats.size() % 2 == 0 and model != "lantern_boat":
				tied.append(n.transform * Vector3(-1.5, 3.5, 0))
		for s: Array in (_houses._models.get(model, {}) as Dictionary).get("smoke", []) if float_ or n.get_index() % 2 == 0 else []:
			(steams[on] if float_ else smoke).append(n.transform * Vector3(s[0], s[1], s[2]))
		if model == "lantern_boat":
			for l: Array in _houses._models[model]["lights"]:
				lit.append({"at": n.transform * Vector3(l[0], l[1], l[2]), "colour": LOUD[lit.size() % 4].lerp(Color(1.0, 0.75, 0.35), 0.55), "big": float(l[3]) * 6.0, "order": 0.02 * (lit.size() % 9), "floor": INF, "core": 2.0})
			for y: float in [5.0, 9.0]:
				lit.append({"at": n.transform * Vector3(1.6, y, 0), "colour": Color(1.0, 0.66, 0.32), "big": 13.0, "order": 0.1, "floor": INF, "core": 0.0})
		elif model == "pavilion" or model == "pavilion_2":   # lit up from inside, as a tent should be
			_lamp(n.transform * Vector3(0, 2.4, 3.9), Color(1.0, 0.62, 0.32), 6.5, 0.3, n.position.y + 0.1, 0.0)
	await _breath()
	var fleet := Fleet.new(self, boats, {"junk": [Vector4(2.2, 1.9, -0.3, 1.0), Vector4(-3.2, 2.9, 0.0, 0.72)]}, _houses._windows)
	var none: Array[Vector3] = []
	var nor: Array[Dictionary] = []
	for i in 3:
		var lights_: Array[Dictionary] = []
		lights_.assign(lamps[i])
		var puffs: Array[Vector3] = []
		puffs.assign(steams[i])
		var bed: float = [-9.0, 0.2, 0.0][i]
		if not lights_.is_empty():
			var glow := TownLights.new(self)
			glow.lit(lights_)
			fleet.add_child(glow)
			fleet.aboard.append({"node": glow, "bed": bed, "dry": i == 2})   # dry: aground for good, and its lamps are where they were put
		if not puffs.is_empty():
			var smoking := Steam.new(self, puffs, none, nor)
			_show(smoking)
			fleet.aboard.append({"node": smoking, "bed": bed, "dry": i == 2})
	_show(fleet)
	_show(await _made_apart(func() -> Node3D: return Steam.new(self, smoke, none, nor)))
	await _breath()
	var lines := _bridge()
	for p: Vector3 in lines:
		if tied.size() < 46 and int(p.x) % 3 == 0:
			tied.append(p)
	_show(await _made_apart(func() -> Node3D: return Kites.new(self, tied, lines, LOUD)))
	_show(await _made_apart(func() -> Node3D: return LittleLights.new(self, 520, Rect2(36, 100, 250, 168), [Color(1.0, 0.72, 0.30), Color(1.0, 0.55, 0.35), Color(1.0, 0.85, 0.5), Color(0.55, 0.9, 0.85), Color(1.0, 0.6, 0.75)])))


## Masts down both sides of the Long Bridge, turn about, with lanterns between them. Gives the ends of the bunting that goes over from each to the next.
func _bridge() -> Array[Vector3]:
	var w := ground.way("w1")
	var line: PackedVector2Array = w["line"]
	var out: Array[Vector3] = []
	var last := Vector3.INF
	var s := 8.0
	var n := 0
	var k := 1
	while s < float(w["at"][-1]) - 6.0:
		while k < line.size() - 1 and float(w["at"][k]) < s:
			k += 1
		var t := inverse_lerp(float(w["at"][k - 1]), float(w["at"][k]), s)
		var p := line[k - 1].lerp(line[k], t)
		var off := (line[k] - line[k - 1]).normalized().orthogonal() * (float(w["w"]) * 0.5 + 0.45) * (1.0 if (n / 2) % 2 == 0 else -1.0)
		var y := lerpf(float(w["y"][k - 1]), float(w["y"][k]), t)
		var at := Vector3(p.x + off.x, y, p.y + off.y)
		if n % 2 == 0:
			_houses.stand("flag_mast", "grey", at, 0.0)
			var top := at + Vector3.UP * 8.3
			if last != Vector3.INF:
				out.append_array([last, top])
				for i in range(1, 12):   # a string of little lights along the bunting
					var f := i / 12.0
					_lamp(last.lerp(top, f) - Vector3.UP * (sin(f * PI) * last.distance_to(top) * 0.09 + 0.1), LOUD[(i + n) % 7].lerp(Color(1.0, 0.85, 0.55), 0.45), 1.3, 0.1 + 0.7 * s / float(w["at"][-1]), INF, 0.5)
			last = top
		else:
			var face := atan2(-off.x, -off.y)
			_houses.stand("lantern_pole", ["jam", "fig", "parrot", "custard"][n % 4], at, face, 1.25)
			_lamp(at + Basis(Vector3.UP, face) * Vector3(0, 3.56, 0.69), Color(1.0, 0.70, 0.30), 3.4, 0.2 + 0.7 * s / float(w["at"][-1]), y)
		n += 1
		s += 8.5
	return out

