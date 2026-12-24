extends Room3D
## The Visitor's Room at the steam baths: rain on the window, a lamp, and two cats asleep on the bed with a Pip-sized gap
## between them. He gets in, strokes one and then the other, and they purr in turn. Rest his eyes with both purring and
## that's the whole point of the room.

const BED := Vector3(-0.9, 0, -1.62)
const MATTRESS := 0.52
const PURR_FOR := 16.0

## {"node", "name", "at", "purr" (seconds left), "size"}
var _cats: Array[Dictionary] = []
var _resting := 0.0
var _rest := false
var _in := false
var _word_in := 0.0
var _turn := 0
var _told := false


func _init() -> void:
	ambient = Color(0.5, 0.5, 0.68)
	ambient_strength = 0.62


func _furnish() -> void:
	var wood := Color("8a5a3c")
	shell(Color("d8c3a0"), wood, Color("a87850"))
	var rain := ShaderMaterial.new()
	rain.shader = preload("res://scripts/rooms/rain_pane.gdshader")
	window(1.75, 1.95, 1.7, 1.3, rain, wood)
	furniture("bedDouble", BED)
	furniture("sideTable", Vector3(-2.75, 0, -2.6))
	model("res://assets/rooms/guest_book.glb", 1.05, Vector3(-2.75, 0, -2.0), 15.0)
	furniture("lampRoundTable", Vector3(-2.75, 0.87, -2.6), 0.0, 1.0, false)
	furniture("lampRoundFloor", Vector3(3.45, 0, -2.4))
	furniture("loungeChair", Vector3(2.5, 0, -1.7), -28.0, 1.05)
	furniture("bookcaseOpen", Vector3(-3.7, 0, -0.7), 90.0)
	furniture("pottedPlant", Vector3(-3.55, 0, 1.3))
	round_rug(Vector3(1.7, 0, 0.2), 1.35, [Color("b5504a"), Color("e8c99a"), Color("6d8f8a"), Color("e8c99a"), Color("b5504a")])
	picture("h1_lane_washing_dusk_01", -1, 0.9, 2.1, 1.1)
	picture("h1_sq_reed_bed_day_01", 1, 0.2, 2.1, 1.3)
	picture("h1_bandstand_day_01", 0, -0.9, 2.25, 1.0)
	furniture("books", Vector3(1.9, 0, 0.0), 24.0, 1.0, false)
	lamp(Vector3(-2.6, 1.75, -2.2), Color(1.0, 0.7, 0.38), 2.2, 6.5, true)
	lamp(Vector3(3.3, 2.0, -1.9), Color(1.0, 0.74, 0.44), 2.2, 5.0)
	hide_lost(Vector3(0.85, 0, -2.2), 35.0, 0.9)
	_cat("Purl", "cat_purl", 0.33, BED + Vector3(-0.66, MATTRESS, 0.25), 24.0)
	_cat("Toaf", "cat_toaf", 0.5, BED + Vector3(0.64, MATTRESS, 0.2), -18.0)
	spots.append({"at": BED + Vector3(0, 0, 1.75), "r": 0.95, "words": "squeeze in between them", "call": _get_in})
	spots.append({"at": Vector3(-2.7, 0, -1.7), "r": 0.8, "words": "read the visitors' book", "call": say.bind("cats_book")})


func _cat(called: String, file: String, tall: float, at: Vector3, yaw: float) -> void:
	var node := model("res://assets/rooms/%s.glb" % file, tall, at, yaw, false)
	_cats.append({"node": node, "name": called, "at": at, "purr": 0.0, "tall": tall})


func _get_in() -> void:
	captive = true
	_in = true
	put(BED + Vector3(-0.02, MATTRESS, 0.55), 0.0)
	clip("pip_idle")
	rester.pose.sit = 1.0
	shot = {"at": Vector3(-0.9, 3.0, 3.5), "look": BED + Vector3(0, 0.55, 0.1), "fov": 34.0}
	if not GameState.get_flag("room_cats_met"):
		GameState.set_flag("room_cats_met", true)
		await wait(0.6)
		await say("cats_in")


func _get_out() -> void:
	_in = false
	_rest = false
	stand()
	put(BED + Vector3(0, 0, 1.75), 0.0)
	shot = {}
	captive = false


func _press(action: StringName) -> void:
	match action:
		&"move_left":
			_stroke(0)
		&"move_right":
			_stroke(1)
		&"talk":
			_rest = not _rest
			_told = _told and _rest
		&"cancel":
			_get_out()
		&"fart":
			_rest = false
			let_fart()


func _farted() -> void:
	if not _in:
		return
	await wait(0.7)
	float_word("...", _cats[1]["at"] + Vector3(0, 0.7, 0))
	await wait(0.9)
	float_word("prrr?", _cats[1]["at"] + Vector3(0, 0.7, 0))
	_cats[1]["purr"] = PURR_FOR


func _stroke(which: int) -> void:
	_rest = false
	var cat := _cats[which]
	cat["purr"] = PURR_FOR
	_turn = which
	_word_in = 0.0
	_face.flash(&"happy", 1.2)
	var node := cat["node"] as Node3D
	var tw := create_tween()   # a push back into his hand
	tw.tween_property(node, "rotation:z", 0.09 if which == 0 else -0.09, 0.18)
	tw.tween_property(node, "rotation:z", 0.0, 0.5).set_trans(Tween.TRANS_SINE)


func _step(delta: float) -> void:
	loop("rain.ogg", 0.5)
	var both := true
	for i in _cats.size():
		var cat := _cats[i]
		cat["purr"] = maxf(float(cat["purr"]) - (0.0 if _rest else delta), 0.0)
		both = both and cat["purr"] > 0.0
		var hum := 1.0 if cat["purr"] > 0.0 else 0.0
		var breath := sin(clock * (1.5 if i == 0 else 1.1) + i) * 0.022 + sin(clock * 46.0) * 0.003 * hum
		(cat["node"] as Node3D).scale = Vector3(1.0 - breath * 0.5, 1.0 + breath, 1.0 - breath * 0.5)
	# in turn: one breathes in as the other breathes out
	var swing := sin(clock * 1.35)
	loop("purr_small.ogg", (0.55 + 0.45 * swing) * (0.55 if _cats[0]["purr"] > 0.0 else 0.0))
	loop("purr_big.ogg", (0.55 - 0.45 * swing) * (0.7 if _cats[1]["purr"] > 0.0 else 0.0))
	_word_in -= delta
	if _word_in <= 0.0:
		_word_in = 2.3
		if _cats[_turn]["purr"] <= 0.0:
			_turn = 1 - _turn
		if _cats[_turn]["purr"] > 0.0:
			float_word("prrr" if _turn == 0 else "PRRRR", _cats[_turn]["at"] + Vector3(0, float(_cats[_turn]["tall"]) + 0.15, 0),
					Color("fff1d0") if _turn == 0 else Color("ffd9a0"), 0.0036 if _turn == 0 else 0.005)
			_turn = 1 - _turn
	if not _in:
		return
	var pose := rester.pose
	pose.lie = move_toward(pose.lie, 1.0, delta / 1.2)
	pose.doze = move_toward(pose.doze, 1.0 if _rest else 0.0, delta / 1.5)
	rester.leaf.on = pose.doze >= 1.0
	_resting = _resting + delta if _rest and both else 0.0
	if _resting > 7.0 and not _told:
		_told = true
		if not GameState.get_flag("room_cats_rested"):
			GameState.set_flag("room_cats_rested", true)
			say("cats_rested")
	if not busy:
		hint("{move_left}: stroke Purl     {move_right}: stroke Toaf     {talk}: %s     {cancel}: get up" % ("open your eyes" if _rest else "rest your eyes"))
