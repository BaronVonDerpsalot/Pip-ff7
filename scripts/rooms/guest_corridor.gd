extends Room3D
## The Guest Corridor at the Steam Baths: six doors, all worth knocking on. 1 holds more frogs every time; 2 is full of ox, till
## a strong wind; 3 is a goose, who doesn't stay in 3; 4 has lost its knob (the room's lost thing: hand it in and the snail gets
## out); 5 is a darkroom; and 6 is this corridor, much smaller, with him in it.

const WIDE := 0.98
const DEEP := 1.5              # how far back a room behind a door goes
const DOORS_X: Array[float] = [-4.35, -2.61, -0.87, 0.87, 2.61, 4.35]
const PAINTS: Array[Color] = [Color("5f9a78"), Color("b5604a"), Color("e0b04c"), Color("5a7fae"), Color("7a5a86"), Color("c98a5a")]
const SMALL := 0.135           # the corridor in room 6, to this one
const LITTLE_SHOT := {"at": Vector3(3.55, 1.75, 1.7), "look": Vector3(4.3, 0.95, -2.4), "fov": 40.0}
enum { FROGS, OX, GOOSE, NO_KNOB, DARK, SMALLER }

var _hinges: Array[Node3D] = []
var _open := -1               # the door that is standing open (only 6 does)
var _knocks: Array[int] = [0, 0, 0, 0, 0, 0]
var _goose_due := -1          # knocks until the goose turns up behind somebody else's door
var _goose_seen := 0
var _little: Node3D           # room 6's corridor, and the Pip in it
var _little_pip: Node3D
var _little_anim: AnimationPlayer
var _above := false
var _shake := 0.0


func _init() -> void:
	size = Vector2(11.0, 4.8)
	ambient = Color(0.62, 0.54, 0.54)
	ambient_strength = 0.62


func _furnish() -> void:
	var gaps: Array[Dictionary] = []
	for x in DOORS_X:
		gaps.append({"x": x, "w": WIDE})
	shell(Color("d9b48c"), Color("7f4a3e"), Color("8a5f45"), gaps)
	var z := -size.y / 2.0
	var red := KitForms.paint(Color("a8433a"), 0.0)
	box(Vector3(9.8, 0.02, 1.5), red, Vector3(0, 0, 0.3))
	for sz: float in [-1.0, 1.0]:
		box(Vector3(9.8, 0.024, 0.1), KitForms.paint(Color("e0b04c"), 0.0), Vector3(0, 0, 0.3 + sz * 0.62))
	for i in 6:
		_door(i, DOORS_X[i], z)
	for i in 5:   # a brass lamp between each two
		var x := (DOORS_X[i] + DOORS_X[i + 1]) / 2.0
		KitForms.ball(_set, 0.05, KitForms.paint(Color("d9a23c"), 0.01), Vector3(x, 1.75, z + 0.06))
		KitForms.tube(_set, 0.15, 0.09, 0.2, KitForms.paint(Color("ffe3a8"), 0.012, 0.8), Vector3(x, 1.82, z + 0.16))
	for x: float in [-3.4, 0.0, 3.4]:
		lamp(Vector3(x, 2.1, z + 0.9), Color(1.0, 0.76, 0.48), 1.5, 4.2, x == 0.0)
	furniture("pottedPlant", Vector3(-5.0, 0, 1.5))
	furniture("pottedPlant", Vector3(5.0, 0, 1.5))
	model("res://assets/rooms/luggage_trolley.glb", 1.3, Vector3(-4.9, 0, 0.2), 70.0)
	hide_lost(Vector3(4.5, 0, 1.55), 20.0, 0.85)
	_make_little()


## A frame, a numbered door on a hinge, and a dark little room behind it.
func _door(i: int, x: float, z: float) -> void:
	var trim := KitForms.paint(Color("5e352c"), INK_LINE)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.1, GAP_HIGH + 0.06, 0.16), trim, Vector3(x + sx * (WIDE / 2.0 + 0.02), 0, z + 0.02))
	box(Vector3(WIDE + 0.24, 0.12, 0.2), trim, Vector3(x, GAP_HIGH, z + 0.03))
	var walls := KitForms.paint([Color("8fb8a0"), Color("c9a07a"), Color("e8d59a"), Color("8a97a8"), Color("3a2230"), Color("2a1d22")][i], 0.0)
	box(Vector3(WIDE + 0.5, GAP_HIGH + 0.3, 0.06), walls, Vector3(x, 0, z - DEEP))
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.06, GAP_HIGH + 0.3, DEEP - 0.2), walls, Vector3(x + sx * (WIDE / 2.0 + 0.22), 0, z - DEEP / 2.0 - 0.1))
	box(Vector3(WIDE + 0.5, 0.05, DEEP), KitForms.paint(Color("6f4a38"), 0.0), Vector3(x, -0.05, z - DEEP / 2.0))
	box(Vector3(WIDE + 0.5, 0.06, DEEP - 0.25), walls, Vector3(x, GAP_HIGH + 0.25, z - DEEP / 2.0 - 0.12))
	var hinge := Node3D.new()
	hinge.position = Vector3(x - WIDE / 2.0 + 0.03, 0, z + 0.02)
	add_child(hinge)
	var paint := KitForms.paint(PAINTS[i], 0.012)
	var panel := KitForms.paint(PAINTS[i].darkened(0.14), 0.0)
	box(Vector3(WIDE - 0.06, GAP_HIGH - 0.03, 0.06), paint, Vector3(WIDE / 2.0 - 0.03, 0.01, 0), 0.0, hinge)
	for y: float in [0.2, 0.95]:
		box(Vector3(0.62, 0.6, 0.02), panel, Vector3(WIDE / 2.0 - 0.03, y, 0.035), 0.0, hinge)
	words_on(str(i + 1), Vector3(WIDE / 2.0 - 0.03, 1.76, 0.045), 0.0052, Color("fff1d0"), Vector3.ZERO, hinge)
	if i != NO_KNOB or LostThings.home("knob"):
		KitForms.ball(hinge, 0.05, KitForms.paint(Color("e0b04c"), 0.008), Vector3(WIDE - 0.17, 0.98, 0.07))
	else:
		KitForms.ball(hinge, 0.03, KitForms.paint(Color("2a1d22"), 0.0), Vector3(WIDE - 0.17, 0.98, 0.03), Vector3(1, 1, 0.3))
	_hinges.append(hinge)
	spots.append({"at": Vector3(x, 0, z + 0.65), "r": 0.72, "words": _door_words.bind(i), "call": _knock.bind(i)})


func _door_words(i: int) -> String:
	return "shut it" if _open == i else "knock"


# --- Knocking ---

func _knock(i: int) -> void:
	busy = true
	hint("")
	if _open >= 0:
		var was := _open
		shot = {}
		await _swing(was, false)
		if was == i:
			busy = false
			_quiet = 0.2
			return
	put(Vector3(DOORS_X[i] + 0.1, 0, -size.y / 2.0 + 0.75), PI)
	clip("pip_idle")
	shot = {"at": Vector3(DOORS_X[i] * 0.86 + 0.5, 1.85, 3.1), "look": Vector3(DOORS_X[i], 1.0, -2.4), "fov": 40.0}
	play("knock.ogg", -3.0)
	await wait(0.75)
	_knocks[i] += 1
	if _goose_due > 0 and i != GOOSE and i != NO_KNOB:
		_goose_due -= 1
	if _goose_due == 0:
		_goose_due = 2
		await _goose_at(i)
	else:
		await call(["_frogs", "_ox", "_goose_at_home", "_no_knob", "_dark", "_smaller"][i])
	shot = LITTLE_SHOT if _open == SMALLER else {}
	clip("pip_idle")
	busy = false
	_quiet = 0.25


func _swing(i: int, wide: bool) -> void:
	play("creak.ogg", -8.0, 1.0 if wide else 1.25)
	if wide:
		var tw := create_tween().set_parallel(true)   # it opens outward, so he hops back
		tw.tween_property(pip, "position", Vector3(minf(DOORS_X[i] + 0.95, size.x / 2.0 - 0.4), 0, -size.y / 2.0 + 1.2), 0.35)
		tw.tween_property(pip, "rotation:y", PI + 0.7, 0.35)
	var turn := create_tween()
	turn.tween_property(_hinges[i], "rotation:y", -1.75 if wide else 0.0, 0.45 if wide else 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if wide else Tween.EASE_IN)
	await turn.finished
	_open = i if wide else -1
	if not wide:
		play("res://assets/audio/stack/land.ogg", -8.0, 0.8)
		if i == SMALLER:
			_little.visible = false


## Somebody standing in the room behind door `i`.
func _within(i: int, kind: String, tall: float, off := Vector3(0, 0, -0.55), yaw := 0.0, skin := "") -> KitCreature:
	return creature(kind, skin, tall, Vector3(DOORS_X[i], 0, -size.y / 2.0) + off, yaw, "idle_2")


## The door opens on `who`, they have their say, and it shuts.
func _scene(i: int, who: Array[KitCreature], words: String, fills := {}) -> void:
	await _swing(i, true)
	await say(words, fills)
	busy = true
	await _swing(i, false)
	for one in who:
		one.queue_free()


func _frogs() -> void:
	var n := mini(_knocks[FROGS], 4)
	var many: int = [1, 3, 6, 11][n - 1]
	var who: Array[KitCreature] = []
	for f in many:
		var row := f / 3
		var one := _within(FROGS, "frog", 0.62, Vector3((f % 3 - (minf(many, 3) - 1) / 2.0) * 0.36, 0.42 * row, -0.4 - 0.1 * row), (f % 3 - 1) * -14.0)
		one.scale = Vector3.ONE * (1.0 - 0.02 * f)
		who.append(one)
	await _scene(FROGS, who, "door_frogs_%d" % n)


func _ox() -> void:
	if GameState.get_flag("room_ox_loose"):
		var free := _within(OX, "ox", 0.95, Vector3(0, 0, -1.0), 65.0)
		await _scene(OX, [free] as Array[KitCreature], "door_ox_free")
		return
	var ox := _within(OX, "ox", 2.3, Vector3(0, -0.05, -1.55), 90.0)   # lying down, head to the door, and the door full of him
	await _swing(OX, true)
	await say("door_ox_1" if _knocks[OX] == 1 else "door_ox_2")
	captive = true   # one thing to do, if he thinks of it
	busy = false
	_quiet = 0.2
	var left_ := 7.0
	var blown := farts
	while left_ > 0.0 and farts == blown and captive:
		hint("{fart}: help     {talk}: leave him to it")
		await get_tree().process_frame
		if not is_inside_tree():
			return
		left_ -= get_process_delta_time()
	hint("")
	busy = true
	captive = false
	if farts > blown:
		await _pop(ox)
	await _swing(OX, false)
	ox.queue_free()


func _pop(ox: KitCreature) -> void:
	await wait(FART_RELEASE + 0.1)
	puff(ox.position + Vector3(0, 0.8, 1.8), Color(0.72, 0.8, 0.42), 1.0)
	play("res://assets/audio/skim/plop.ogg", 2.0, 0.45)
	float_word("POP", ox.position + Vector3(0, 1.6, 1.9), Color("fff1d0"), 0.008)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(ox, "position:z", ox.position.z + 0.55, 0.3)
	tw.tween_property(ox, "scale", Vector3.ONE * 0.42, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await wait(1.0)
	GameState.set_flag("room_ox_loose")
	GameState.pebbles += 15
	await say("door_ox_pop")
	busy = true


func _goose_at_home() -> void:
	if _goose_seen >= 4:
		await _swing(GOOSE, true)
		await say("door_goose_out")
		busy = true
		await _swing(GOOSE, false)
		return
	var goose := _within(GOOSE, "goose", 0.95)
	if _goose_due < 0:
		_goose_due = 2
	await _scene(GOOSE, [goose] as Array[KitCreature], "door_goose_1" if _goose_seen == 0 else "door_goose_home")


## Not her door, and yet. The third time it isn't behind the door at all.
func _goose_at(i: int) -> void:
	_goose_seen += 1
	if _goose_seen < 3:
		var goose := _within(i, "goose", 0.95)
		await _scene(i, [goose] as Array[KitCreature], "door_goose_%d" % (_goose_seen + 1))
		return
	await _swing(i, true)
	await say("door_goose_empty")
	busy = true
	var behind := creature("goose", "", 0.95, Vector3(DOORS_X[i] - 0.75, 0, 0.75), 168.0, "idle_2")
	shadow_under(behind, 0.4)
	shot = {"at": Vector3(DOORS_X[i] * 0.86 + 0.3, 2.3, 5.6), "look": Vector3(DOORS_X[i], 0.8, -0.4), "fov": 36.0}
	await wait(1.1)
	pip.rotation.y = 0.3
	_face.flash(&"surprised", 2.0)
	await say("door_goose_behind")
	busy = true
	_goose_seen = 4
	_goose_due = -2   # that's the lot
	await _swing(i, false)
	behind.queue_free()


func _no_knob() -> void:
	if not LostThings.home("knob"):
		await say("door_knob_found" if LostThings.found("knob") else "door_knob_%d" % mini(_knocks[NO_KNOB], 2))
		return
	if GameState.get_flag("room_snail_out"):
		await _swing(NO_KNOB, true)
		await say("door_snail_gone")
		busy = true
		await _swing(NO_KNOB, false)
		return
	var snail := _within(NO_KNOB, "snail", 0.9)
	GameState.set_flag("room_snail_out")
	GameState.pebbles += 20
	await _scene(NO_KNOB, [snail] as Array[KitCreature], "door_snail")


func _dark() -> void:
	var x := DOORS_X[DARK]
	var z := -size.y / 2.0
	var n := mini(_knocks[DARK], 4)
	var eyes: Array[Node3D] = []
	if n <= 2:   # only the eyes to be seen
		var black := box(Vector3(WIDE + 0.3, GAP_HIGH, 0.02), KitForms.paint(Color("120c12"), 0.0), Vector3(x, 0, z - 0.3), 0.0, self)
		eyes.append(black)
		for sx: float in [-1.0, 1.0]:
			var eye := KitForms.ball(self, 0.075, KitForms.paint(Color("fff6dc"), 0.0, 0.9), Vector3(x + sx * 0.12, 0.78, z - 0.2), Vector3(1, 1.15, 0.4))
			KitForms.ball(eye, 0.035, KitForms.paint(Color("231c28"), 0.0), Vector3(0.02, 0, 0.065))
			eyes.append(eye)
		_blink(eyes)
		await _scene(DARK, [] as Array[KitCreature], "door_dark_%d" % n)
	else:
		var red := lamp(Vector3(x, 1.7, z - 0.4), Color(1.0, 0.25, 0.2), 2.2, 2.2)
		eyes.append(red)
		for i in 4:   # the washing line of photographs, each of them him
			var card := box(Vector3(0.2, 0.24, 0.01), KitForms.paint(Color("f6ead2"), 0.006), Vector3(x - 0.36 + i * 0.24, 1.42 - 0.05 * sin(i * PI / 3.0), z - 0.65), 0.0, self)
			for ear: float in [-1.0, 1.0]:
				KitForms.ball(card, 0.028, KitForms.paint(Color("5a3d4a"), 0.0), Vector3(ear * 0.045, 0.045, 0.008), Vector3(1, 1, 0.2))
			KitForms.ball(card, 0.05, KitForms.paint(Color("5a3d4a"), 0.0), Vector3(0, 0.0, 0.008), Vector3(1, 1, 0.2))
			eyes.append(card)
		var who := _within(DARK, "hedgehog", 0.95, Vector3(-0.05, 0, -0.5))
		await _scene(DARK, [who] as Array[KitCreature], "door_dark_%d" % n)
	for e in eyes:
		e.queue_free()


func _blink(eyes: Array[Node3D]) -> void:
	for i in 12:
		await wait(1.1 if i % 3 else 0.5)
		for e in eyes.slice(1):
			if not is_instance_valid(e) or e.is_queued_for_deletion():
				return
			var tw: Tween = e.create_tween()
			tw.tween_property(e, "scale:y", 0.08, 0.06)
			tw.tween_property(e, "scale:y", 1.15, 0.09)


# --- Room 6 ---

## This corridor again, SMALL, standing on the floor of room 6: walls, doors, carpet and him.
func _make_little() -> void:
	_little = Node3D.new()
	var all := Node3D.new()
	var w := size.x
	var d := size.y
	var wall := KitForms.paint(Color("d9b48c"), 0.0)
	var panel := KitForms.paint(Color("7f4a3e"), 0.0)
	# narrower than the real one, or it wouldn't fit behind the door
	box(Vector3(w, 0.1, d), KitForms.paint(Color("8a5f45"), 0.0), Vector3(0, -0.1, 0), 0.0, all)
	box(Vector3(w, 3.3, 0.15), wall, Vector3(0, 0, -d / 2.0), 0.0, all)
	box(Vector3(w, 0.95, 0.2), panel, Vector3(0, 0, -d / 2.0 + 0.02), 0.0, all)
	box(Vector3(w - 1.0, 0.03, 1.5), KitForms.paint(Color("a8433a"), 0.0), Vector3(0, 0, 0.3), 0.0, all)
	for sx: float in [-1.0, 1.0]:
		box(Vector3(0.15, 3.3, d), wall, Vector3(sx * w / 2.0, 0, 0), 0.0, all)
	for i in 6:
		var paint := KitForms.paint(PAINTS[i] if i != SMALLER else Color("1c1216"), 0.05)
		box(Vector3(WIDE, GAP_HIGH, 0.1), paint, Vector3(DOORS_X[i], 0, -d / 2.0 + 0.14), 0.0, all)
	# and its own room 6 stands open too
	box(Vector3(0.1, GAP_HIGH, WIDE), KitForms.paint(PAINTS[SMALLER], 0.05), Vector3(DOORS_X[SMALLER] - WIDE / 2.0, 0, -d / 2.0 + WIDE / 2.0 + 0.1), 0.0, all)
	var one := MeshInstance3D.new()
	one.mesh = KitForms.baked(all)
	_little.add_child(one)
	_little.position = Vector3(DOORS_X[SMALLER], 0.62, -size.y / 2.0 - 0.52)
	_little.scale = Vector3(SMALL * 0.6, SMALL, SMALL)
	add_child(_little)
	box(Vector3(WIDE + 0.36, 0.6, 0.8), KitForms.paint(Color("6f4a38"), 0.012), Vector3(DOORS_X[SMALLER], 0, -size.y / 2.0 - 0.55))
	_little_pip = PIP.instantiate() as Node3D
	_little.add_child(_little_pip)
	StageGame3D._dress_pip(_little_pip)
	_little_pip.scale = Vector3(1.0 / 0.6, 1, 1) * StageGame3D.PIP_SCALE * 1.8   # a touch big, to be seen
	_little_anim = _little_pip.get_node("AnimationPlayer") as AnimationPlayer
	for clip_ in _little_anim.get_animation_list():
		_little_anim.get_animation(clip_).loop_mode = Animation.LOOP_LINEAR
	var bulb := lamp(Vector3(DOORS_X[SMALLER], 1.45, -size.y / 2.0 - 0.15), Color(1.0, 0.8, 0.55), 1.3, 1.4)
	bulb.reparent(_little)
	_little.visible = false


func _smaller() -> void:
	_little.visible = true
	await _swing(SMALLER, true)
	if not GameState.get_flag("room_little_met"):
		GameState.set_flag("room_little_met")
		await say("door_small")
		busy = true
	elif _above:
		await say("door_small_again")
		busy = true


## The one in there does what he does. So does whoever is upstairs of him.
func _farted() -> void:
	if _open != SMALLER:
		return
	await wait(0.45)
	play(PipSounds.FART_FALLBACK, -10.0, 2.6)
	puff(_little.to_global(_little_pip.position) + Vector3(0, 0.08, 0.05), Color(0.72, 0.8, 0.42), 0.0)
	if _above:
		return
	_above = true
	busy = true   # from here, or he could be knocking on five when the ceiling speaks
	hint("")
	await wait(1.6)
	play(PipSounds.FART_FALLBACK, 5.0, 0.3)
	play("whoomph.ogg", 0.0, 0.5)
	_shake = 1.0
	for i in 9:
		bits(Vector3(randf_range(-4.5, 4.5), 3.2, randf_range(-2.0, 1.4)), Color("e8d8bc"), 14, 1.6, 0.04).gravity = Vector3(0, -3.0, 0)
	_face.flash(&"surprised", 3.0)
	await wait(1.9)
	await say("door_small_above")


func _step(delta: float) -> void:
	if _shake > 0.0:
		_shake = move_toward(_shake, 0.0, delta * 0.7)
		camera.h_offset = sin(clock * 47.0) * 0.07 * _shake
		camera.v_offset = sin(clock * 39.0) * 0.07 * _shake
	if not _little.visible:
		return
	_little_pip.position = Vector3(pip.position.x * 0.94, 0, pip.position.z)
	_little_pip.rotation.y = pip.rotation.y
	if _little_anim.current_animation != _anim.current_animation and _anim.current_animation != "":
		_little_anim.play(_anim.current_animation)
	if _anim.current_animation != "":
		_little_anim.seek(_anim.current_animation_position, true)


func _press(action: StringName) -> void:   # only in the ox's doorway
	if action == &"fart":
		pip.rotation.y = 0.3
		clip("pip_fart")
		let_fart()
	elif action in [&"talk", &"cancel"]:
		captive = false


func _process(delta: float) -> void:
	super(delta)
	# He wanders off: room 6 is left open, as anybody would.
	if _open == SMALLER and not busy and pip.position.x < 0.6:
		busy = true
		shot = {}
		await _swing(SMALLER, false)
		busy = false
