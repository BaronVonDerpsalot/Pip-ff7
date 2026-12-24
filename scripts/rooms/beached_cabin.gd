extends Room3D
## The beached cabin: a boat balanced on a rock. The floor tips to whichever side Pip is on, everything loose slides, and an
## otter sleeps through it in a chair on castors. Run from side to side in time with it and she goes: off the rock and into the
## sea, where she stays.

const GONE := "room_cabin_afloat"
const SWING := 1.75            # radians a second: how fast she rocks if left to it
const LEAN := 0.03             # how far she tips for each metre he is off the middle
const DRAG := 0.12
const TIPS_AT := 0.27          # past this she goes

var _tilt := 0.0
var _tip_speed := 0.0
var _loose: Array[Dictionary] = []   # {"node", "x", "v", "grip", "r", "roll"}: what slides, along x
var _chair := {}
var _marble := {}
var _otter: KitCreature
var _glass: Array[ShaderMaterial] = []
var _lamp_arm: Node3D
var _afloat := false
var _going := false
var _creak := 1.0
var _hinted := false


func _init() -> void:
	size = Vector2(8.6, 5.0)
	ambient = Color(0.62, 0.58, 0.56)
	ambient_strength = 0.66
	backdrop = Color(0.12, 0.2, 0.25)


func _furnish() -> void:
	_afloat = bool(GameState.get_flag(GONE))
	shell(Color("cfd8c4"), Color("4f7080"), Color("a8845a"))
	var z := -size.y / 2.0
	var brass := KitForms.paint(Color("d9a23c"), 0.012)
	for i in 3:
		var x := (i - 1) * 2.35
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://scripts/rooms/porthole.gdshader")
		mat.set_shader_parameter("along", (i - 1) * 4.0)
		mat.set_shader_parameter("afloat", 1.0 if _afloat else 0.0)
		_glass.append(mat)
		var pane := QuadMesh.new()
		pane.size = Vector2(1.1, 1.1)
		KitForms.add(self, pane, mat, Vector3(x, 1.95, z + 0.04))
		KitForms.ring(self, 0.52, 0.66, brass, Vector3(x, 1.95, z + 0.06), Vector3(PI / 2.0, 0, 0))
		for b in 8:
			var a := TAU * b / 8.0
			KitForms.ball(_set, 0.025, KitForms.paint(Color("8a6424"), 0.0), Vector3(x + sin(a) * 0.59, 1.95 + cos(a) * 0.59, z + 0.12))
	box(Vector3(1.0, 0.44, 0.05), KitForms.paint(Color("f3dfb8"), 0.012), Vector3(1.17, 2.5, z + 0.08))
	words_on("DO NOT\nROCK IT", Vector3(1.17, 2.72, z + 0.12), 0.0026, Color("a02c24"))
	box(Vector3(1.0, 0.44, 0.05), KitForms.paint(Color("f3dfb8"), 0.012), Vector3(-1.17, 2.5, z + 0.08))
	words_on("STILL A\nBOAT", Vector3(-1.17, 2.72, z + 0.12), 0.0026)
	for sx: float in [-1.0, 1.0]:   # a bunk at each end, and ribs up the walls
		box(Vector3(0.8, 0.5, 2.2), KitForms.paint(Color("7a5a3c"), INK_LINE), Vector3(sx * 3.88, 0, -1.3))
		KitForms.ball(_set, 0.42, KitForms.paint([Color("b5504a"), Color("5f8a96")][int(sx > 0.0)], 0.014), Vector3(sx * 3.88, 0.55, -1.2), Vector3(0.95, 0.35, 2.4))
		KitForms.ball(_set, 0.25, KitForms.paint(Color("f6ead2"), 0.012), Vector3(sx * 3.88, 0.66, -2.05), Vector3(1.2, 0.5, 0.8))
		block(Rect2(sx * 3.88 - 0.4, -2.4, 0.8, 2.2))
		for rz: float in [-0.1, 1.5]:
			box(Vector3(0.12, WALL_HIGH, 0.16), KitForms.paint(Color("6a4a34"), INK_LINE), Vector3(sx * 4.22, 0, rz))
	_wheel(z)
	_lamp_arm = Node3D.new()   # hangs true whatever the floor does
	_lamp_arm.position = Vector3(0, 3.1, -0.4)
	add_child(_lamp_arm)
	KitForms.tube(_lamp_arm, 0.012, 0.012, 0.6, KitForms.paint(Color("5a3d33"), 0.0), Vector3(0, -0.6, 0), Vector3.ZERO, 5)
	KitForms.tube(_lamp_arm, 0.17, 0.09, 0.24, KitForms.paint(Color("ffe3a8"), 0.012, 0.9), Vector3(0, -0.82, 0))
	var glow := lamp(Vector3.ZERO, Color(1.0, 0.78, 0.5), 2.0, 6.5, true)
	glow.reparent(_lamp_arm)
	glow.position = Vector3(0, -0.95, 0.2)
	_chair_and_otter()
	_slides(model("res://assets/new_models/barrel.glb", 0.75, Vector3.ZERO, 0.0, false), 2.4, -1.75, 0.5, 0.34)
	_slides(model("res://assets/new_models/crate.glb", 0.5, Vector3.ZERO, 10.0, false), -2.3, -1.9, 0.75, 0.32)
	_slides(_plate(), 0.9, 0.45, 0.3, 0.2)
	hide_lost(Vector3(-1.6, 0, 1.15), 0.0, 0.7)
	if not _dropped.is_empty():
		_slides(_dropped["node"], -1.6, 1.15, 0.12, 0.13, 0.13)
		_marble = _loose[-1]
	camera.top_level = true
	spots.append({"at": Vector3(0, 0, z + 0.8), "r": 0.8, "words": "try the wheel", "call": _steer})


func _wheel(z: float) -> void:
	var wood := KitForms.paint(Color("8a5a34"), 0.012)
	var at := Vector3(0, 0.95, z + 0.42)
	KitForms.tube(_set, 0.12, 0.09, 0.95, wood, Vector3(0, 0, z + 0.25))
	KitForms.ring(_set, 0.3, 0.38, wood, at, Vector3(PI / 2.0, 0, 0))
	for i in 4:
		KitForms.tube(_set, 0.022, 0.022, 0.96, wood, at - Vector3(sin(PI * i / 4.0), cos(PI * i / 4.0), 0) * 0.48, Vector3(0, 0, -PI * i / 4.0), 6)
	KitForms.ball(_set, 0.07, KitForms.paint(Color("d9a23c"), 0.01), at + Vector3(0, 0, 0.04))
	block(Rect2(-0.4, z, 0.8, 0.45))


func _chair_and_otter() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var chair := furniture("loungeChair", Vector3.ZERO, 0.0, 1.05, false)
	chair.reparent(holder)
	chair.position = Vector3(0, 0.1, 0)
	var middle := chair.transform * chair.get_aabb()
	chair.position -= Vector3(middle.get_center().x, 0, middle.get_center().z)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			KitForms.ball(holder, 0.07, KitForms.paint(Color("3a3444"), 0.01), Vector3(sx * 0.38, 0.06, sz * 0.36))
	_otter = creature("otter", "", 1.0, Vector3.ZERO, 0.0, "sit_doze")
	_otter.reparent(holder)
	_otter.position = Vector3(0, 0.55, 0.15)   # on the seat, not in it
	_chair = _slides(holder, -0.9, -0.75, 0.22, 0.55)
	_chair["spot"] = {"at": Vector3.ZERO, "r": 1.1, "words": _otter_words, "call": _ask}
	spots.append(_chair["spot"])


## A plate with a fish on it that nobody has finished.
func _plate() -> Node3D:
	var it := Node3D.new()
	add_child(it)
	KitForms.tube(it, 0.12, 0.2, 0.04, KitForms.paint(Color("f3efe2"), 0.01), Vector3.ZERO, Vector3.ZERO, 20)
	KitForms.ball(it, 0.1, KitForms.paint(Color("7fa3b5"), 0.01), Vector3(-0.02, 0.07, 0), Vector3(1.3, 0.4, 0.6))
	KitForms.ball(it, 0.05, KitForms.paint(Color("7fa3b5"), 0.01), Vector3(0.13, 0.07, 0), Vector3(0.7, 0.4, 1.3))
	return it


## Lets `node` slide along x at depth `z`. `grip` is how steep the floor must be before it goes; `roll`, its radius if it rolls.
func _slides(node: Node3D, x: float, z: float, grip: float, r: float, roll := 0.0) -> Dictionary:
	node.position = Vector3(x, node.position.y, z)
	var it := {"node": node, "x": x, "z": z, "v": 0.0, "grip": grip * 0.1, "r": r, "roll": roll}
	if roll == 0.0:
		it["block"] = {"c": Vector2(x, z), "r": r}
		blockers.append(it["block"])
	_loose.append(it)
	return it


# --- Talk ---

func _otter_words() -> String:
	return "talk to the otter" if _afloat else "wake the otter"


func _ask() -> void:
	if _afloat:
		say("cabin_afloat")
		return
	_hinted = true
	say("cabin_asleep")


func _steer() -> void:
	if not _afloat:
		say("cabin_wheel")
		return
	_tip_speed += 0.3
	play("creak.ogg", -6.0, 0.8)
	say("cabin_steer")


# --- Tipping ---

func _farted() -> void:
	# It pushes him, and he pushes her.
	_tip_speed -= sin(pip.rotation.y) * 0.16


func _step(delta: float) -> void:
	_rock(delta)
	for it in _loose:
		_slide(it, delta)
	if not _chair.is_empty():
		(_chair["node"] as Node3D).rotation.y = lerp_angle((_chair["node"] as Node3D).rotation.y, clampf(_chair["v"] * 0.25, -0.5, 0.5), delta * 4.0)
		_chair["spot"]["at"] = Vector3(_chair["x"], 0, _chair["z"])
	if not _dropped.is_empty() and not _marble.is_empty():
		_dropped["spot"]["at"] = Vector3(_marble["x"], 0, _marble["z"])
	elif not _marble.is_empty():
		_loose.erase(_marble)
		_marble = {}


func _rock(delta: float) -> void:
	delta = minf(delta, 0.05)
	if _going:
		pass
	elif _afloat:
		var swell := sin(clock * 0.9) * 0.045 + sin(clock * 0.57 + 1.0) * 0.03
		_tip_speed += ((swell - pip.position.x * LEAN * 0.4 - _tilt) * SWING * SWING - 2.0 * 0.3 * SWING * _tip_speed) * delta
		_tilt += _tip_speed * delta
		position.y = sin(clock * 1.1) * 0.05
	else:
		_tip_speed += ((-pip.position.x * LEAN - _tilt) * SWING * SWING - 2.0 * DRAG * SWING * _tip_speed) * delta
		_tilt += _tip_speed * delta
		if absf(_tilt) > TIPS_AT and not busy:
			_go()
	rotation.z = _tilt
	_lamp_arm.rotation.z = lerpf(_lamp_arm.rotation.z, -_tilt * 1.15, delta * 5.0)
	for mat in _glass:
		mat.set_shader_parameter("tilt", _tilt)
	_creak -= delta * absf(_tip_speed) * 4.0
	if _creak <= 0.0:
		_creak = 1.0
		play("creak.ogg", lerpf(-20.0, -4.0, clampf(absf(_tilt) / TIPS_AT, 0.0, 1.0)), randf_range(0.7, 1.05))


func _slide(it: Dictionary, delta: float) -> void:
	delta = minf(delta, 0.05)
	var pull := -sin(_tilt) * 7.0
	var hold: float = it["grip"] * 7.0
	if absf(it["v"]) < 0.02 and absf(pull) < hold:
		it["v"] = 0.0
	else:
		it["v"] += pull * delta
		it["v"] = move_toward(it["v"], 0.0, hold * 0.6 * delta)
	var to: float = it["x"] + it["v"] * delta
	var edge := size.x / 2.0 - float(it["r"]) - (0.85 if it["z"] < 0.0 else 0.1)
	if absf(to) > edge:   # it fetches up against the bunk
		if absf(it["v"]) > 0.7:
			play("res://assets/audio/stack/land.ogg", -10.0 + minf(absf(it["v"]) * 2.0, 6.0), 0.7)
		to = clampf(to, -edge, edge)
		it["v"] *= -0.3
	it["x"] = to
	var node := it["node"] as Node3D
	node.position.x = to
	if float(it["roll"]) > 0.0:
		node.rotation.z -= it["v"] * delta / float(it["roll"])
	if it.has("block"):
		it["block"]["c"] = Vector2(to, it["z"])
		_shove(it)


## What slides into him takes him with it.
func _shove(it: Dictionary) -> void:
	var off := Vector2(pip.position.x - it["x"], pip.position.z - it["z"])
	var least: float = float(it["r"]) + PIP_WIDE * 0.8
	if busy or off.length() >= least or absf(it["v"]) < 0.05:
		return
	var out := off.normalized() * (least + 0.01)
	pip.position.x = clampf(it["x"] + out.x, -size.x / 2.0 + PIP_WIDE, size.x / 2.0 - PIP_WIDE)
	pip.position.z = clampf(it["z"] + out.y, -size.y / 2.0 + PIP_WIDE, size.y / 2.0 - 0.15)
	_face.flash(&"surprised", 0.6)


## Off the rock, down the beach and in.
func _go() -> void:
	_going = true
	busy = true
	hint("")
	var way := signf(_tilt)
	_face.flash(&"surprised", 4.0)
	play("creak.ogg", 2.0, 0.5)
	shot = {"at": Vector3(0, 3.1, size.y / 2.0 + 7.6), "look": Vector3(0, 1.2, -0.5), "fov": 40.0}
	var tw := create_tween()
	tw.tween_property(self, "_tilt", way * 0.4, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	play("whoomph.ogg", 0.0, 0.7)
	tw = create_tween()   # sliding
	tw.tween_property(self, "_tilt", way * 0.33, 0.12)
	tw.tween_property(self, "_tilt", way * 0.42, 0.12)
	tw.set_loops(5)
	var sink := create_tween()
	sink.tween_property(self, "position:y", -0.5, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await wait(1.2)
	tw.kill()
	play("res://assets/audio/skim/plop.ogg", 4.0, 0.35)
	play("whoomph.ogg", 2.0, 1.1)
	for i in 14:   # it comes in at the front, a bit
		burst(Vector3(lerpf(-4.0, 4.0, i / 13.0), 0.1, size.y / 2.0 + 0.1), Color("d9f1f7"), 26, 6.0, 0.08)
	for mat in _glass:
		mat.set_shader_parameter("afloat", 1.0)
	tw = create_tween()
	tw.tween_property(self, "_tilt", -way * 0.2, 0.7).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_tilt", way * 0.1, 0.8).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_tilt", 0.0, 0.7).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(self, "position:y", 0.0, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await tw.finished
	_afloat = true
	_going = false
	_tip_speed = 0.0
	GameState.set_flag(GONE)
	_otter.play_clip("sit")
	shot = {}
	await say("cabin_launch")
	GameState.pebbles += 25


func _place_camera(k: float) -> void:
	super(k)
	if _afloat or _going:
		return
	# The eye leans a little with her, so it is felt as well as seen.
	camera.rotate_object_local(Vector3.BACK, _tilt * 0.25)
