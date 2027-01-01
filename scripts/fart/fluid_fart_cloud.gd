class_name FluidFartCloud
extends Node3D
## Pip's fart in a 3D district: a swirling FluidSim cloud on a quad that faces the camera. It stays where it was let go,
## so Pip walks out of it. The district makes one as it loads and uses it for every fart: building the sim and its
## shaders at the moment of the fart froze the game for about 90 ms (LPR-22). Between farts it sleeps and costs nothing.
## The debug menu ("Fluid fart cloud") goes back to the old green ball. Recipe: docs/recipes/fluid-sim.md.

static var enabled := true
const FELT := &"feels_farts"    ## group: whoever has `fart_felt(at, size)` is told of each one let go in the open (TownGrass)

const SIM_RES := 96
const PRESSURE_ITERS := 8
const STEP_RATE := 30.0         ## sim steps a second: the pace the user judged it at (his game is capped at 30)
const SIZE := 4.6               ## metres, the quad the cloud lives on
const SOURCE := Vector2(0.5, 0.62)  ## where on the quad the jet starts (y down)
const SOURCE_HEIGHT := 0.55     ## metres above Pip's feet
const JET_TIME := 0.7
const LIFE := 3.6
const FADE_TIME := 1.0
const HANG_FADE := 1.8          ## how fast a hanging one's dye goes, so that it keeps its curls and doesn't fill up
const WARM_FRAMES := 8          ## drawn unseen this long as the district loads, so every shader is ready
const GREENS: Array[Color] = [Color(0.45, 0.85, 0.15), Color(0.75, 0.9, 0.2), Color(0.2, 0.65, 0.3)]
const PURPLES: Array[Color] = [Color(0.42, 0.08, 0.68), Color(0.62, 0.2, 0.82), Color(0.2, 0.04, 0.45)]   ## the murk's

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
var _hanging := false   ## it stays, turning on itself, until drawn in or dropped
var _turn := 0.0
var _drawing: Tween
var bends_light := true   ## set before it enters the tree. The old game's towns leave it out
var _ripple: FartRipple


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
	if bends_light:
		_ripple = FartRipple.new()
		add_child(_ripple)


## Lets one go behind Pip, who stands at `pip` facing `fwd`. A second one takes over from the first.
func let_go(pip: Vector3, fwd: Vector3, size := 1.0) -> void:
	_pour(pip, fwd, size)
	if _ripple != null:
		_ripple.set_off(pip - fwd * 0.6 + Vector3.UP * 0.7, size, pip)
	get_tree().call_group(FELT, &"fart_felt", pip, size)


func _pour(pip: Vector3, fwd: Vector3, size: float) -> void:
	_stop_hanging()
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
	_pour(at, -way, size)
	if _ripple != null and size > 0.5:   # not the little ones of a tune
		_ripple.set_off(at, size)
	var cam := get_viewport().get_camera_3d()
	var across := cam.global_basis.x.dot(way)
	var up := cam.global_basis.y.dot(way)
	_source = Vector2(0.5, 0.5) - Vector2(across, -up).limit_length(1.0) * 0.2   # it starts at the side it comes from, with room to roll
	_from = at
	_quad.visible = false   # until the last one's picture is wiped, two steps from now
	_steps = 0
	position = at - (cam.global_basis.x * (_source.x - 0.5) - cam.global_basis.y * (_source.y - 0.5)) * SIZE * size + cam.global_basis.z * nearer


## The murk knocked out of somebody: a purple cloud of the same stuff that hangs at `at`, turning on itself, for as long
## as it is wanted. Move it by `position`.
func hang(at: Vector3, size: float, dyes: Array[Color] = PURPLES) -> void:
	_stop_hanging()
	_end_warm_up()
	_hanging = true
	_sim.dissipation = HANG_FADE
	_dyes = dyes
	_source = Vector2(0.5, 0.5)
	_from = at
	_big = size
	_mat.set_shader_parameter("big", size)
	_mat.set_shader_parameter("rim_tint", Vector3(0.45, 0.15, 0.5))
	_mat.set_shader_parameter("fade", 1.0)
	position = at
	scale = Vector3.ONE
	_age = 0.0
	_quad.visible = true
	_sim.clear()
	_sim.set_asleep(false)


## Back to where it came from, shrinking, and gone when it gets there.
func draw_in(to: Vector3, seconds: float) -> Tween:
	_drawing = create_tween().set_parallel()
	_drawing.tween_property(self, "position", to, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_drawing.tween_property(self, "scale", Vector3.ONE * 0.12, seconds).set_ease(Tween.EASE_IN)
	_drawing.chain().tween_callback(drop)
	return _drawing


## Gone at once. Harmless on one that isn't hanging.
func drop() -> void:
	if _hanging:
		_stop_hanging()
		_rest()


func hanging() -> bool:
	return _hanging


func _stop_hanging() -> void:
	if _drawing != null:
		_drawing.kill()
		_drawing = null
	if not _hanging:
		return
	_hanging = false
	_sim.dissipation = 0.3
	_sim.splat_radius = 0.065
	_dyes = GREENS
	_source = SOURCE
	_from = Vector3.INF
	scale = Vector3.ONE
	_mat.set_shader_parameter("rim_tint", Vector3(0.35, 0.45, 0.15))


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
	if _age == INF or _hanging:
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
	if _hanging:   # three puffs going round the middle, a little inwards, so it stays one body
		_turn += 0.19
		for i in 3:   # three curls going round the middle, with clear gaps between them
			var out := Vector2.from_angle(_turn + i * TAU / 3.0)
			_sim.splat(_source + out * (0.09 + 0.03 * sin(_turn * 2.3 + i)), (out.orthogonal() + out * 0.25 * sin(_turn * 3.1)) * 190.0, _dyes[i], 0.2, 0.038)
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
