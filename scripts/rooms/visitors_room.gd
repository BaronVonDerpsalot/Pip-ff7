extends Room3D
## The Visitor's Room at the steam baths: rain on the window, a lamp, and a bed far too big for him. He bounces on it: a press
## as he lands sends him higher, a fart in the air higher still, until his head finds the beam. Or he lies down, rests his eyes
## under his leaf and listens to the rain.

const BED := Vector3(-0.9, 0, -1.62)
const MATTRESS := 0.52
const PLACE := BED + Vector3(-0.02, MATTRESS, 0.55)
const REST_FOR := 7.0    # seconds with his eyes rested before he says so

const BEAM := 3.0        # the underside of the beam over the bed
const TALL := 1.15       # Pip, to the top of his head
const FALL := 8.5        # metres a second, every second
const LOW := 0.28        # metres his smallest bounce goes up, and how much higher each good press sends him
const HIGHER := 0.24
const EARLY := 0.26      # seconds before he lands, and after, that a press counts as on time
const LATE := 0.12
const FART_LIFT := 2.6

var _resting := 0.0
var _rest := false
var _in := false
var _told := false

var _bouncing := false
var _pip_scale := Vector3.ONE
var _rise := 0.0            # metres a second, up
var _power := 0             # good presses running
var _asked := -1.0          # when he pressed in this flight; the first press is the one that counts
var _landed := -1.0
var _farted_up := false     # one a flight
var _spin := 0.0            # radians of his turn in the air still to go
var _bonks := 0
var _bonk_told := false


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
	box(Vector3(size.x, 0.24, 0.26), KitForms.paint(wood.darkened(0.22), INK_LINE), Vector3(0, BEAM, PLACE.z))
	hide_lost(Vector3(0.85, 0, -2.2), 35.0, 0.9)
	spots.append({"at": BED + Vector3(0, 0, 1.75), "r": 0.95, "words": "climb on the bed", "call": _get_in})
	spots.append({"at": Vector3(-2.7, 0, -1.7), "r": 0.8, "words": "read the visitors' book", "call": say.bind("visitor_book")})


func _get_in() -> void:
	_pip_scale = pip.scale
	captive = true
	_in = true
	put(PLACE, 0.0)
	clip("pip_idle")
	rester.pose.sit = 1.0
	shot = _bed_shot()
	if not GameState.get_flag("room_visitor_met"):
		GameState.set_flag("room_visitor_met", true)
		await wait(0.6)
		await say("visitor_in")


func _bed_shot() -> Dictionary:
	if _bouncing:
		return {"at": Vector3(-0.9, 2.3, 5.6), "look": Vector3(-0.9, 1.75, PLACE.z), "fov": 36.0}
	return {"at": Vector3(-0.9, 3.0, 3.5), "look": BED + Vector3(0, 0.55, 0.1), "fov": 34.0}


func _get_out() -> void:
	_in = false
	_rest = false
	stand()
	put(BED + Vector3(0, 0, 1.75), 0.0)
	shot = {}
	captive = false


func _press(action: StringName) -> void:
	if _bouncing:
		match action:
			&"talk", &"move_up":
				_ask()
			&"fart":
				_fart_up()
			&"cancel":
				_settle()
		return
	match action:
		&"move_up":
			_start_bouncing()
		&"talk":
			_rest = not _rest
			_told = _told and _rest
		&"cancel":
			_get_out()
		&"fart":
			_rest = false
			let_fart()


# --- Bouncing ---

func _start_bouncing() -> void:
	_rest = false
	_bouncing = true
	stand()
	_power = 0
	shot = _bed_shot()
	_take_off()


## Back down on the bed, lying as he was.
func _settle() -> void:
	_bouncing = false
	_spin = 0.0
	pip.scale = _pip_scale
	put(PLACE, 0.0)
	_shadow_on_bed()
	clip("pip_idle")
	rester.pose.sit = 1.0
	shot = _bed_shot()


func _take_off() -> void:
	_rise = sqrt(2.0 * FALL * (LOW + HIGHER * _power))
	_asked = -1.0
	_farted_up = false
	clip("pip_run" if _power >= 2 else "pip_idle", 1.6 if _power >= 2 else 1.0)


## A press: just after he landed it counts at once, and otherwise it waits to see how near the landing it was.
func _ask() -> void:
	if _asked >= 0.0:
		return
	if _landed >= 0.0 and clock - _landed <= LATE:
		_well_timed()
		_take_off()
		_landed = -1.0
		return   # that press is spent: the one for the next landing is still to come
	_asked = clock


func _well_timed() -> void:
	_power += 1
	_face.flash(&"happy", 0.8)
	if _power >= 3:
		_spin = TAU
	float_word(["Boing", "Boing!", "BOING!", "BOING!!"][mini(_power - 1, 3)], pip.position + Vector3(0.75, 0.5, 0.2),
			Color("fff1d0"), 0.0034 + 0.0005 * mini(_power, 5))


func _fart_up() -> void:
	if _farted_up:
		return
	_farted_up = true
	farts += 1
	_rise = maxf(_rise, 0.0) + FART_LIFT
	puff(pip.position + Vector3(0, 0.1, -0.1), Color(0.72, 0.8, 0.42), 0.5)
	sounds.fart()
	_face.flash(&"cheeky", 1.0)


func _bounce(delta: float) -> void:
	_rise -= FALL * delta
	pip.position.y += _rise * delta
	if _rise > 0.0 and pip.position.y + TALL >= BEAM:
		_bonk()
	var turn := minf(_spin, TAU * 1.7 * delta)
	_spin -= turn
	pip.rotation.y = wrapf(pip.rotation.y + turn, -PI, PI) if _spin > 0.0 else 0.0
	# long as he flies, squashed as he lands
	var squash := clampf(1.0 - (clock - _landed) / 0.16, 0.0, 1.0) if _landed >= 0.0 else 0.0
	var k := 1.0 + clampf(absf(_rise) * 0.018, 0.0, 0.1) - 0.24 * squash
	pip.scale = _pip_scale * Vector3(1.0 / sqrt(k), k, 1.0 / sqrt(k))
	if pip.position.y <= PLACE.y:
		_land()
	_shadow_on_bed()


## His shadow stays on the blanket while he goes up.
func _shadow_on_bed() -> void:
	for part in pip.get_children():
		if part is MeshInstance3D:
			(part as MeshInstance3D).position.y = (PLACE.y + 0.02 - pip.position.y) / pip.scale.y


func _land() -> void:
	pip.position.y = PLACE.y
	_landed = clock
	_spin = 0.0
	if _asked >= 0.0 and clock - _asked <= EARLY:
		_well_timed()
		_landed = -1.0   # that landing has had its press
	else:
		_power = maxi(_power - 2, 0)
	play("creak.ogg", -9.0 + _power, 1.3 + 0.1 * _power)
	play("res://assets/audio/stack/land.ogg", -14.0 + _power, 0.6)
	_take_off()
	if _bonks > 0 and not _bonk_told:
		_bonk_told = true
		if not GameState.get_flag("room_visitor_bonked"):
			GameState.set_flag("room_visitor_bonked", true)
			_settle()
			say("visitor_bonk")


func _bonk() -> void:
	_bonks += 1
	pip.position.y = BEAM - TALL
	_rise = -1.0
	_power = 0
	_spin = 0.0
	_asked = clock - 1.0   # no press saves this one
	_face.flash(&"surprised", 1.0)
	play("knock.ogg", 2.0, 0.8)
	burst(Vector3(PLACE.x, BEAM, PLACE.z + 0.15), Color("e8dcc0"), 20, 1.6, 0.04)
	float_word("BONK" if _bonks == 1 else "BONK x%d" % _bonks, Vector3(PLACE.x + 0.8, BEAM - 0.5, PLACE.z + 0.3), Color("ffd9a0"), 0.007)


func _step(delta: float) -> void:
	loop("rain.ogg", 0.5)
	if not _in:
		return
	if _bouncing:
		_bounce(minf(delta, 0.05))
		if _bouncing:
			hint("{talk}: bounce, just as you land     {fart}: extra lift     {cancel}: lie down")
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
		hint("{move_up}: bounce     {talk}: %s     {cancel}: get up" % ("open your eyes" if _rest else "rest your eyes"))
