class_name FluidSim
extends Node
## GPU fluid (stable fluids) in SubViewports: curl, advect + vorticity + splats, divergence,
## Jacobi pressure passes, gradient subtract, dye advect. Compatibility-renderer safe (no compute).
## Each stage is one SubViewport; they update in tree order, reading the previous frame's
## finished velocity/pressure/dye through copy stages.

const SHADER_DIR := "res://scripts/fluid/"

## Just before each step: the place to queue that step's puffs, so their number doesn't follow the frame rate.
signal stepping

@export var sim_res := 128
@export var pressure_iters := 12

# The tweakable few (see FluidTweakPanel).
var dissipation := 0.6          ## dye fade per second
var viscosity := 0.02           ## velocity smoothing 0..0.5
var splat_radius := 0.045       ## size of each puff, as a fraction of the picture
var time_scale := 1.0
var palette := 0                ## 0 neon acid, 1 soft Ghibli, 2 Lowmere purple, 3 steam white
var palette_rate := 0.15        ## colour cycle speed
var neon := 1.0                 ## glowing outline strength
var bloom := 0.4
var bloom_threshold := 0.6
var vorticity := 25.0
var damping := 0.3
var aspect := 1.0
var current := Vector2.ZERO     ## constant push (texels/s per s): a river current, or gravity if pointing down
var step_rate := 0.0            ## steps a second, the same at any frame rate; 0 is one step a frame
var water_mask: Texture2D       ## optional: white where fluid may flow, black for banks and obstacles

var _vps: Array[SubViewport] = []
var _mats: Dictionary = {}
var _dye_vp: SubViewport
var _queue: Array = []
var _hue := 0.0
var _due := 0.0
var _wipe := false

func _ready() -> void:
	build()

func build() -> void:
	for c in get_children():
		c.queue_free()
	_vps.clear()
	_mats.clear()
	var s := Vector2i(sim_res, sim_res)
	var texel := Vector2(1.0 / sim_res, 1.0 / sim_res)
	var names: Array[String] = ["copy_vel", "copy_p", "copy_dye", "curl", "adv", "div"]
	var shaders: Array[String] = ["fl_copy", "fl_copy", "fl_copy", "fl_curl", "fl_advect_vel", "fl_div"]
	for i in pressure_iters:
		names.append("p%d" % i)
		shaders.append("fl_pressure")
	names.append("grad")
	shaders.append("fl_grad")
	names.append("dye")
	shaders.append("fl_dye")
	for i in names.size():
		var vp := SubViewport.new()
		vp.size = s
		vp.use_hdr_2d = true
		vp.transparent_bg = false
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var rect := ColorRect.new()
		rect.size = Vector2(s)
		var m := ShaderMaterial.new()
		m.shader = load(SHADER_DIR + shaders[i] + ".gdshader")
		m.set_shader_parameter("texel", texel)
		rect.material = m
		vp.add_child(rect)
		add_child(vp)
		_vps.append(vp)
		_mats[names[i]] = m
		if names[i] == "dye":
			_dye_vp = vp
	var tex := func(n: String) -> Texture2D:
		return _vps[names.find(n)].get_texture()
	var last_p := "p%d" % (pressure_iters - 1)
	(_mats["copy_vel"] as ShaderMaterial).set_shader_parameter("src", tex.call("grad"))
	(_mats["copy_p"] as ShaderMaterial).set_shader_parameter("src", tex.call(last_p))
	(_mats["copy_dye"] as ShaderMaterial).set_shader_parameter("src", tex.call("dye"))
	(_mats["curl"] as ShaderMaterial).set_shader_parameter("vel", tex.call("copy_vel"))
	(_mats["adv"] as ShaderMaterial).set_shader_parameter("vel", tex.call("copy_vel"))
	(_mats["adv"] as ShaderMaterial).set_shader_parameter("curl_tex", tex.call("curl"))
	(_mats["div"] as ShaderMaterial).set_shader_parameter("vel", tex.call("adv"))
	for i in pressure_iters:
		var pm := _mats["p%d" % i] as ShaderMaterial
		pm.set_shader_parameter("prs", tex.call("copy_p" if i == 0 else "p%d" % (i - 1)))
		pm.set_shader_parameter("div_tex", tex.call("div"))
	(_mats["grad"] as ShaderMaterial).set_shader_parameter("vel", tex.call("adv"))
	(_mats["grad"] as ShaderMaterial).set_shader_parameter("prs", tex.call(last_p))
	(_mats["dye"] as ShaderMaterial).set_shader_parameter("vel", tex.call("grad"))
	(_mats["dye"] as ShaderMaterial).set_shader_parameter("dye", tex.call("copy_dye"))

func get_dye_texture() -> Texture2D:
	return _dye_vp.get_texture()

func palette_color(t: float) -> Color:
	t = fposmod(t, 1.0)
	match palette:
		0:
			return Color.from_hsv(t, 0.85, 1.0)
		1:
			var cols := [Color(1.0, 0.78, 0.55), Color(0.62, 0.9, 0.78), Color(0.78, 0.7, 1.0), Color(1.0, 0.7, 0.8)]
			var f := t * cols.size()
			var i := int(f)
			return (cols[i % cols.size()] as Color).lerp(cols[(i + 1) % cols.size()], f - i)
		2:
			return Color.from_hsv(0.74 + 0.1 * sin(t * TAU), 0.55, 0.9)
		_:
			var g := 0.8 + 0.2 * sin(t * TAU)
			return Color(g, g, g * 1.04)

## Queue a puff: position in 0..1 picture coordinates, force in texels/s, optional colour.
func splat(pos: Vector2, force: Vector2, color: Color = Color(-1, 0, 0), amount := 0.6, radius := -1.0) -> void:
	if _queue.size() >= 8:
		return
	var c := color
	if c.r < 0.0:
		c = palette_color(_hue)
	_queue.append({"pos": pos, "force": force, "color": c * amount, "radius": radius if radius > 0.0 else splat_radius})

## A fart-style burst: a spray of puffs from one point along a direction.
func burst(pos: Vector2, dir: Vector2, strength := 120.0, puffs := 4) -> void:
	for i in puffs:
		var d := dir.rotated(randf_range(-0.5, 0.5)) * strength * randf_range(0.7, 1.3) * (sim_res / 128.0)
		splat(pos + dir * 0.01 * i, d, Color(-1, 0, 0), 0.5)

## Forgets the old flow and dye at the next step, so one sim can be used again and again. Building a sim takes tens of
## milliseconds (a viewport per stage), so make it once, while a scene loads.
func clear() -> void:
	_wipe = true
	_queue.clear()


## Asleep, nothing is drawn and it costs nothing; the last picture stays.
func set_asleep(on: bool) -> void:
	set_process(not on)
	_due = 0.0
	for vp in _vps:
		vp.render_target_update_mode = SubViewport.UPDATE_DISABLED if on or step_rate > 0.0 else SubViewport.UPDATE_ALWAYS


func _process(delta: float) -> void:
	_hue += delta * palette_rate
	if step_rate > 0.0:
		_due += delta * step_rate
		if _due < 0.9:   # a little early is fine: a 30 fps game must not miss every other step of 30 a second
			return
		_due = clampf(_due - 1.0, -0.1, 1.0)
		for vp in _vps:
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	stepping.emit()
	for n: String in ["copy_vel", "copy_p", "copy_dye"]:
		(_mats[n] as ShaderMaterial).set_shader_parameter("keep", 0.0 if _wipe else 1.0)
	_wipe = false
	var dt := 1.0 / 60.0 * time_scale
	var adv := _mats["adv"] as ShaderMaterial
	var dye := _mats["dye"] as ShaderMaterial
	var n := _queue.size()
	var pr := PackedVector4Array()
	var fr := PackedVector4Array()
	var co := PackedVector4Array()
	for i in 8:
		if i < n:
			var q: Dictionary = _queue[i]
			var p: Vector2 = q["pos"]
			var f: Vector2 = q["force"]
			var c: Color = q["color"]
			var rad: float = q["radius"]
			pr.append(Vector4(p.x, p.y, rad * rad, 0.0))
			fr.append(Vector4(f.x, f.y, 0.0, 0.0))
			co.append(Vector4(c.r, c.g, c.b, 0.0))
		else:
			pr.append(Vector4())
			fr.append(Vector4())
			co.append(Vector4())
	adv.set_shader_parameter("n_splats", n)
	adv.set_shader_parameter("splat_pos_r", pr)
	adv.set_shader_parameter("splat_force", fr)
	dye.set_shader_parameter("n_splats", n)
	dye.set_shader_parameter("splat_pos_r", pr)
	dye.set_shader_parameter("splat_color", co)
	_queue.clear()
	adv.set_shader_parameter("dt", dt)
	adv.set_shader_parameter("damping", damping)
	adv.set_shader_parameter("viscosity", viscosity)
	adv.set_shader_parameter("vorticity", vorticity)
	adv.set_shader_parameter("aspect", aspect)
	adv.set_shader_parameter("current", current)
	adv.set_shader_parameter("use_mask", water_mask != null)
	dye.set_shader_parameter("use_mask", water_mask != null)
	if water_mask != null:
		adv.set_shader_parameter("water_mask", water_mask)
		dye.set_shader_parameter("water_mask", water_mask)
	dye.set_shader_parameter("dt", dt)
	dye.set_shader_parameter("dt_decay", 1.0 / 60.0)
	dye.set_shader_parameter("dissipation", dissipation)
	dye.set_shader_parameter("aspect", aspect)
