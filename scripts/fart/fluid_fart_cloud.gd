class_name FluidFartCloud
extends Node3D
## Pip's fart in a 3D district: a swirling FluidSim cloud on a quad that faces the camera. It stays where it was let go,
## so Pip walks out of it. The district makes one as it loads and uses it for every fart: building the sim and its
## shaders at the moment of the fart froze the game for about 90 ms (LPR-22). Between farts it sleeps and costs nothing.
## The debug menu ("Fluid fart cloud") goes back to the old green ball. Recipe: docs/recipes/fluid-sim.md.

static var enabled := true

const SIM_RES := 96
const PRESSURE_ITERS := 8
const STEP_RATE := 30.0         ## sim steps a second: the pace the user judged it at (his game is capped at 30)
const SIZE := 4.6               ## metres, the quad the cloud lives on
const SOURCE := Vector2(0.5, 0.62)  ## where on the quad the jet starts (y down)
const SOURCE_HEIGHT := 0.55     ## metres above Pip's feet
const JET_TIME := 0.7
const LIFE := 3.6
const FADE_TIME := 1.0
const WARM_FRAMES := 8          ## drawn unseen this long as the district loads, so every shader is ready
const GREENS: Array[Color] = [Color(0.45, 0.85, 0.15), Color(0.75, 0.9, 0.2), Color(0.2, 0.65, 0.3)]

var _sim := FluidSim.new()
var _mat := ShaderMaterial.new()
var _quad := MeshInstance3D.new()
var _back := Vector3.BACK
var _age := INF       # seconds since it was let go; INF between farts
var _warm := WARM_FRAMES
var _big := 1.0       ## beside the everyday fart


func _ready() -> void:
	_sim.sim_res = SIM_RES
	_sim.pressure_iters = PRESSURE_ITERS
	_sim.dissipation = 0.3
	_sim.viscosity = 0.02
	_sim.splat_radius = 0.065
	_sim.vorticity = 30.0
	_sim.damping = 0.7
	add_child(_sim)
	_mat.shader = preload("res://scripts/fart/fluid_fart_shader.gdshader")
	_mat.set_shader_parameter("dye", _sim.get_dye_texture())
	_mat.set_shader_parameter("texel", Vector2.ONE / SIM_RES)
	_mat.set_shader_parameter("fade", 0.0)
	_mat.render_priority = 1
	var mesh := QuadMesh.new()
	mesh.size = Vector2(SIZE, SIZE)
	_quad.mesh = mesh
	_quad.material_override = _mat
	_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_quad.extra_cull_margin = 100.0   # while it warms up it must be drawn wherever the camera looks
	add_child(_quad)
	_sim.stepping.connect(_on_step)


## Lets one go behind Pip, who stands at `pip` facing `fwd`. A second one takes over from the first.
func let_go(pip: Vector3, fwd: Vector3, size := 1.0) -> void:
	_end_warm_up()
	_big = size
	_mat.set_shader_parameter("big", size)
	_back = -fwd
	position = pip - fwd * 0.45 + Vector3(0, SOURCE_HEIGHT + (SOURCE.y - 0.5) * SIZE * size, 0)
	_age = 0.0
	_quad.visible = true
	_sim.clear()
	_sim.set_asleep(false)
	_show_age()


func _end_warm_up() -> void:
	_warm = 0
	_quad.extra_cull_margin = 0.0
	_sim.step_rate = STEP_RATE


func _process(delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			_end_warm_up()
			_rest()
		return
	if _age == INF:
		return
	_age += delta
	if _age >= LIFE:
		_rest()
		return
	_show_age()


func _rest() -> void:
	_age = INF
	_quad.visible = false
	_sim.set_asleep(true)


## The whole quad swells as it goes, so the cloud keeps billowing after the jet stops.
func _show_age() -> void:
	scale = Vector3.ONE * lerpf(0.85, 1.45, ease(_age / LIFE, 0.4))
	_mat.set_shader_parameter("fade", clampf((LIFE - _age) / FADE_TIME, 0.0, 1.0))


## Three small puffs a step, fanned along "behind Pip" as the camera sees it, with a little lift. The sideways shove
## flips every few steps, which is what rolls the jet up into curls.
func _on_step() -> void:
	if _warm > 0:
		_sim.splat(SOURCE, Vector2.ZERO, GREENS[0], 0.1)
		return
	if _age >= JET_TIME:
		return
	var cam := get_viewport().get_camera_3d()
	var dir := Vector2.ZERO
	if cam != null:
		var from := position - Vector3(0, (SOURCE.y - 0.5) * SIZE * _big, 0)
		dir = (cam.unproject_position(from + _back) - cam.unproject_position(from)).normalized()
	dir = (dir + Vector2(0, -0.35)).normalized()   # texture y is down, so this lifts it
	var side := dir.orthogonal() * (1.0 if int(_age * 14.0) % 2 == 0 else -1.0)
	for i in 3:
		var d := (dir + side * randf_range(0.0, 0.9)).normalized()
		_sim.splat(SOURCE + side * randf_range(0.0, 0.04), d * randf_range(200.0, 520.0), GREENS.pick_random(), 0.3)
