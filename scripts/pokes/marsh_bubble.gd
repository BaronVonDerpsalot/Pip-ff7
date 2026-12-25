class_name MarshBubble
extends MarshBin
## A bubble in the mud by the lily pad pool, in the Prologue (THE-334). It swells when Pip comes near and goes off like a fart when
## he pokes it, and it answers his. It gives nothing. Only in the 3D marsh: MarshView3D stands it there. Words: lines/pokes.txt.

const POKED := "poke_bubble"
const TALKS := 3
const AFTERS := 2
const GROWS := 0.5       ## of itself, a second
const NOISE_PITCH := 0.72

var _size := 0.4
var _mud: Node3D
var _bubble: Node3D
var _label: Label3D
var _noise := AudioStreamPlayer.new()
var _t := 0.0


func _ready() -> void:
	name = "MarshBubble"
	file = Poke.FILE
	_noise.bus = GameSettings.bus("Effects")
	add_child(_noise)
	screen.pip.farted.connect(_answer)


## What stands for it in 3D: a patch of mud with a bubble in the middle.
func shape() -> Node3D:
	_mud = Node3D.new()
	var patch := CylinderMesh.new()
	patch.top_radius = 0.85
	patch.bottom_radius = 0.95
	patch.height = 0.03
	patch.radial_segments = 28
	_part(patch, Color("6b4426"), 0.7, _mud).position.y = 0.015
	_bubble = Node3D.new()
	_mud.add_child(_bubble)
	var dome := SphereMesh.new()
	dome.radius = 0.5
	dome.height = 1.0
	_part(dome, Color("b07a45"), 0.45, _bubble)
	var glint := SphereMesh.new()
	glint.radius = 0.08
	glint.height = 0.16
	_part(glint, Color("f3e6d0"), 0.2, _bubble).position = Vector3(-0.18, 0.33, 0.3)
	_label = Label3D.new()
	_label.text = "Mud bubble (poke)"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 64
	_label.outline_size = 16
	_label.pixel_size = 0.004
	_label.render_priority = 12
	_label.outline_render_priority = 11
	_label.position.y = 1.35
	_label.modulate = Color(1.0, 0.95, 0.75)
	_label.outline_modulate = Color(0.1, 0.08, 0.05)
	_mud.add_child(_label)
	return _mud


func _part(mesh: Mesh, colour: Color, rough: float, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = colour
	m.roughness = rough
	m.emission_enabled = true   # the sun is behind everything here
	m.emission = colour * 0.45
	mi.material_override = m
	parent.add_child(mi)
	return mi


func _process(delta: float) -> void:
	_t += delta
	var want := 1.0 if _distance() < NEAR else 0.55
	_size = move_toward(_size, want, delta * GROWS)
	if _bubble != null:
		var wobble := sin(_t * 3.1) * 0.05
		_bubble.scale = Vector3(1.0 - wobble, 1.0 + wobble, 1.0 - wobble) * maxf(_size, 0.01)
		_label.visible = in_reach()


func search() -> void:
	var n := int(GameState.get_flag(POKED, 0)) + 1
	GameState.set_flag(POKED, n)
	_busy = true
	screen.pip.talking = true
	screen.pip.face_point(position)
	var conv := "bubble_%d" % n if n <= TALKS else "bubble_after_%d" % ((n - TALKS - 1) % AFTERS + 1)
	var window := DialogueBox.open(get_tree(), conv, false, file)
	if window != null:
		var heard := func(i: int) -> void:
			if window.text_at(i).begins_with("(PFFF"):
				_pop()
		window.line_shown.connect(heard)
		heard.call(0)
		await window.finished
	screen.pip.talking = false
	_busy = false


func _pop() -> void:
	_size = 0.0
	_noise.stream = PipSounds.fart_stream()
	_noise.pitch_scale = NOISE_PITCH
	_noise.play()


## One of his own goes unanswered nowhere in this marsh.
func _answer(_at: Vector2) -> void:
	if _distance() > NEAR * 1.5:
		return
	await get_tree().create_timer(1.3).timeout
	if is_inside_tree() and not _busy:
		_pop()
