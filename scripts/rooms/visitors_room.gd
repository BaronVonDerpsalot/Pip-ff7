extends Room3D
## The Visitor's Room at the steam baths: rain on the window, a lamp, and a bed far too big for him. He gets in, rests his
## eyes under his leaf and listens to the rain.

const BED := Vector3(-0.9, 0, -1.62)
const MATTRESS := 0.52
const REST_FOR := 7.0    # seconds with his eyes rested before he says so

var _resting := 0.0
var _rest := false
var _in := false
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
	spots.append({"at": BED + Vector3(0, 0, 1.75), "r": 0.95, "words": "lie down and listen to the rain", "call": _get_in})
	spots.append({"at": Vector3(-2.7, 0, -1.7), "r": 0.8, "words": "read the visitors' book", "call": say.bind("visitor_book")})


func _get_in() -> void:
	captive = true
	_in = true
	put(BED + Vector3(-0.02, MATTRESS, 0.55), 0.0)
	clip("pip_idle")
	rester.pose.sit = 1.0
	shot = {"at": Vector3(-0.9, 3.0, 3.5), "look": BED + Vector3(0, 0.55, 0.1), "fov": 34.0}
	if not GameState.get_flag("room_visitor_met"):
		GameState.set_flag("room_visitor_met", true)
		await wait(0.6)
		await say("visitor_in")


func _get_out() -> void:
	_in = false
	_rest = false
	stand()
	put(BED + Vector3(0, 0, 1.75), 0.0)
	shot = {}
	captive = false


func _press(action: StringName) -> void:
	match action:
		&"talk":
			_rest = not _rest
			_told = _told and _rest
		&"cancel":
			_get_out()
		&"fart":
			_rest = false
			let_fart()


func _step(delta: float) -> void:
	loop("rain.ogg", 0.5)
	if not _in:
		return
	var pose := rester.pose
	pose.lie = move_toward(pose.lie, 1.0, delta / 1.2)
	pose.doze = move_toward(pose.doze, 1.0 if _rest else 0.0, delta / 1.5)
	rester.leaf.on = pose.doze >= 1.0
	_resting = _resting + delta if _rest else 0.0
	if _resting > REST_FOR and not _told:
		_told = true
		if not GameState.get_flag("room_visitor_rested"):
			GameState.set_flag("room_visitor_rested", true)
			say("visitor_rested")
	if not busy:
		hint("{talk}: %s     {cancel}: get up" % ("open your eyes" if _rest else "rest your eyes"))
