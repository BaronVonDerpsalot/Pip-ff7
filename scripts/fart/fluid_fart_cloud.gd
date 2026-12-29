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
var _from := Vector3.INF   ## where a fight's one comes out, or INF: below the middle, as in the town
var _age := INF       # seconds since it was let go; INF between farts
var _warm := WARM_FRAMES
var _big := 1.0       ## beside the everyday fart
var _source := SOURCE
var _steps := 0
var _lift := 0.35     ## how much of a rise the jet has
var _jet := JET_TIME
var _dyes: Array[Color] = GREENS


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


## One let go in a fight: from `at`, along `way`, in colours of its own. It stands facing the camera, a little in front of `at`'s
## own depth if `nearer` says so (metres), so it rolls over whoever it hits and not behind them. `floor_y` is how high the ground is.
func let_fly(at: Vector3, way: Vector3, size: float, dyes: Array[Color], jet := JET_TIME, nearer := 0.0, floor_y := -1000.0) -> void:
	_mat.set_shader_parameter("floor_y", floor_y)
	_dyes = dyes
	_jet = jet
	_lift = 0.0
	let_go(at, -way, size)
	var cam := get_viewport().get_camera_3d()
	var across := cam.global_basis.x.dot(way)
	var up := cam.global_basis.y.dot(way)
	_source = Vector2(0.5, 0.5) - Vector2(across, -up).limit_length(1.0) * 0.2   # it starts at the side it comes from, with room to roll
	_from = at
	_quad.visible = false   # until the last one's picture is wiped, two steps from now
	_steps = 0
	position = at - (cam.global_basis.x * (_source.x - 0.5) - cam.global_basis.y * (_source.y - 0.5)) * SIZE * size + cam.global_basis.z * nearer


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
	_steps += 1
	if _steps == 2:
		_quad.visible = true
	if _age >= _jet:
		return
	var cam := get_viewport().get_camera_3d()
	var dir := Vector2.ZERO
	if cam != null:
		var from := position - Vector3(0, (SOURCE.y - 0.5) * SIZE * _big, 0) if _from == Vector3.INF else _from
		dir = (cam.unproject_position(from + _back) - cam.unproject_position(from)).normalized()
	dir = (dir + Vector2(0, -_lift)).normalized()   # texture y is down, so this lifts it
	var side := dir.orthogonal() * (1.0 if int(_age * 14.0) % 2 == 0 else -1.0)
	for i in 3:
		var d := (dir + side * randf_range(0.0, 0.9)).normalized()
		_sim.splat(_source + side * randf_range(0.0, 0.04), d * randf_range(200.0, 520.0), _dyes.pick_random(), 0.3)
