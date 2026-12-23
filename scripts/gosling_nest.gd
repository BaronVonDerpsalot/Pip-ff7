class_name GoslingNest
extends Node3D
## The nest the goslings come out of (Goslings, THE-308): five eggs that tap when Pip is near. Once they have hatched and he has
## been gone a while their mother is sitting there, fresh from her bath, and will have them back if he asks. Placed by "nest" in
## NewModels.EXTRAS. Words: lines/goslings.txt.

const ID := "gosling_nest"
const FILE := "res://lines/goslings.txt"
const RIM := 0.52
const TAPS_FROM := 9.0           ## metres
const AWAY := 32.0               ## metres he must have gone before she is back
const CRACK := preload("res://assets/devlog/audio/sfx_crack.ogg")

var _host: Node3D
var _eggs: Array[Node3D] = []
var _hatched: Array[Node3D] = []
var _mother: Node3D
var _t := 0.0
var _noise := AudioStreamPlayer3D.new()


static func attach(host: Node3D, at: Vector3, yaw: float) -> GoslingNest:
	var n := GoslingNest.new()
	n.name = "GoslingNest"
	n._host = host
	n.position = at
	n.rotation.y = yaw
	host.add_child(n)
	return n


func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var straws: Array[Material] = [_host._mat(0, Color("d8b25c")), _host._mat(0, Color("c1974a")), _host._mat(0, Color("e6c878"))]
	var ring := TorusMesh.new()
	ring.inner_radius = RIM - 0.17
	ring.outer_radius = RIM + 0.15
	ring.rings = 20
	ring.ring_segments = 8
	_host._shape(ring, straws[1], Vector3(0.0, 0.1, 0.0), 0.0, self)
	for i in 46:   # straws every way but tidy
		var a := TAU * i / 46.0
		var straw := CylinderMesh.new()
		straw.top_radius = 0.014
		straw.bottom_radius = 0.02
		straw.height = rng.randf_range(0.3, 0.55)
		straw.radial_segments = 4
		straw.rings = 0
		var mi: MeshInstance3D = _host._shape(straw, straws[i % 3], Vector3(cos(a), 0.0, sin(a)) * RIM + Vector3(0.0, rng.randf_range(0.08, 0.24), 0.0), 0.0, self, false)
		mi.rotation = Vector3(PI / 2.0 + rng.randf_range(-0.35, 0.35), -a + rng.randf_range(-0.5, 0.5), 0.0)
	_noise.unit_size = 5.0
	_noise.bus = GameSettings.bus("Effects")
	add_child(_noise)
	if Goslings.state() == 0:
		var shell: Material = _host._mat(0, Color("f4ead2"))
		for i in Goslings.ALL:
			var egg := SphereMesh.new()
			egg.radius = 0.12 if i < Goslings.ALL - 1 else 0.095
			egg.height = egg.radius * 2.7
			egg.radial_segments = 16
			egg.rings = 8
			var at := _place(i)
			_eggs.append(_host._shape(egg, shell, at + Vector3(0.0, 0.2, 0.0), 0.0, self, true, 0.02))
	else:
		_sit.call_deferred()


## Where egg or gosling `i` is in the nest.
func _place(i: int) -> Vector3:
	return Vector3.ZERO if i == Goslings.ALL - 1 else Vector3(cos(TAU * i / 4.0 + 0.6), 0.0, sin(TAU * i / 4.0 + 0.6)) * 0.22


func _sit() -> void:
	if _mother != null:
		return
	_mother = _host._creature(Goslings.MODEL, Vector3.ZERO, 0.0, 0.85, null, Color(1.25, 1.2, 1.15), 0.01)
	var rise := _mother.position.y
	_mother.reparent(self)
	if _mother.has_meta("blob"):
		(_mother.get_meta("blob") as Node).queue_free()
	_mother.transform = Transform3D(Basis.from_scale(_mother.scale), Vector3(0.0, rise - 0.12, 0.0))


func prompt() -> String:
	return "Goose" if _mother != null else ("Nest" if Goslings.state() == 0 else "Empty nest")


func conversation() -> String:
	if _mother != null:
		var meet := GagMeets.take("goose")
		if meet != "":
			return meet
	match Goslings.state():
		0:
			return "goslings_hatch"
		1:
			if _mother == null:
				return ""
			var met: bool = GameState.get_flag("goslings_mother_met") == true
			GameState.set_flag("goslings_mother_met")
			return "goslings_mother_again" if met else "goslings_mother"
	var n := int(GameState.get_flag("goslings_after", 0))
	GameState.set_flag("goslings_after", n + 1)
	return "goslings_after_%d" % (n % 2 + 1)


func talk(box_top: bool) -> void:
	var conv := conversation()
	if conv == "":
		return
	var pip: Node3D = _host.pip_node()
	var way := ((pip.global_position - global_position) * Vector3(1, 0, 1)).normalized()
	var mid := global_position.lerp(pip.global_position, 0.4)
	var view := BinDweller.clear_view(_host, mid, way)
	_host.set("cam_scene", {"at": mid + Vector3(0.0, 0.4, 0.0), "yaw": view.x, "pitch": deg_to_rad(24.0), "dist": view.y})
	var box := DialogueBox.open(get_tree(), conv, box_top, GagMeets.file_of(conv, FILE))
	if box != null:
		box.line_shown.connect(func(i: int) -> void: _on_line(box.text_at(i), box.speaker_at(i)))
		await box.finished
	if not _hatched.is_empty():
		GameState.set_flag(Goslings.FLAG, 1)
		_host.goslings.gather(_hatched)
		_hatched = []
	_host.set("cam_scene", {})


func _on_line(text: String, speaker: String) -> void:
	if text.contains("Crack"):
		_hatch()
	elif text.contains("Four of them go"):
		GameState.set_flag(Goslings.FLAG, 2)
		_host.goslings.send_home(global_position + Vector3(0.0, 0.25, 0.0))
	elif speaker == "Goslings":
		for i in _hatched.size():
			_hop(_hatched[i], i * 0.05)
			_host.goslings.peep(_hatched[i].global_position)


func _hatch() -> void:
	for i in _eggs.size():
		await get_tree().create_timer(0.16).timeout
		if not is_inside_tree():
			return
		_noise.stream = CRACK
		_noise.pitch_scale = 1.3 + i * 0.12
		_noise.play()
		_eggs[i].hide()
		var at := global_transform * _place(i)
		var body := Goslings.make(_host, i, Vector2(at.x, at.z))
		body.position.y += 0.1
		var pip: Node3D = _host.pip_node()
		body.rotation.y = atan2(pip.position.x - at.x, pip.position.z - at.z)
		_hatched.append(body)
		_hop(body, 0.0)
	_eggs.clear()


func _hop(body: Node3D, wait: float) -> void:
	var low: float = body.get_meta("floor", body.position.y)
	body.set_meta("floor", low)
	var tween := body.create_tween()
	tween.tween_interval(maxf(wait, 0.001))
	tween.tween_method(func(k: float) -> void: body.position.y = low + sin(k * PI) * 0.2, 0.0, 1.0, 0.26)


func _process(delta: float) -> void:
	var pip: Node3D = _host.pip_node()
	if pip == null:
		return
	var d := pip.global_position.distance_to(global_position)
	_t += delta
	if d < TAPS_FROM:
		for i in _eggs.size():   # they take turns to knock
			var knock := maxf(0.0, sin(_t * 1.9 - i * 1.25)) ** 6
			_eggs[i].rotation = Vector3(sin(_t * 34.0) * 0.16 * knock, 0.0, cos(_t * 29.0) * 0.2 * knock)
	if _mother == null and Goslings.state() > 0 and _hatched.is_empty() and d > AWAY:
		_sit()
	if is_instance_valid(_mother) and d < 12.0:
		var to := pip.global_position - global_position
		_mother.rotation.y = lerp_angle(_mother.rotation.y, atan2(to.x, to.z) - global_rotation.y, minf(delta * 3.0, 1.0))
