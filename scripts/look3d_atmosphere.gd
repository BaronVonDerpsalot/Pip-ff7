class_name Look3DAtmosphere
extends Node
## The 3D look's atmosphere, picked from godotshaders (THE-193, docs/research/godotshaders-shortlist.md): anime sky,
## toon-like water, distance gradient fog, a paper overlay and (off by default) drifting cloud shade.
## Add it as a child of any 3D scene that has a WorldEnvironment and a Camera3D (scenes/market_square_3d_atmos.tscn
## does so for Market Square). It reads the scene's own light presets (sky and fog colours) every frame, so time of
## day keeps working, and touches nothing else in the scene's scripts. Each part can be switched off here.
## Cmdline for probes: --clouds turns cloud shade on, --no-sky / --no-water / --no-fog / --no-paper turn parts off.

## The fog quad draws at render priority 100 (it reads the screen copy and paints it over everything drawn before it).
## Anything that must stay visible through the haze, like Label3D text and door beams, draws after it at this priority.
## The haze redraws the picture from a copy taken before anything see-through is drawn, so it has to come first: after them, it
## wiped out the lake, lamp halos, light pools and glows (THE-240). They draw over it, unhazed; big water should be opaque.
const FOG_PRIORITY := -100
const OVERLAY_PRIORITY := 110
## What the time of day may set on the sky, by its shader's names.
const SKY_LIGHT: Array[String] = ["back_color_top", "back_color_bottom", "cloud_color_bright", "cloud_color_dark", "hor_color_mix", "hor_color_add"]

@export var anime_sky := true:
	set(v):
		anime_sky = v
		_apply_part("sky")
@export var toon_water := true:
	set(v):
		toon_water = v
		_apply_part("water")
@export var gradient_fog := true:
	set(v):
		gradient_fog = v
		_apply_part("fog")
@export var paper_overlay := true:
	set(v):
		paper_overlay = v
		_apply_part("paper")
@export var cloud_shadows := false:
	set(v):
		cloud_shadows = v
		_apply_part("cloud")
## 1.0 is the dialled-back look the user picked; 0 turns the grain off, 2 is the first, stronger test.
@export_range(0.0, 2.0, 0.05) var paper_strength := 1.0:
	set(v):
		paper_strength = v
		if _paper_mat != null:
			_paper_mat.set_shader_parameter("grain", 0.05 * v)
			_paper_mat.set_shader_parameter("fibre", 0.03 * v)
			_paper_mat.set_shader_parameter("vignette", 0.18 * v)
@export var fog_far := 160.0
## Tidesend's sea ends short of the horizon, where the sky's blue showed as a line.
var pale_below := false
@export var fog_amount := 0.55
## 0 to 1: how far the haze is kept off the sky, for a night with stars (town_dusk.gd).
var clear_sky := 0.0:
	set(v):
		clear_sky = v
		if _fog_mat != null:
			_fog_mat.set_shader_parameter("clear_sky", v)

var _env: Environment
var _resting := false
var _on := {}   # which parts are dressed right now
var _orig_sky: Sky
var _orig_dome: Material      # what the sky was painted with
static var _noises := {}      # shared, so that the next place along has its clouds at once
var _orig_bg := Environment.BG_SKY
var _orig_fog := true
var _water_meshes: Array[MeshInstance3D] = []
var _fog_quad: MeshInstance3D
var _paper_layer: CanvasLayer
var _cloud_node: MeshInstance3D
var _paper_mat: ShaderMaterial
var _cam: Camera3D
var _proc_sky: ProceduralSkyMaterial
var _sky_mat: ShaderMaterial
var _grad: Gradient
var _fog_mat: ShaderMaterial
var _last_fog := Color.TRANSPARENT
var _last_top := Color.TRANSPARENT
var _last_hor := Color.TRANSPARENT


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--clouds"):
		cloud_shadows = true
	if args.has("--no-sky"):
		anime_sky = false
	if args.has("--no-water"):
		toon_water = false
	if args.has("--no-fog"):
		gradient_fog = false
	if args.has("--no-paper"):
		paper_overlay = false
	# The scene's own _ready runs after ours (children first), so dress it once it has built itself.
	_dress.call_deferred()


## Dresses or undresses one part so the debug menu's switches work live, and so removing the node puts the scene back as it was.
func _apply_part(part: String) -> void:
	if _env == null:
		return
	var want: bool = {"sky": anime_sky, "water": toon_water, "fog": gradient_fog, "paper": paper_overlay, "cloud": cloud_shadows}[part]
	var have: bool = _on.get(part, false)
	if want == have:
		return
	_on[part] = want
	match part:
		"sky":
			_dress_sky() if want else _undress_sky()
		"water":
			_dress_water(get_parent()) if want else _undress_water()
		"fog":
			_dress_fog() if want else _undress_fog()
		"paper":
			_dress_paper() if want else _undress_paper()
		"cloud":
			_dress_cloud_shadows() if want else _undress_cloud()


func _exit_tree() -> void:
	if _env == null:
		return
	for part: String in ["sky", "water", "fog", "paper", "cloud"]:
		if _on.get(part, false):
			_on[part] = false
			match part:
				"sky":
					_undress_sky()
				"water":
					_undress_water()
				"fog":
					_undress_fog()
				"paper":
					_undress_paper()
				"cloud":
					_undress_cloud()
	if get_tree() != null and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


## Makes one of the noises it will want, for a place built next door: Godot works the first picture of each out on the spot, 15 ms apiece, and
## all four fell in the frame in which Pip walked in. False when there are no more.
static func warm_one() -> bool:
	for want: Array in [[0.02, false], [0.02, true], [0.03, true], [0.03, false]]:
		if not _noises.has([want[0], want[1], 256]):
			_noise(want[0], want[1])
			return true
	return false


static func _noise(freq: float, normal := false, size := 256) -> NoiseTexture2D:
	var key := [freq, normal, size]
	if _noises.has(key):
		return _noises[key]
	var n := FastNoiseLite.new()
	n.frequency = freq
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.noise = n
	t.seamless = true
	t.width = size
	t.height = size
	t.as_normal_map = normal
	_noises[key] = t
	return t


## Out of sight while its place stands next door to the one Pip is in (grey_town.gd, _tuck): the haze covers the whole picture, whoever's camera
## it hangs on.
func rest(on: bool) -> void:
	_resting = on
	for n: Node in [_fog_quad, _paper_layer]:
		if is_instance_valid(n):
			n.set("visible", not on)


func _dress() -> void:
	var host := get_parent()
	var we := host.find_children("*", "WorldEnvironment", true, false)
	_cam = _first(host.find_children("*", "Camera3D", true, false)) as Camera3D
	if we.is_empty() or _cam == null:
		push_warning("Look3DAtmosphere: needs a WorldEnvironment and a Camera3D in the parent scene")
		return
	var holder := we[0] as WorldEnvironment
	_env = holder.environment if holder.environment != null else holder.get_meta("kept") as Environment   # one next door has put its own by
	_orig_sky = _env.sky
	_orig_dome = _env.sky.sky_material if _env.sky != null else null
	_orig_bg = _env.background_mode
	_orig_fog = _env.fog_enabled
	for part: String in ["sky", "water", "fog", "paper", "cloud"]:
		_apply_part(part)
	_lift_labels(host)
	get_tree().node_added.connect(_on_node_added)
	set_process(true)


## Label3D text (names, barks, door labels, signs) is transparent and drawn before the fog quad, which then painted over it.
## Give every Label3D, present and future, a render priority after the fog.
func _lift_labels(host: Node) -> void:
	for n in host.find_children("*", "Label3D", true, false):
		_lift(n as Label3D)


func _on_node_added(n: Node) -> void:
	if n is Label3D:
		_lift(n as Label3D)


func _lift(l: Label3D) -> void:
	if not gradient_fog:
		return
	l.render_priority = OVERLAY_PRIORITY
	l.outline_render_priority = OVERLAY_PRIORITY - 1


func _first(a: Array) -> Node:
	return a[0] if not a.is_empty() else null


# --- Anime sky --------------------------------------------------------------------------------------------------

func _dress_sky() -> void:
	if _env.sky != null and _env.sky.sky_material is ProceduralSkyMaterial:
		_proc_sky = _env.sky.sky_material
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://scripts/look3d_sky_anime.gdshader")
	_sky_mat.set_shader_parameter("cloud_hor_tex", _noise(0.02))
	_sky_mat.set_shader_parameter("sun_size", 0.012)
	_sky_mat.set_shader_parameter("pale_below", pale_below)
	_sky_mat.set_shader_parameter("sun_glow_size", 0.25)
	if _orig_dome is ShaderMaterial:   # an evening that had fallen before this was dressed (town_dusk.gd)
		for k in SKY_LIGHT:
			var was: Variant = (_orig_dome as ShaderMaterial).get_shader_parameter(k)
			if was != null:
				_sky_mat.set_shader_parameter(k, was)
	if _env.sky == null:
		_env.sky = Sky.new()
	_env.sky.sky_material = _sky_mat
	_env.background_mode = Environment.BG_SKY
	# The clouds move, so Godot would redraw the sky's whole reflection map every frame (about 1 ms on a GTX 1050).
	# Spread that over several frames instead.
	_env.sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL


func _undress_sky() -> void:
	if _env == null:
		return
	_env.sky = _orig_sky
	if _orig_sky != null:
		_orig_sky.sky_material = _orig_dome
	_env.background_mode = _orig_bg
	_sky_mat = null


func _sync_sky() -> void:
	if _sky_mat == null or _proc_sky == null:
		return
	var top := _proc_sky.sky_top_color
	var hor := _proc_sky.sky_horizon_color
	if top == _last_top and hor == _last_hor:
		return
	_last_top = top
	_last_hor = hor
	_sky_mat.set_shader_parameter("back_color_top", top)
	_sky_mat.set_shader_parameter("back_color_bottom", hor)
	_sky_mat.set_shader_parameter("cloud_color_dark", Color.WHITE.lerp(hor, 0.45).lerp(top, 0.1))
	_sky_mat.set_shader_parameter("cloud_color_bright", Color.WHITE.lerp(hor, 0.12))
	_sky_mat.set_shader_parameter("sun_color", hor.lightened(0.6))
	_sky_mat.set_shader_parameter("sun_glow_color", Color(hor.r, hor.g, hor.b, 0.2))


# --- Toon water -------------------------------------------------------------------------------------------------

func _dress_water(host: Node) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://scripts/look3d_water_toon.gdshader")
	mat.set_shader_parameter("norRand1", _noise(0.02, true))
	mat.set_shader_parameter("norRand2", _noise(0.03, true))
	mat.set_shader_parameter("edgeNoise", _noise(0.03))
	mat.set_shader_parameter("baseCol", Color(0.36, 0.74, 0.78, 1.0))
	mat.set_shader_parameter("deepCol", Color(0.10, 0.34, 0.50, 1.0))
	mat.set_shader_parameter("fresnelColor", Color(0.85, 0.97, 1.0, 1.0))
	mat.set_shader_parameter("edgeColor", Color(1.0, 1.0, 1.0, 1.0))
	mat.set_shader_parameter("edgeThreshold", 0.35)
	mat.set_shader_parameter("distScaler", 0.6)
	mat.set_shader_parameter("noiseScaler", 0.08)
	mat.set_shader_parameter("waveSpeedScaler", 0.15)
	mat.set_shader_parameter("alpha", 0.8)
	mat.set_shader_parameter("windRippleDegScaler", 0.1)
	# Market Square's water is the fountain's two discs (thin cylinders on the axis); other scenes can add
	# their own water by putting MeshInstance3Ds in the group "toon_water".
	for n in host.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var cm := mi.mesh as CylinderMesh
		var wet := mi.is_in_group("toon_water")
		if cm != null and cm.height < 0.25 and mi.global_position.y > 0.4 and Vector2(mi.global_position.x, mi.global_position.z).length() < 0.05:
			wet = true
		if wet:
			mi.material_override = mat
			_water_meshes.append(mi)


func _undress_water() -> void:
	for mi in _water_meshes:
		if is_instance_valid(mi):
			mi.material_override = null
	_water_meshes.clear()


# --- Distance gradient fog --------------------------------------------------------------------------------------

func _dress_fog() -> void:
	_env.fog_enabled = false  # this replaces the built-in fog; both together would double up
	_grad = Gradient.new()
	_grad.colors = PackedColorArray([Color(1, 1, 1, 0), Color(0.78, 0.86, 0.94, 1)])
	var gt := GradientTexture1D.new()
	gt.gradient = _grad
	_fog_mat = ShaderMaterial.new()
	_fog_mat.shader = load("res://scripts/look3d_fog_gradient.gdshader")
	_fog_mat.set_shader_parameter("gradient", gt)
	_fog_mat.set_shader_parameter("fog_amount", fog_amount)
	_fog_mat.set_shader_parameter("clear_sky", clear_sky)
	_fog_mat.set_shader_parameter("fog_near", 8.0)
	_fog_mat.set_shader_parameter("fog_far", fog_far)
	_fog_mat.render_priority = FOG_PRIORITY
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var qi := MeshInstance3D.new()
	qi.name = "GradientFog"
	qi.mesh = q
	qi.material_override = _fog_mat
	qi.extra_cull_margin = 16384.0
	qi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	qi.position = Vector3(0, 0, -1)
	qi.visible = not _resting
	_cam.add_child(qi)
	_fog_quad = qi


func _undress_fog() -> void:
	if is_instance_valid(_fog_quad):
		_fog_quad.queue_free()
	_fog_quad = null
	_grad = null
	_fog_mat = null
	if _env != null:
		_env.fog_enabled = _orig_fog


func _sync_fog() -> void:
	if _grad == null or _env == null:
		return
	var f := _env.fog_light_color
	if f == _last_fog:
		return
	_last_fog = f
	_grad.colors = PackedColorArray([Color(f.r, f.g, f.b, 0.0), Color(f.r, f.g, f.b, 1.0)])


# --- Paper overlay ----------------------------------------------------------------------------------------------

func _dress_paper() -> void:
	var cl := CanvasLayer.new()
	cl.name = "PaperOverlay"
	cl.layer = 5
	var cr := ColorRect.new()
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/look3d_paper_overlay.gdshader")
	m.set_shader_parameter("grain", 0.05 * paper_strength)
	m.set_shader_parameter("fibre", 0.03 * paper_strength)
	m.set_shader_parameter("vignette", 0.18 * paper_strength)
	cr.material = m
	_paper_mat = m
	cl.add_child(cr)
	cl.visible = not _resting
	add_child(cl)
	_paper_layer = cl


func _undress_paper() -> void:
	if is_instance_valid(_paper_layer):
		_paper_layer.queue_free()
	_paper_layer = null
	_paper_mat = null


# --- Cloud shade (off by default) -------------------------------------------------------------------------------

func _dress_cloud_shadows() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/look3d_cloud_shadow.gdshader")
	m.set_shader_parameter("noise", _noise(0.02))
	var p := PlaneMesh.new()
	p.size = Vector2(160, 160)
	var mi := MeshInstance3D.new()
	mi.name = "CloudShade"
	mi.mesh = p
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, 0.04, 0)
	add_child(mi)
	_cloud_node = mi


func _undress_cloud() -> void:
	if is_instance_valid(_cloud_node):
		_cloud_node.queue_free()
	_cloud_node = null


func _process(_delta: float) -> void:
	_sync_sky()
	_sync_fog()
