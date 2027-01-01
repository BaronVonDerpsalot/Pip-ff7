class_name BeachHome
extends CanvasLayer
## Mrs Burridge's front room, under the beach (docs/plans/strand-story.md): a small world of its own, as TadBedtime is. Add it, await `visit`, free it.

const WALL := Color("d7b98a")
const BEAM := Color("7d5a3c")
const RUG := Color("b4553f")
const CREAM := Color("f0e2c0")
const PIP_AT := Vector3(-0.72, 0.0, 0.12)
const HER_AT := Vector3(0.95, 0.0, -0.15)

var folk: StrandFolk
## How much of the room she has made ready for him: 1 the footstool, 2 a hook his height, 3 and the key to her front door.
var ready_for_him := 0
var pip := Node3D.new()
var her: KitCreature
var firefly := Firefly3D.new()
var _sub := SubViewport.new()
var _cam := Camera3D.new()
var _rest: PipRester
var _was_off := false
var _flames: Array[MeshInstance3D] = []
var _hand: Node3D
var _jar: Node3D
var _her_key := Node3D.new()            ## on the footstool, for as long as it takes him to put it on
var _sock := Node3D.new()               ## on the little hook, with his pebbles in
var _t := 0.0


func _init(with_folk: StrandFolk) -> void:
	folk = with_folk
	name = "BeachHome"
	layer = 40


func _ready() -> void:
	_was_off = get_viewport().disable_3d
	get_viewport().disable_3d = true
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	_sub.own_world_3d = true
	_sub.handle_input_locally = false
	_sub.msaa_3d = get_viewport().msaa_3d
	_sub.screen_space_aa = get_viewport().screen_space_aa
	holder.add_child(_sub)
	_room()
	_cam.fov = 40.0
	_sub.add_child(_cam)
	_cam.make_current()
	her = TownFolk.body_for(StrandFolk.BURRIDGE)
	her.action = "idle"
	her.scale = Vector3.ONE * TownCrowd.SCALE
	her.position = HER_AT
	her.rotation.y = -0.75
	_sub.add_child(her)
	TownFolk.dress(her, StrandFolk.BURRIDGE)
	_sub.add_child(pip)
	pip.scale = Vector3.ONE * KartPip.SIZE
	pip.position = Vector3(-1.5, 0, 0.75)
	pip.rotation.y = 1.2
	var model := PipLive3D.MODEL.instantiate() as Node3D
	pip.add_child(model)
	model.position.y = -0.12
	var dresser := PipLive3D.new()
	dresser._dress(model)
	dresser.free()
	PipHat.dress(model)
	var anim := model.get_node("AnimationPlayer") as AnimationPlayer
	PipFace.wake(model)
	_rest = PipRester.give(model)
	anim.play("pip_idle")
	_sub.add_child(firefly)
	firefly.stay = true
	firefly.jump_to(pip.position + Vector3(-0.35, 1.45, 0.1))
	firefly.settle()
	_his_things()
	wide()


func _exit_tree() -> void:
	get_viewport().disable_3d = _was_off


func _process(delta: float) -> void:
	_t += delta
	firefly.fly_to(Vector3(1.2, 1.5, -0.6) if pip.position.x > 2.0 else pip.position + Vector3(-0.5, 1.45, 0.05), delta, 3.0)
	for i in _flames.size():
		_flames[i].scale = Vector3(1, 1.0 + 0.25 * sin(_t * (7.0 + i * 2.3) + i), 1)
	_hand.rotation.z = -floorf(_t) * TAU / 60.0


func wide() -> void:
	_cam.look_at_from_position(Vector3(-0.1, 1.75, 4.9), Vector3(0.0, 0.85, -0.5))


func _on_her() -> void:
	_cam.look_at_from_position(Vector3(-0.9, 1.35, 2.6), HER_AT + Vector3(-0.1, 0.72, 0))


func _on_him() -> void:
	_cam.look_at_from_position(Vector3(0.9, 1.3, 2.7), pip.position + Vector3(0.1, 0.72, 0))


func _on_stool() -> void:
	_cam.look_at_from_position(Vector3(0.95, 1.55, 3.2), PIP_AT + Vector3(0.35, 0.35, 0.3))


func _on_hooks() -> void:
	_cam.look_at_from_position(Vector3(0.1, 1.3, 2.7), Vector3(2.65, 0.62, 0.0))


## Sits Pip down in the chair nobody has sat in.
func sit(at_once := false) -> void:
	pip.position = PIP_AT
	pip.rotation.y = 0.75
	_rest.pose.seat = 0.5 / KartPip.SIZE
	if at_once:
		_rest.pose.perch = 1.0
	else:
		create_tween().tween_property(_rest.pose, "perch", 1.0, 0.4)


## Stands him by the little hook.
func _by_the_hook() -> void:
	create_tween().tween_property(_rest.pose, "perch", 0.0, 0.2)
	pip.position = Vector3(2.62, 0.0, 0.02)
	pip.rotation.y = -0.45


## One call on her: what she says, and who is looked at while they do.
func visit(talk: String) -> void:
	if talk != "st_burridge":
		sit(true)
	_jar.visible = talk == "st_burridge_2" or folk.heard.has("st_burridge_2")
	var said := DialogueBox.load_conversation(talk, folk.file_of(talk))
	await folk.play(talk, func(i: int, text: String) -> void:
		var who := String(said[i]["speaker"]) if i < said.size() else ""
		if text.contains("sits down in the other one"):
			sit()
		elif text.contains("puts both feet on it"):
			create_tween().tween_property(pip, "position", PIP_AT + Basis(Vector3.UP, 0.75) * Vector3(0, 0, 0.34), 0.3)
		elif text.contains("stands next to it"):
			_by_the_hook()
		elif text.contains("puts something down"):
			_her_key.visible = true
		elif text.contains("clock ticks") and talk == "st_burridge_key":
			_her_key.visible = false
			folk.quest.give_key()
		if text.contains("footstool") or text.contains("both feet") or text.contains("puts something down") or text.contains("clock ticks") and talk == "st_burridge_key":
			_on_stool()
		elif text.contains("hooks on the wall") or text.contains("stands next to it") or text.contains("There's a sock"):
			_sock.visible = text.contains("There's a sock") or _sock.visible
			_on_hooks()
		elif i == 0 and talk != "st_burridge_key" or who == "" or who == "Firefly":
			wide()
		elif who == "Pip":
			_on_him()
		else:
			_on_her())


# --- The room ---------------------------------------------------------------------------------------------------------------------------

func _put(mesh: Mesh, colour: Color, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = BeachThings.shade(colour)
	mi.position = at
	mi.rotation = turn
	_sub.add_child(mi)
	return mi


func _box(dims: Vector3, colour: Color, at: Vector3, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = dims
	return _put(b, colour, at, turn)


func _drum(r: float, tall: float, colour: Color, at: Vector3, turn := Vector3.ZERO, r2 := -1.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = r if r2 < 0.0 else r2
	c.height = tall
	c.radial_segments = 20
	c.rings = 1
	return _put(c, colour, at, turn)


func _room() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2e2118")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f3d3a4")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	_sub.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 28, 0)
	sun.light_color = Color("ffdca6")
	sun.light_energy = 0.55
	_sub.add_child(sun)
	# floor, walls and the boards that hold the beach up
	_box(Vector3(6.4, 0.1, 5.6), Color("a97f55"), Vector3(0, -0.05, 0.4))
	_box(Vector3(6.4, 3.0, 0.1), WALL, Vector3(0, 1.5, -2.0))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.1, 3.0, 5.6), WALL.darkened(0.06), Vector3(side * 3.1, 1.5, 0.4))
		_box(Vector3(0.16, 2.9, 0.16), BEAM, Vector3(side * 2.95, 1.45, -1.9))
	for x: float in [-2.0, -0.7, 0.7, 2.0]:
		_box(Vector3(0.16, 0.16, 5.4), BEAM, Vector3(x, 2.62, 0.4))
	_box(Vector3(6.4, 0.1, 5.6), Color("c9a874"), Vector3(0, 2.76, 0.4))
	_drum(1.35, 0.03, RUG, Vector3(0.1, 0.02, 0.2))
	_drum(1.05, 0.035, CREAM, Vector3(0.1, 0.02, 0.2))
	_drum(0.85, 0.04, RUG, Vector3(0.1, 0.02, 0.2))
	# the fire
	_box(Vector3(1.7, 1.25, 0.4), Color("9a8f80"), Vector3(0, 0.62, -1.8))
	_box(Vector3(1.9, 0.12, 0.55), BEAM, Vector3(0, 1.3, -1.76))
	_box(Vector3(1.0, 0.85, 0.06), Color("2a1c16"), Vector3(0, 0.45, -1.58))
	for i in 4:
		var tongue := SphereMesh.new()
		tongue.radius = 0.11 + 0.03 * (i % 2)
		tongue.height = 0.42 + 0.1 * (i % 3)
		tongue.radial_segments = 10
		tongue.rings = 6
		var f := _put(tongue, CREAM, Vector3(-0.24 + i * 0.16, 0.26, -1.5))
		f.material_override = BeachThings.glow(Color("ff9a3c") if i % 2 == 0 else Color("ffd36b"))
		_flames.append(f)
	_drum(0.05, 0.8, BEAM, Vector3(0, 0.07, -1.45), Vector3(0, 0, PI * 0.5))
	# the clock, the jar of gherkins and a shell on the shelf over it
	_drum(0.27, 0.08, BEAM, Vector3(0, 1.95, -1.9), Vector3(PI * 0.5, 0, 0))
	_drum(0.22, 0.1, CREAM, Vector3(0, 1.95, -1.88), Vector3(PI * 0.5, 0, 0))
	_box(Vector3(0.1, 0.025, 0.02), Color("4a2c22"), Vector3(0.04, 1.95, -1.81))
	_hand = Node3D.new()
	_hand.position = Vector3(0, 1.95, -1.80)
	_sub.add_child(_hand)
	var tick := BoxMesh.new()
	tick.size = Vector3(0.02, 0.17, 0.02)
	var hand := MeshInstance3D.new()
	hand.mesh = tick
	hand.material_override = BeachThings.shade(Color("4a2c22"))
	hand.position.y = 0.07
	_hand.add_child(hand)
	_jar = Node3D.new()
	_sub.add_child(_jar)
	_jar.position = Vector3(0.62, 1.36, -1.72)
	for bit: Array in [[0.13, 0.3, Color("a8c98a"), 0.15], [0.14, 0.05, Color("c8553d"), 0.32]]:
		var c := CylinderMesh.new()
		c.bottom_radius = bit[0]
		c.top_radius = bit[0]
		c.height = bit[1]
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = BeachThings.shade(bit[2])
		mi.position.y = bit[3]
		_jar.add_child(mi)
	_drum(0.14, 0.18, Color("f1c3a5"), Vector3(-0.6, 1.45, -1.74), Vector3(0, 0, 0.5), 0.02)
	# two chairs: hers is worn, the other one has never been sat in
	_chair(Vector3(-0.72, 0, 0.02), 0.75, Color("7fa37c"))
	_chair(Vector3(1.75, 0, -0.55), -0.75, Color("8f6a58"))
	# a round window, with sand behind it
	_drum(0.42, 0.08, BEAM, Vector3(-1.95, 1.6, -1.93), Vector3(PI * 0.5, 0, 0))
	_drum(0.34, 0.1, Color("dcb878"), Vector3(-1.95, 1.6, -1.92), Vector3(PI * 0.5, 0, 0))
	_box(Vector3(0.7, 0.04, 0.04), BEAM, Vector3(-1.95, 1.6, -1.85))
	_box(Vector3(0.04, 0.7, 0.04), BEAM, Vector3(-1.95, 1.6, -1.85))
	# a dresser with plates, and the way up
	_box(Vector3(1.1, 0.9, 0.45), BEAM, Vector3(1.95, 0.45, -1.72))
	_box(Vector3(1.1, 0.07, 0.3), BEAM, Vector3(1.95, 1.5, -1.8))
	for i in 3:
		_drum(0.16, 0.03, [CREAM, Color("8fb7bd"), CREAM][i], Vector3(1.6 + i * 0.35, 1.7, -1.86), Vector3(PI * 0.5 - 0.15, 0, 0))
	for i in 5:
		_box(Vector3(0.07, 0.07, 0.62), BEAM, Vector3(-2.9, 0.35 + i * 0.5, 0.2))


## What she has put out since he started calling, one thing for each tide he comes back after.
func _his_things() -> void:
	if ready_for_him >= 1:
		var at := PIP_AT + Basis(Vector3.UP, 0.75) * Vector3(0, 0, 0.56)
		_drum(0.25, 0.12, Color("c9783f"), at + Vector3(0, 0.34, 0))
		_drum(0.26, 0.03, CREAM, at + Vector3(0, 0.34, 0))
		for i in 3:
			var leg := Vector3(0.16, 0, 0).rotated(Vector3.UP, i * TAU / 3.0)
			_drum(0.03, 0.3, BEAM, at + leg + Vector3(0, 0.15, 0))
	if ready_for_him >= 2:
		# on the right-hand wall: hers, with her coat on it, and one as high as he is
		for peg: Array in [[-0.75, 1.8], [0.45, 1.05]]:
			_box(Vector3(0.05, 0.26, 0.26), BEAM, Vector3(3.03, peg[1], peg[0]))
			_drum(0.04, 0.22, Color("e0b64a"), Vector3(2.92, peg[1], peg[0]), Vector3(0, 0, PI * 0.5))
		_drum(0.32, 1.0, Color("56708a"), Vector3(2.86, 1.32, -0.75), Vector3.ZERO, 0.1)
	_sub.add_child(_sock)
	_sock.position = Vector3(2.84, 1.0, 0.45)
	_sock.visible = false
	_part(_sock, _ball(0.1, 0.34), Color("c8553d"), Vector3(0, -0.16, 0))
	_part(_sock, _ball(0.12, 0.2), Color("f0e2c0"), Vector3(-0.05, -0.33, 0.04))
	_sub.add_child(_her_key)
	_her_key.position = PIP_AT + Basis(Vector3.UP, 0.75) * Vector3(0, 0, 0.56) + Vector3(0, 0.43, 0)
	_her_key.rotation = Vector3(-PI * 0.5, 0.6, 0)
	_her_key.visible = false
	var key := PipWear.model_of("burridge_key")
	_her_key.add_child(key)
	key.scale = Vector3.ONE * 0.3
	key.position = Vector3(0, -0.6, -0.27)


func _ball(r: float, tall: float) -> Mesh:
	var b := SphereMesh.new()
	b.radius = r
	b.height = tall
	b.radial_segments = 12
	b.rings = 6
	return b


func _part(on: Node3D, mesh: Mesh, colour: Color, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = BeachThings.shade(colour)
	mi.position = at
	on.add_child(mi)


func _chair(at: Vector3, turn: float, colour: Color) -> void:
	var b := Basis(Vector3.UP, turn)
	_box(Vector3(0.82, 0.42, 0.72), colour, at + Vector3(0, 0.25, 0), Vector3(0, turn, 0))
	_box(Vector3(0.82, 1.0, 0.2), colour.darkened(0.08), at + b * Vector3(0, 0.75, -0.40), Vector3(-0.12, turn, 0))
	for side: float in [-1.0, 1.0]:
		_box(Vector3(0.18, 0.62, 0.72), colour.darkened(0.04), at + b * Vector3(side * 0.47, 0.33, 0), Vector3(0, turn, 0))
