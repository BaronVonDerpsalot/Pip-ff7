class_name FluidFartCloud
extends Node
## A trial: Pip's fart in a 3D district comes out as a swirling FluidSim cloud instead of the green ball.
## Switched on from the debug menu ("Fluid fart cloud"), off by default. While it is on, one of these sits under the
## district; it watches the district's `farts_let`, so district_3d.gd needs no change. The sim only exists while a
## cloud is on screen, so it costs nothing the rest of the time. Recipe: docs/recipes/fluid-sim.md.

static var enabled := false

const NODE_NAME := "FluidFartCloud"
const RELEASE := 8.0 / 24.0     ## seconds into the fart clip when the puff comes out (district_3d.gd FART_RELEASE)
const SIM_RES := 96
const PRESSURE_ITERS := 8
const SIZE := 4.6               ## metres, the quad the cloud lives on
const SOURCE := Vector2(0.5, 0.62)  ## where on the quad the jet starts (y down)
const SOURCE_HEIGHT := 0.55     ## metres above Pip's feet
const JET_TIME := 0.7
const LIFE := 3.6
const FADE_TIME := 1.0
const GREENS: Array[Color] = [Color(0.45, 0.85, 0.15), Color(0.75, 0.9, 0.2), Color(0.2, 0.65, 0.3)]

var _seen := 0
var _cloud: Node3D


## The debug menu's toggle. The node is added again after every scene change while the trial is on.
static func set_enabled(tree: SceneTree, on: bool) -> void:
	enabled = on
	if not on:
		return
	var again := _attach.bind(tree)
	if not tree.scene_changed.is_connected(again):
		tree.scene_changed.connect(again)
	_attach(tree)


static func _attach(tree: SceneTree) -> void:
	var scene := tree.current_scene
	if enabled and scene != null and scene.get("farts_let") != null and not scene.has_node(NODE_NAME):
		var node := FluidFartCloud.new()
		node.name = NODE_NAME
		scene.add_child(node)


func _ready() -> void:
	var host := get_parent()
	_seen = int(host.get("farts_let"))
	host.child_entered_tree.connect(_hide_ball)


## The district's own green ball (district_3d.gd `_fart_puff`) is hidden while the trial is on.
func _hide_ball(n: Node) -> void:
	var mi := n as MeshInstance3D
	if enabled and mi != null and mi.mesh is SphereMesh and is_equal_approx((mi.mesh as SphereMesh).radius, 0.35):
		mi.visible = false


func _process(_delta: float) -> void:
	var count := int(get_parent().get("farts_let"))
	if count == _seen:
		return
	_seen = count
	if enabled:
		_let_one()


func _let_one() -> void:
	await get_tree().create_timer(RELEASE).timeout
	var pip := get_parent().get("_pip") as Node3D
	if pip == null:
		return
	if is_instance_valid(_cloud):
		_cloud.queue_free()
	var fwd := Vector3(sin(pip.rotation.y), 0.0, cos(pip.rotation.y))
	var at := pip.position - fwd * 0.45 + Vector3(0, SOURCE_HEIGHT, 0)
	_cloud = Puff.new(at, -fwd)
	add_child(_cloud)


## One cloud: its own sim and quad, gone after LIFE seconds. It stays where it was let go, so Pip walks out of it.
class Puff:
	extends Node3D

	var _sim := FluidSim.new()
	var _mat := ShaderMaterial.new()
	var _back: Vector3
	var _age := 0.0

	func _init(at: Vector3, back: Vector3) -> void:
		position = at + Vector3(0, (SOURCE.y - 0.5) * SIZE, 0)
		_back = back

	func _ready() -> void:
		_sim.sim_res = SIM_RES
		_sim.pressure_iters = PRESSURE_ITERS
		_sim.dissipation = 0.3
		_sim.viscosity = 0.02
		_sim.splat_radius = 0.065
		_sim.vorticity = 30.0
		_sim.damping = 0.7
		add_child(_sim)
		_mat.shader = load("res://scripts/fart/fluid_fart_shader.gdshader")
		_mat.set_shader_parameter("dye", _sim.get_dye_texture())
		_mat.set_shader_parameter("texel", Vector2.ONE / SIM_RES)
		_mat.render_priority = 1
		var quad := QuadMesh.new()
		quad.size = Vector2(SIZE, SIZE)
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

	func _process(delta: float) -> void:
		_age += delta
		if _age >= LIFE:
			queue_free()
			return
		# the whole quad swells as it goes, so the cloud keeps billowing after the jet stops
		scale = Vector3.ONE * lerpf(0.85, 1.45, ease(_age / LIFE, 0.4))
		_mat.set_shader_parameter("fade", clampf((LIFE - _age) / FADE_TIME, 0.0, 1.0))
		if _age < JET_TIME:
			_jet()

	## Three small puffs a frame, fanned along "behind Pip" as the camera sees it, with a little lift. The sideways shove
	## flips every few frames, which is what rolls the jet up into curls.
	func _jet() -> void:
		var cam := get_viewport().get_camera_3d()
		var dir := Vector2.ZERO
		if cam != null:
			var from := position - Vector3(0, (SOURCE.y - 0.5) * SIZE, 0)
			dir = (cam.unproject_position(from + _back) - cam.unproject_position(from)).normalized()
		dir = (dir + Vector2(0, -0.35)).normalized()   # texture y is down, so this lifts it
		var side := dir.orthogonal() * (1.0 if int(_age * 14.0) % 2 == 0 else -1.0)
		for i in 3:
			var d := (dir + side * randf_range(0.0, 0.9)).normalized()
			_sim.splat(SOURCE + side * randf_range(0.0, 0.04), d * randf_range(200.0, 520.0), GREENS.pick_random(), 0.3)
