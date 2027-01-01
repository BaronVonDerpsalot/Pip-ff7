class_name DigGame
extends Node3D
## The Short Way Through (THE-437): Pip digs through the cliff after the tapping, seen from the side. DigRules is the game; this draws it, in a small
## world of its own over the town, which isn't drawn meanwhile. DivideCave owns it and says which of the three digs it is.

signal over(pebbles: int)      ## -1 when he left before he found anything

const DOT := 14                ## of `dug`, to a cell
const EDGE := 2                ## cells of earth round the dig that `dug` also covers
const BORE := 0.47             ## half as high as a tunnel
const HEARS := 5.5             ## cells: any nearer and he sees where the tap comes from
const GAS := Color("a9b04a")
const PIP_TALL := 0.23

var town: Node3D
var folk: DivideFolk
var which := 0
var rules: DigRules
var going := false
var _view := SubViewport.new()
var _world := Node3D.new()
var _cam := Camera3D.new()
var _earth := ShaderMaterial.new()
var _dug := PackedByteArray()
var _size := Vector2i((DigRules.COLS + EDGE * 2) * DOT, (DigRules.ROWS + EDGE * 2) * DOT)
var _picture: ImageTexture
var _dirty := true
var _pip := Node3D.new()       ## his middle
var _look := Node3D.new()
var _anim: AnimationPlayer
var _gait := ""
var _lean := 0.0
var _turn := PI / 2.0
var _rocks := {}               ## id -> Node3D
var _blobs := {}
var _pebbles := {}
var _gas := {}                 ## cell -> Array of puffs
var _crumbs := CPUParticles3D.new()
var _tap_age := 9.0
var _t := 0.0
var _voice: Array[AudioStreamPlayer] = []
var _tapper := AudioStreamPlayer.new()
var _pips := PipSounds.new()
var _told: Label
var _count: Label
var _layer := CanvasLayer.new()
var _leave: CanvasLayer


func _init(for_town: Node3D, with_folk: DivideFolk, dig: int) -> void:
	town = for_town
	folk = with_folk
	which = dig
	name = "DigGame"
	rules = DigRules.new(dig, MinigameAssist.easy())


func _ready() -> void:
	town.set("held", true)
	town.call("say", "")
	_build()
	get_viewport().disable_3d = true
	MinigameLink.start_here(get_tree(), "divide_dig", _left)
	_leave = MinigameLink.leave_button(self)
	going = true


# --- Building it ---------------------------------------------------------------------------------------------------------------------------

func _build() -> void:
	_layer.layer = 20
	add_child(_layer)
	var box := SubViewportContainer.new()
	box.stretch = true
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(box)
	_view.own_world_3d = true
	_view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA   # as the rest of the game
	box.add_child(_view)
	_view.add_child(_world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("1c1414")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("fff0dc")
	env.environment.ambient_light_energy = 0.65
	_world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_energy = 0.9
	sun.light_color = Color("fff0d2")
	_world.add_child(sun)
	_cam.fov = 26.0
	_cam.position = Vector3((DigRules.COLS - 1) / 2.0, -(DigRules.ROWS - 1) / 2.0 - 0.05, 21.6)
	_world.add_child(_cam)
	_lay_the_earth()
	_put_pip_in()
	for c: Vector2i in rules.hard:
		_slab(c)
	for r in rules.rocks:
		_rocks[r["id"]] = _rock(r["id"])
	for b in rules.blobs:
		_blobs[b["id"]] = _blob()
	for c: Vector2i in rules.pebbles:
		_pebbles[c] = _pebble(c)
	for i in 3:
		var a := AudioStreamPlayer.new()
		a.bus = GameSettings.bus("Effects")   # where the cave's echo is (CaveEcho)
		add_child(a)
		_voice.append(a)
	_tapper.bus = GameSettings.bus("Effects")
	add_child(_tapper)
	_tapper.stream = preload("res://assets/audio/rooms/knock.ogg")
	add_child(_pips)
	_count = town.call("_words", _layer, 46, Rect2(1380, 30, 500, 70))
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_told = town.call("_words", _layer, 38, Rect2(260, 930, 1400, 120))
	_say(["Dig any way you like. Follow the tapping.", "Rocks drop once you've dug under them.\nBlobs don't like what you leave behind you."][mini(which, 1)], 7.0)


func _lay_the_earth() -> void:
	_dug.resize(_size.x * _size.y)
	var plane := QuadMesh.new()
	plane.size = Vector2(26, 16)
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	ground.position = Vector3(_cam.position.x, _cam.position.y, -0.6)
	_earth.shader = preload("res://scripts/towns/dig_earth.gdshader")
	_earth.set_shader_parameter("frame", Vector4(-0.5 - EDGE, -0.5 - EDGE, DigRules.COLS + EDGE * 2, DigRules.ROWS + EDGE * 2))
	ground.material_override = _earth
	_world.add_child(ground)
	for c: Vector2i in rules.open:
		for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN]:
			if rules.open.has(c + d):
				for k in 4:
					_bore(Vector2(c) + Vector2(d) * (k / 4.0))
	for k in 14:   # the way he came in
		_bore(Vector2(rules.start) + Vector2.LEFT * k * 0.2)
	_picture = ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_L8, _dug))
	_earth.set_shader_parameter("dug", _picture)


## Takes a round bite out of the earth.
func _bore(at: Vector2, r := BORE) -> void:
	var mid := (at + Vector2.ONE * (0.5 + EDGE)) * DOT
	var far := int(ceilf(r * 2.0 * DOT))
	for y in range(maxi(0, int(mid.y) - far), mini(_size.y, int(mid.y) + far + 1)):
		for x in range(maxi(0, int(mid.x) - far), mini(_size.x, int(mid.x) + far + 1)):
			var v := int(255.0 * (1.0 - Vector2(x + 0.5, y + 0.5).distance_to(mid) / (r * 2.0 * DOT)))
			var i := y * _size.x + x
			if v > _dug[i]:
				_dug[i] = v
				_dirty = true


static func _on(at: Vector2, z := 0.0) -> Vector3:
	return Vector3(at.x, -at.y, z)


func _put_pip_in() -> void:
	_world.add_child(_pip)
	_pip.add_child(_look)
	var model := PipLive3D.MODEL.instantiate() as Node3D
	_look.add_child(model)
	_look.scale = Vector3.ONE * PIP_TALL
	var dresser := PipLive3D.new()
	dresser._dress(model)
	dresser.free()
	PipHat.dress(model)
	_anim = model.get_node("AnimationPlayer") as AnimationPlayer
	PipLoops.learn(_anim)
	_anim.play("pip_idle")
	_crumbs.emitting = false
	_crumbs.amount = 18
	_crumbs.lifetime = 0.5
	_crumbs.direction = Vector3(0, 0.6, 0.5)
	_crumbs.spread = 60.0
	_crumbs.initial_velocity_min = 1.0
	_crumbs.initial_velocity_max = 2.6
	_crumbs.gravity = Vector3(0, -9, 0)
	var bit := BoxMesh.new()
	bit.size = Vector3.ONE * 0.11
	bit.material = KitForms.paint(Color("8a6a48"), 0.014)
	_crumbs.mesh = bit
	_world.add_child(_crumbs)


func _slab(c: Vector2i) -> void:
	var stone := KitForms.paint(Color("6f6a72"), 0.035)
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 7
	mesh.rings = 4
	var turn := Vector3(c.x * 1.7, c.y * 2.3, c.x + c.y)
	KitForms.add(_world, mesh, stone, _on(Vector2(c), -0.3), turn, Vector3(1.16, 1.12, 0.9))


func _rock(seed_: int) -> Node3D:
	var n := Node3D.new()
	_world.add_child(n)
	var mesh := SphereMesh.new()
	mesh.radius = 0.43
	mesh.height = 0.84
	mesh.radial_segments = 9
	mesh.rings = 5
	KitForms.add(n, mesh, KitForms.paint(Color("c2b49a"), 0.035), Vector3.ZERO, Vector3(seed_, seed_ * 2.0, 0.4), Vector3(1.02, 0.96, 0.95))
	KitForms.ball(n, 0.13, KitForms.paint(Color("a39579"), 0.0), Vector3(0.12, 0.1, 0.33), Vector3(1, 0.8, 0.5))
	return n


func _pebble(c: Vector2i) -> Node3D:
	var n := Node3D.new()
	_world.add_child(n)
	n.position = _on(Vector2(c))
	for i in 3:
		KitForms.ball(n, 0.12, KitForms.paint([Color("e9e2d0"), Color("9fc4c9"), Color("e8b48c")][i], 0.02, 0.25), Vector3([-0.14, 0.13, 0.0][i], [-0.1, -0.09, 0.09][i], 0.1 * i), Vector3(1.1, 0.8, 1))
	return n


## A blob, and the two eyes that are all there is to see of it in the earth.
func _blob() -> Node3D:
	var n := Node3D.new()
	_world.add_child(n)
	var body := KitCreature.new()
	body.name = "Body"
	body.creature = "murk_blob"
	body.height = 0.78
	body.walking = true
	n.add_child(body)
	body.position = Vector3(0, -0.42, 0.1)
	var haze := DriftLight.glow(1.7, Color(0.62, 0.42, 0.95, 0.42), true)   # or he is black on black
	haze.position.z = -0.35
	n.add_child(haze)
	var eyes := Node3D.new()
	eyes.name = "Eyes"
	n.add_child(eyes)
	for side: float in [-1.0, 1.0]:
		KitForms.ball(eyes, 0.12, KitForms.paint(Color("f4f1d8"), 0.02, 0.5), Vector3(side * 0.15, 0.05, 0.2))
		KitForms.ball(eyes, 0.05, KitForms.paint(Color("221722"), 0.0), Vector3(side * 0.13, 0.04, 0.31))
	eyes.visible = false
	return n


# --- Playing it ----------------------------------------------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not going:
		return
	play(Input.get_vector("move_left", "move_right", "move_up", "move_down"), Input.is_action_just_pressed("fart"), delta)


func play(stick: Vector2, fart: bool, delta: float) -> void:
	rules.step(stick, fart, delta)
	for e in rules.events:
		_happened(e["what"], e["at"])
	rules.events.clear()
	show_it(delta)


func _happened(what: String, at: Vector2) -> void:
	match what:
		"tap":
			_tap_age = 0.0
			var near := rules.near()
			_tapper.volume_db = lerpf(-24.0, 2.0, near)
			_tapper.pitch_scale = lerpf(0.8, 1.25, near)
			_tapper.play()
			_earth.set_shader_parameter("ring", Vector3(at.x, at.y, 0.0))
			var far := rules.pip.distance_to(at)
			_earth.set_shader_parameter("ring_loud", 0.85 if far < HEARS else 0.0)
			_earth.set_shader_parameter("nudge_loud", 0.0 if far < HEARS else 0.75)
			_earth.set_shader_parameter("nudge", Vector2.from_angle(snappedf(rules.pip.angle_to_point(at), PI / 4.0)))
		"dug":
			_play("res://assets/audio/pip/step_dirt_%d.ogg" % randi_range(1, 4), randf_range(0.7, 0.95))
		"pebble":
			(_pebbles[Vector2i(at)] as Node3D).queue_free()
			_pebbles.erase(Vector2i(at))
			_play("res://assets/audio/pokes/ting.ogg", 1.0 + 0.08 * rules.got)
			_count.text = "%d pebble%s" % [rules.got, "" if rules.got == 1 else "s"]
		"fart":
			_pips.fart(0.7)
			Feel.rumble(&"fart", 0.55)
		"nothing":
			_play("res://assets/audio/pokes/squeak.ogg", 1.5)
		"shake":
			_play("res://assets/audio/rooms/creak.ogg", 0.7)
		"smash", "squash":
			_play("res://assets/audio/pokes/slam.ogg", 1.1)
			Feel.shake(0.25)
			_burst(at, Color("a39579") if what == "smash" else Color("5a4a66"))
		"swell":
			_play("res://assets/audio/pokes/pump.ogg", 0.8)
		"pop":
			_play("res://assets/audio/pokes/pop.ogg", 0.7)
			Feel.shake(0.15)
			_burst(at, Color("5a4a66"))
		"bonk":
			_play("res://assets/audio/pokes/boing.ogg", 0.8)
			Feel.rumble(&"hurt")
			Feel.shake(0.4)
			_burst(at, Color("ffe08a"))
		"moved":
			_play("res://assets/audio/pokes/rustle.ogg", 1.0)
			_burst(at, Color("ffe9a8"))
			_say("The tapping's moved!", 2.4)
		"found":
			going = false
			_play("res://assets/audio/stack/clear_3.ogg")
			_find()


func _play(file: String, pitch := 1.0) -> void:
	for a in _voice:
		if not a.playing:
			a.stream = load(file)
			a.pitch_scale = pitch
			a.play()
			return


func _say(text: String, secs: float) -> void:
	_told.text = text
	_told.modulate.a = 1.0
	var t := _told.create_tween()
	t.tween_interval(secs)
	t.tween_callback(func() -> void:
		if _told.text == text:
			_told.text = "")


func _burst(at: Vector2, colour: Color) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 16
	p.lifetime = 0.6
	p.spread = 180.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0, -7, 0)
	var bit := SphereMesh.new()
	bit.radius = 0.1
	bit.height = 0.2
	bit.radial_segments = 8
	bit.rings = 4
	bit.material = KitForms.paint(colour, 0.016)
	p.mesh = bit
	p.position = _on(at, 0.5)   # before it is in the world, or they come from the corner
	_world.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


## Everything where the rules say it is.
func show_it(delta: float) -> void:
	_t += delta
	_tap_age += delta
	if rules.moving:
		_bore(rules.pip)
	for r in rules.rocks:
		if r["state"] == "fall":
			_bore(r["at"])
	if _dirty:
		_dirty = false
		_picture.update(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_L8, _dug))
	_earth.set_shader_parameter("lamp", rules.pip)
	_earth.set_shader_parameter("ring", Vector3(rules.end.x, rules.end.y, _tap_age))
	_show_pip(delta)
	_show_rocks()
	_show_blobs()
	_show_gas()


func _show_pip(delta: float) -> void:
	_pip.position = _on(rules.pip, 0.1)
	var h := rules.heading
	if h.x != 0:
		_turn = PI / 2.0 * h.x
	var side := signf(_turn)
	_look.rotation.y = lerp_angle(_look.rotation.y, _turn * 0.78, minf(1.0, delta * 14.0))
	_lean = lerp_angle(_lean, -h.y * side * 1.0 if h.y != 0 else 0.0, minf(1.0, delta * 12.0))
	_pip.rotation.z = _lean if rules.dazed <= 0.0 else _lean + rules.dazed * 14.0
	_look.position = Vector3(0, -0.44, 0)
	var speed := DigRules.DIG if rules.digging else DigRules.RUN
	var gait: Array = PipLoops.gait(speed / PIP_TALL * 0.6, not rules.digging) if rules.moving else ["pip_idle", 1.0]
	if gait[0] != _gait:
		_gait = gait[0]
		_anim.play(_gait, 0.12)
	_anim.speed_scale = gait[1]
	_crumbs.emitting = rules.digging
	_crumbs.position = _on(rules.pip + Vector2(h) * 0.45, 0.3)


func _show_rocks() -> void:
	var there := {}
	for r in rules.rocks:
		there[r["id"]] = true
		var n: Node3D = _rocks[r["id"]]
		n.position = _on(r["at"], 0.05) + (Vector3(sin(_t * 60.0) * 0.05, 0, 0) if r["state"] == "shake" else Vector3.ZERO)
	for id: int in _rocks.keys():
		if not there.has(id):
			(_rocks[id] as Node3D).queue_free()
			_rocks.erase(id)


func _show_blobs() -> void:
	var there := {}
	for b in rules.blobs:
		there[b["id"]] = true
		var n: Node3D = _blobs[b["id"]]
		n.position = _on(b["at"], 0.15)
		var body := n.get_node("Body") as Node3D
		var seeps: bool = b["state"] == "seep"
		body.visible = not seeps
		(n.get_node("Eyes") as Node3D).visible = seeps
		body.rotation.y = lerp_angle(body.rotation.y, clampf((rules.pip.x - b["at"].x) * 0.8, -1.1, 1.1), 0.1)
		var bob := 1.0 + 0.06 * sin(_t * 7.0 + float(b["id"]))
		n.scale = Vector3(2.0 - bob, bob, 1.0)
		if b["state"] == "swell":
			var full: float = 1.0 - b["t"] / DigRules.SWELLS
			n.scale = Vector3.ONE * (1.0 + 0.75 * full + 0.07 * sin(_t * 45.0) * full)
	for id: int in _blobs.keys():
		if not there.has(id):
			(_blobs[id] as Node3D).queue_free()
			_blobs.erase(id)


func _show_gas() -> void:
	for c: Vector2i in rules.gas:
		if not _gas.has(c):
			var puffs: Array[Node3D] = []
			for i in 3:
				var p := DriftLight.glow(1.15, Color(GAS, 0.55), false, 1)
				_world.add_child(p)
				puffs.append(p)
			_gas[c] = puffs
		for i in 3:
			var p: Node3D = _gas[c][i]
			var a := _t * 1.3 + i * 2.1 + c.x * 1.7
			p.position = _on(Vector2(c) + Vector2(cos(a), sin(a * 1.3) * 0.5) * 0.24, 0.62)
			p.scale = Vector3.ONE * minf(1.0, rules.gas[c] * 1.4)
	for c: Vector2i in _gas.keys():
		if not rules.gas.has(c):
			for p: Node3D in _gas[c]:
				p.queue_free()
			_gas.erase(c)


# --- What he finds -------------------------------------------------------------------------------------------------------------------------

func _find() -> void:
	_anim.play("pip_idle", 0.2)
	_crumbs.emitting = false
	var thing: Node3D
	match which:
		0: thing = flask()
		1: thing = sandwich()
		_:
			var enid := KitCreature.new()
			for k: String in ["creature", "height", "hue_turn", "brightness"]:
				if DivideCave.ENID.has(k):
					enid.set(k, DivideCave.ENID[k])
			enid.action = "wave"
			enid.walking = true
			thing = Node3D.new()
			thing.add_child(enid)
			enid.scale = Vector3.ONE * 0.9
			enid.position.y = -0.42
			enid.ready.connect(func() -> void: KitOutfit.wear(enid, DivideCave.ENID["outfit"]))
	_world.add_child(thing)
	var at := Vector2(rules.end) + Vector2(0.0 if which < 2 else 0.95 * (1.0 if rules.end.x < DigRules.COLS - 2 else -1.0), 0.0)
	thing.position = _on(at, 0.7)
	if which == 2:
		_bore(at, 0.52)
		show_it(0.0)
	_burst(at, Color("ffe9a8"))
	thing.scale = Vector3.ONE * 0.05
	var t := thing.create_tween().set_parallel()
	t.tween_property(thing, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if which < 2:
		t.tween_property(thing, "position", thing.position + Vector3(0, 0.95, 0.3), 0.5)
	var close := _cam.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)   # in on the two of them
	close.tween_property(_cam, "fov", 10.0, 0.9)
	close.tween_property(_cam, "position", Vector3(clampf(rules.end.x, 3.0, 11.0), -clampf(rules.end.y, 1.0, 7.4), _cam.position.z), 0.9)
	_told.text = ""
	MinigameLink.went("great" if rules.bonks == 0 else "won", rules.got)
	await get_tree().create_timer(2.3).timeout
	if is_inside_tree():
		MinigameLink.leave()


static func flask() -> Node3D:
	var n := Node3D.new()
	KitForms.tube(n, 0.17, 0.17, 0.42, KitForms.paint(Color("b8483f"), 0.025), Vector3(0, -0.3, 0))
	KitForms.tube(n, 0.175, 0.175, 0.07, KitForms.paint(Color("f3e6c4"), 0.02), Vector3(0, -0.12, 0))
	KitForms.tube(n, 0.14, 0.12, 0.16, KitForms.paint(Color("c9ccd0"), 0.025), Vector3(0, 0.12, 0))
	n.rotation.z = -0.2
	return n


static func sandwich() -> Node3D:
	var n := Node3D.new()
	var slice := PrismMesh.new()
	slice.size = Vector3(0.72, 0.42, 0.12)
	KitForms.add(n, slice, KitForms.paint(Color("ead2a0"), 0.025), Vector3(0, 0, 0.12))
	KitForms.add(n, slice, KitForms.paint(Color("7f9a45"), 0.02), Vector3(0, 0.0, 0.02), Vector3.ZERO, Vector3(1.1, 1.08, 0.7))
	KitForms.add(n, slice, KitForms.paint(Color("ead2a0"), 0.025), Vector3(0, 0, -0.08))
	KitForms.ball(n, 0.13, KitForms.paint(Color("3a2a2a"), 0.0), Vector3(-0.3, -0.12, 0.13), Vector3(1, 1, 0.6))   # a bite
	return n


# --- The end of it -------------------------------------------------------------------------------------------------------------------------

func _left() -> void:
	var finished := rules.found
	going = false
	put_back()
	over.emit(rules.got if finished else -1)


func put_back() -> void:
	get_viewport().disable_3d = false
	_layer.visible = false
	town.set("_gait", "")
	town.set("held", false)


func _exit_tree() -> void:
	if is_instance_valid(get_viewport()):
		get_viewport().disable_3d = false
	if going:
		MinigameLink.drop()
