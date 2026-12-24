extends Room3D
## The Lantern Workshop: a dim room, a bench and a goat who makes paper lanterns and keeps eating them. He picks a shape and a
## colour, lights it (a fart lights it green) and it goes up into the rafters, where it stays for good. Twelve light the room.

const BENCH := Vector3(0, 0, -0.75)
const MADE_AT := Vector3(0, 1.28, -0.7)
const HUNG := "room_lanterns"       # two letters a lantern: its shape, then its colour
const MOST := 12
const GREEN := 5                    # the colour only wind makes
const COLOURS: Array[Color] = [Color("ff8a4a"), Color("ffd05a"), Color("ff7fa6"), Color("7fc8ff"), Color("c79aff"), Color("8df06a")]
enum { ROUND, BOX, STAR, FISH, MOUSE, SHAPES }

var _goat: KitCreature
var _shape := ROUND
var _colour := 0
var _making: Node3D
var _hung: Array[Node3D] = []
var _glows: Array[OmniLight3D] = []
var _air: Environment


func _init() -> void:
	size = Vector2(8.4, 6.0)
	ambient = Color(0.46, 0.42, 0.62)
	ambient_strength = 0.4
	backdrop = Color(0.04, 0.035, 0.08)
	arrival = "lantern_hello"
	arrival_shot = {"at": Vector3(0.1, 2.0, 3.9), "look": Vector3(-1.2, 1.15, -1.0), "fov": 40.0}


func _furnish() -> void:
	shell(Color("a08a94"), Color("54404c"), Color("7d604f"))
	var wood := KitForms.paint(Color("8a5f42"), INK_LINE)
	box(Vector3(2.5, 0.1, 0.95), wood, BENCH + Vector3(0, 0.78, 0))
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.12, 0.78, 0.8), wood, BENCH + Vector3(sx * 1.1, 0, 0))
	box(Vector3(2.1, 0.08, 0.7), wood, BENCH + Vector3(0, 0.22, 0))
	block(Rect2(BENCH.x - 1.25, BENCH.z - 0.48, 2.5, 0.96))
	for i in 5:   # paper on rolls, and pots of paste
		KitForms.tube(_set, 0.06, 0.06, 0.8, KitForms.paint(COLOURS[i].lerp(Color("f3e6cf"), 0.35), 0.01), BENCH + Vector3(-0.85 + i * 0.13, 0.37, -0.3), Vector3(PI / 2.0, 0, 0))
	KitForms.tube(_set, 0.1, 0.11, 0.16, KitForms.paint(Color("e9dcc0"), 0.012), BENCH + Vector3(-1.0, 0.88, 0.15))
	KitForms.tube(_set, 0.012, 0.012, 0.3, KitForms.paint(Color("7a5236"), 0.006), BENCH + Vector3(-1.0, 0.95, 0.15), Vector3(0, 0, 0.35))
	KitForms.tube(_set, 0.07, 0.08, 0.13, KitForms.paint(Color("7f9fb0"), 0.012), BENCH + Vector3(1.02, 0.88, 0.2))
	for x: float in [-2.6, 0.0, 2.6]:   # the rafters they hang from
		box(Vector3(0.16, 0.16, 3.4), KitForms.paint(Color("463541"), INK_LINE), Vector3(x, 3.22, -1.4))
	furniture("bookcaseOpen", Vector3(-3.75, 0, -1.2), 90.0)
	model("res://assets/new_models/crate.glb", 0.7, Vector3(3.55, 0, -2.3), 12.0)
	model("res://assets/new_models/crate.glb", 0.5, Vector3(3.6, 0, -1.45), -20.0)
	model("res://assets/rooms/eaten_lantern.glb", 0.5, Vector3(-1.55, 0, -0.2), 35.0, false)   # one she started on
	round_rug(Vector3(0, 0, 1.0), 1.15, [Color("6a4a6e"), Color("e0a85a"), Color("4f5f86")])
	_goat = creature("goat", "", 1.2, Vector3(-2.15, 0, -1.35), 28.0, "idle_2")
	blockers.append({"c": Vector2(-2.15, -1.35), "r": 0.35})
	hide_lost(Vector3(3.15, 0, 0.35), -28.0, 0.9)
	lamp(Vector3(1.5, 2.5, 1.2), Color(1.0, 0.74, 0.46), 1.3, 5.0, true)
	for i in 4:   # the lanterns' own light: one for each three
		_glows.append(lamp(Vector3([-2.4, 2.4, -0.8, 0.8][i], 2.2, -1.1), Color.WHITE, 0.0, 5.0))
	_air = (find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment).environment
	for i in lit().length() / 2:
		var one := lantern(int(lit()[i * 2]), int(lit()[i * 2 + 1]), true)
		one.position = _place_of(i)
		add_child(one)
		_hung.append(one)
	_brighten(1.0)
	spots.append({"at": BENCH + Vector3(0.35, 0, 1.0), "r": 0.95, "words": "make a lantern", "call": _sit_to_it})
	spots.append({"at": _goat.position + Vector3(0.1, 0, 0.85), "r": 0.8, "words": "talk to the goat", "call": _ask})


# --- The lanterns ---

static func lit() -> String:
	return String(GameState.get_flag(HUNG, ""))


## One paper lantern, its middle at the origin, on a bit of string.
static func lantern(shape: int, colour: int, on: bool) -> Node3D:
	var it := Node3D.new()
	var c := COLOURS[colour]
	var paper := KitForms.paint(c if on else c.lerp(Color("c9b8a0"), 0.35), 0.014, 0.8 if on else 0.0)
	var trim := KitForms.paint(Color("5a3d33"), 0.0)
	var dark := KitForms.paint(Color("2c2028"), 0.0)
	KitForms.tube(it, 0.007, 0.007, 0.35, trim, Vector3(0, 0.24, 0), Vector3.ZERO, 4)
	match shape:
		ROUND:
			KitForms.ball(it, 0.26, paper, Vector3.ZERO, Vector3(1, 0.88, 1))
			for i in 3:
				var y := (i - 1) * 0.11
				KitForms.ring(it, sqrt(0.068 - y * y * 1.29) - 0.012, sqrt(0.068 - y * y * 1.29) + 0.008, trim, Vector3(0, y, 0))
			KitForms.tube(it, 0.1, 0.1, 0.05, trim, Vector3(0, 0.2, 0))
			KitForms.tube(it, 0.1, 0.1, 0.05, trim, Vector3(0, -0.25, 0))
		BOX:
			KitForms.tube(it, 0.2, 0.28, 0.42, paper, Vector3(0, -0.22, 0), Vector3(0, PI / 4.0, 0), 4)
			KitForms.tube(it, 0.31, 0.05, 0.1, trim, Vector3(0, 0.2, 0), Vector3(0, PI / 4.0, 0), 4)
			KitForms.tube(it, 0.22, 0.22, 0.03, trim, Vector3(0, -0.24, 0), Vector3(0, PI / 4.0, 0), 4)
		STAR:
			KitForms.ball(it, 0.16, paper, Vector3.ZERO, Vector3(1, 1, 0.75))
			for i in 5:
				var a := TAU * i / 5.0
				KitForms.tube(it, 0.105, 0.0, 0.25, paper, Vector3(sin(a), cos(a), 0) * 0.09, Vector3(0, 0, -a), 5)
		FISH:
			KitForms.ball(it, 0.22, paper, Vector3(-0.04, 0, 0), Vector3(1.25, 0.85, 0.6))
			for sy: float in [-1.0, 1.0]:
				KitForms.ball(it, 0.11, paper, Vector3(0.3, sy * 0.09, 0), Vector3(1.0, 0.75, 0.3))
			KitForms.ball(it, 0.1, paper, Vector3(-0.02, 0.18, 0), Vector3(1.3, 0.7, 0.3))
			KitForms.ball(it, 0.045, KitForms.paint(Color.WHITE, 0.006), Vector3(-0.2, 0.05, 0.1))
			KitForms.ball(it, 0.024, dark, Vector3(-0.215, 0.05, 0.14))
		MOUSE:
			KitForms.ball(it, 0.22, paper, Vector3(0, -0.04, 0), Vector3(1, 0.92, 0.85))
			KitForms.ball(it, 0.035, dark, Vector3(0, -0.08, 0.19))
			for sx: float in [-1.0, 1.0]:
				KitForms.ball(it, 0.14, paper, Vector3(sx * 0.2, 0.14, -0.02), Vector3(1, 1, 0.4))
				KitForms.ball(it, 0.04, dark, Vector3(sx * 0.085, 0.0, 0.165), Vector3(1, 1.2, 0.6))
	return it


## Where the `i`th hangs: three rows, the high ones at the back.
static func _place_of(i: int) -> Vector3:
	var order := [5, 6, 1, 2, 4, 7, 0, 3, 9, 10, 8, 11]
	var at: int = order[i % MOST]
	var row := at / 4
	return Vector3((at % 4 - 1.5) * 1.75 + [0.0, 0.45, -0.35][row], [2.78, 2.3, 1.98][row], [-2.35, -1.7, -1.0][row])


func _brighten(k: float) -> void:
	var much := minf(1.0, _hung.size() / float(MOST))
	_air.ambient_light_energy = lerpf(_air.ambient_light_energy, lerpf(ambient_strength, 0.82, much), k)
	_air.ambient_light_color = _air.ambient_light_color.lerp(ambient.lerp(Color(0.78, 0.62, 0.56), much), k)
	for g in _glows.size():
		var mix := Color.BLACK
		var n := 0
		for i in range(g, _hung.size(), _glows.size()):
			mix += COLOURS[int(lit()[i * 2 + 1])] if i * 2 + 1 < lit().length() else Color.WHITE
			n += 1
		if n > 0:
			_glows[g].light_color = Color(mix.r / n, mix.g / n, mix.b / n)
		_glows[g].light_energy = lerpf(_glows[g].light_energy, n * 0.24, k)


# --- At the bench ---

func _ask() -> void:
	var n := _hung.size()
	await say("lantern_full" if n >= MOST else ("lantern_none" if n == 0 else "lantern_some"), {"n": str(n), "left": str(MOST - n)})


func _sit_to_it() -> void:
	captive = true
	put(BENCH + Vector3(0.95, 0, 0.95), PI + 0.75)
	clip("pip_idle")
	shot = {"at": Vector3(0.5, 2.15, 3.9), "look": Vector3(0, 1.45, -0.9), "fov": 38.0}
	if not GameState.get_flag("room_lantern_met"):
		GameState.set_flag("room_lantern_met")
		await say("lantern_bench")
	_paper()


## A new one on the bench, not lit yet.
func _paper() -> void:
	if _making != null:
		_making.queue_free()
	_making = lantern(_shape, _colour, false)
	_making.position = MADE_AT
	add_child(_making)
	_making.scale = Vector3.ONE * 0.7
	create_tween().tween_property(_making, "scale", Vector3.ONE * 1.15, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _press(action: StringName) -> void:
	if _making == null:
		return
	match action:
		&"move_left", &"move_right":
			_colour = posmod(_colour + (1 if action == &"move_right" else -1), GREEN)
			play("res://assets/audio/stack/move.ogg", -10.0, 1.0 + 0.06 * _colour)
			_paper()
		&"move_up", &"move_down":
			_shape = posmod(_shape + (1 if action == &"move_down" else -1), SHAPES)
			play("res://assets/audio/stack/turn.ogg", -10.0, 1.0 + 0.06 * _shape)
			_paper()
		&"talk":
			_light(_colour)
		&"fart":
			_blow()
		&"cancel":
			_get_up()


func _get_up() -> void:
	if _making != null:
		_making.queue_free()
		_making = null
	shot = {}
	captive = false
	put(BENCH + Vector3(0.35, 0, 1.05), 0.0)


## Lit the other way: he turns his back on it.
func _blow() -> void:
	busy = true
	hint("")
	pip.rotation.y = pip_yaw + PI
	let_fart()
	await wait(FART_RELEASE + 0.12)
	burst(MADE_AT, COLOURS[GREEN], 40, 3.2, 0.05)
	play("whoomph.ogg", -5.0, 1.5)
	await _light(GREEN)
	pip.rotation.y = pip_yaw


func _light(colour: int) -> void:
	busy = true
	hint("")
	var one := _making
	_making = null
	one.queue_free()
	one = lantern(_shape, colour, true)
	one.position = MADE_AT
	one.scale = Vector3.ONE * 1.15
	add_child(one)
	if colour != GREEN:
		play("res://assets/audio/stack/keep.ogg", -5.0, 1.1)
		burst(MADE_AT, COLOURS[colour], 14, 1.6, 0.03)
	_face.flash(&"happy", 2.5)
	await wait(0.5)
	if _hung.size() >= MOST:
		await _eat_oldest()
	var i := _hung.size()
	var to := _place_of(i)
	var tw := create_tween()   # up it goes, wandering a bit
	tw.tween_property(one, "position", MADE_AT.lerp(to, 0.5) + Vector3(0.35, 0.3, 0.35), 0.8 if colour != GREEN else 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(one, "position", to, 0.9 if colour != GREEN else 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tw.finished
	play("res://assets/audio/stack/level.ogg", -12.0, 0.9 + 0.05 * i)
	_hung.append(one)
	GameState.set_flag(HUNG, lit() + str(_shape) + str(colour))
	var said := ""
	if colour == GREEN and not GameState.get_flag("room_lantern_green"):
		GameState.set_flag("room_lantern_green")
		said = "lantern_green"
	elif _hung.size() == 4:
		said = "lantern_peckish"
	if said != "":
		await say(said)
	if _hung.size() == MOST and not GameState.get_flag("room_lantern_all"):
		GameState.set_flag("room_lantern_all")
		await _all_lit()
		return
	busy = false
	_quiet = 0.2
	_paper()


## Twelve: the lot of them sway, and the goat is moved, though not enough to stop being a goat.
func _all_lit() -> void:
	busy = true
	shot = {"at": Vector3(0, 2.3, 5.4), "look": Vector3(0, 1.75, -1.2), "fov": 44.0}
	play("res://assets/audio/stack/clear_4.ogg", -5.0)
	_goat.play_clip("cheer")
	for i in _hung.size():
		burst(_hung[i].position, COLOURS[int(lit()[i * 2 + 1])], 8, 1.2, 0.025)
		await wait(0.12)
	await wait(1.4)
	_goat.play_clip("idle_2")
	await say("lantern_all")
	GameState.pebbles += 12
	_get_up()


## Thirteen won't fit, and she has the answer to that.
func _eat_oldest() -> void:
	var old := _hung.pop_front() as Node3D
	GameState.set_flag(HUNG, lit().substr(2))
	var mouth := _goat.position + Vector3(0.25, 0.95, 0.35)
	var tw := create_tween()
	tw.tween_property(old, "position", mouth, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(old, "scale", Vector3.ONE * 0.55, 0.7)
	await tw.finished
	old.queue_free()
	play("res://assets/audio/stack/munch.ogg", -3.0)
	float_word("munch", mouth + Vector3(0, 0.4, 0))
	burst(mouth, Color("f3e6cf"), 20, 1.6, 0.03)
	for i in _hung.size():
		create_tween().tween_property(_hung[i], "position", _place_of(i), 0.6).set_trans(Tween.TRANS_SINE)
	await wait(0.6)
	if not GameState.get_flag("room_lantern_eaten"):
		GameState.set_flag("room_lantern_eaten")
		await say("lantern_eaten")
		busy = true


func _farted() -> void:
	if captive:
		return
	for one in _hung:   # they all swing
		one.set_meta("push", 0.5)


func _step(delta: float) -> void:
	_brighten(minf(1.0, delta * 1.5))
	for i in _hung.size():
		var push := float(_hung[i].get_meta("push", 0.0))
		_hung[i].set_meta("push", move_toward(push, 0.0, delta * 0.2))
		_hung[i].rotation.z = sin(clock * 1.1 + i * 1.7) * 0.06 + sin(clock * 5.0 + i) * push
		_hung[i].rotation.y = sin(clock * 0.35 + i * 2.1) * 0.35
	if _making != null:
		_making.rotation.y = sin(clock * 0.9) * 0.3
		if not busy:
			hint("left, right: colour     up, down: shape     {talk}: light it     {cancel}: get up" + ("     (%d of %d up)" % [_hung.size(), MOST] if _hung.size() < MOST else ""))
