extends Control
## Pond Square pool test: the fountain pool is an animated layer driven by the fluid sim.
## Jets landing make foam, a wader (or your mouse) leaves a wake, a current slider pushes the water.
## The pool outline comes from the painting's own blue pixels, so the island, bridge and banks stay painted.

const PIC := Vector2(1344, 768)
const CENTRE := Vector2(672, 384)    ## ground-plane centre of the sim, in picture pixels
const HALF_GROUND := 330.0           ## half the sim's width, in ground pixels
const SQUASH := 0.74                 ## ground y to screen y (the painting's viewing angle)
const MOUTH := Vector2(672, 352)
const LAND_R := 118.0                ## where the jets land, ground pixels
const JET_FRAME := Vector2(256, 288)
const JET_ORIGIN := Vector2(121, 176)

var sim: FluidSim
var stage: Control
var water: ColorRect
var jet: Sprite2D
var painting: Image
var foam_amount := 0.22
var foam_push := 25.0
var wake_size := 0.067     ## at detail size 1
var detail := 0.6          ## the size of waves, foam and arcs, 1 = as first built (felt huge)
var wader_on := true
var _t := 0.0
var _emit := 0.0
var _panel: VBoxContainer
var _shot := ""

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var tex := load("res://assets/screens/pond_test/pond_square.jpg") as Texture2D
	painting = tex.get_image()
	stage = Control.new()
	stage.size = PIC
	add_child(stage)
	sim = FluidSim.new()
	sim.sim_res = 192
	sim.pressure_iters = 14
	sim.palette = 3
	sim.palette_rate = 0.0
	sim.dissipation = 1.5
	sim.viscosity = 0.05
	sim.damping = 0.5
	sim.splat_radius = 0.02
	sim.time_scale = 0.2      # calm by default; the slider goes down to 0.02
	sim.vorticity = 12.0
	sim.water_mask = _make_mask(sim.sim_res)
	add_child(sim)
	water = ColorRect.new()
	water.size = PIC
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/fluid/fl_pool_display.gdshader")
	m.set_shader_parameter("paint", tex)
	m.set_shader_parameter("texel", Vector2.ONE / sim.sim_res)
	water.material = m
	stage.add_child(water)
	jet = Sprite2D.new()
	jet.texture = load("res://assets/screens/pond_test/jet_sheet.png")
	jet.hframes = 8
	jet.vframes = 6
	jet.centered = false
	jet.position = MOUTH - JET_ORIGIN
	stage.add_child(jet)
	_build_panel()
	resized.connect(_fit)
	_fit()
	await get_tree().process_frame
	m.set_shader_parameter("dye", sim.get_dye_texture())
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
			_auto_shots()

func _fit() -> void:
	var s := minf(size.x / PIC.x, size.y / PIC.y)
	stage.scale = Vector2(s, s)
	stage.position = (size - PIC * s) * 0.5

## Fluid may flow only where the painting is pool-blue (everything else is bank, island or bridge).
func _make_mask(n: int) -> ImageTexture:
	var img := Image.create(n, n, false, Image.FORMAT_L8)
	for y in n:
		for x in n:
			var g := (Vector2((x + 0.5) / n, (y + 0.5) / n) - Vector2(0.5, 0.5)) * 2.0 * HALF_GROUND
			var sp := Vector2(CENTRE.x + g.x, CENTRE.y + g.y * SQUASH)
			var v := 0.0
			if sp.x >= 380.0 and sp.x <= 930.0 and sp.y >= 270.0 and sp.y <= 580.0:
				var c := painting.get_pixelv(Vector2i(sp))
				if c.b - c.r > 0.19 and c.g - c.r > 0.08:
					v = 1.0
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)

func _ground_to_uv(g: Vector2) -> Vector2:
	return Vector2(0.5, 0.5) + g / (2.0 * HALF_GROUND)

func _stage_to_ground(p: Vector2) -> Vector2:
	return Vector2(p.x - CENTRE.x, (p.y - CENTRE.y) / SQUASH)

func _process(delta: float) -> void:
	_t += delta
	jet.frame = int(Time.get_ticks_msec() / 1000.0 * 24.0) % 48
	sim.aspect = 1.0
	var k := sim.sim_res / 128.0
	# foam where the jets land. Density per sim second stays the same at any speed: spawn in
	# proportion to the speed.
	var rate := clampf(sim.time_scale / 0.3, 0.05, 3.0)
	_emit += 3.0 * rate
	while _emit >= 1.0:
		_emit -= 1.0
		var a := randf() * TAU
		var r := LAND_R * randf_range(0.85, 1.15)
		var dir := Vector2(cos(a), sin(a))
		sim.splat(_ground_to_uv(dir * r), (dir * foam_push + dir.orthogonal() * foam_push * 0.4) * k,
				Color(1, 1, 1), foam_amount, 0.05 * detail)
	if wader_on:
		var ang := _t * 0.45
		var pos := Vector2(cos(ang), sin(ang)) * 215.0
		var tangent := Vector2(-sin(ang), cos(ang))
		sim.splat(_ground_to_uv(pos), tangent * 20.0 * k, Color(1, 1, 1), 0.3 * minf(rate, 1.0), wake_size * detail)
	var m := water.material as ShaderMaterial
	m.set_shader_parameter("texel", Vector2.ONE / sim.sim_res)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var local := stage.get_local_mouse_position()
		var rel := (e as InputEventMouseMotion).relative / stage.scale.x
		sim.splat(_ground_to_uv(_stage_to_ground(local)), Vector2(rel.x, rel.y / SQUASH) * 1.0 * (sim.sim_res / 128.0),
				Color(1, 1, 1), 0.4, wake_size * detail)
	elif e is InputEventKey and e.pressed:
		if e.keycode == KEY_W:
			wader_on = not wader_on
		elif e.keycode == KEY_S:
			var mm := water.material as ShaderMaterial
			mm.set_shader_parameter("streaks_on", not bool(mm.get_shader_parameter("streaks_on")))
		elif e.keycode == KEY_TAB:
			_panel.get_parent().visible = not _panel.get_parent().visible

func _slider(label: String, lo: float, hi: float, step: float, value: float, setter: Callable) -> void:
	var h := HBoxContainer.new()
	var l := Label.new(); l.text = label; l.custom_minimum_size = Vector2(120, 0)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = step; s.value = value
	s.custom_minimum_size = Vector2(170, 0)
	var v := Label.new(); v.text = "%.2f" % value; v.custom_minimum_size = Vector2(46, 0)
	s.value_changed.connect(func(x: float) -> void:
		setter.call(x); v.text = "%.2f" % x)
	h.add_child(l); h.add_child(s); h.add_child(v)
	_panel.add_child(h)

func _build_panel() -> void:
	var cl := CanvasLayer.new(); add_child(cl)
	var pc := PanelContainer.new(); pc.position = Vector2(10, 10); cl.add_child(pc)
	_panel = VBoxContainer.new(); pc.add_child(_panel)
	var t := Label.new(); t.text = "Pool water (drag = wake, W = wader, Tab hides)"; _panel.add_child(t)
	_slider("Pool detail size", 0.3, 1.5, 0.02, detail, func(x: float) -> void:
		detail = x
		(water.material as ShaderMaterial).set_shader_parameter("feat_scale", x))
	_slider("Water opacity", 0.0, 1.0, 0.02, 0.75, func(x: float) -> void:
		(water.material as ShaderMaterial).set_shader_parameter("water_opacity", x))
	_slider("Landing foam", 0.0, 1.5, 0.02, foam_amount, func(x: float) -> void: foam_amount = x)
	_slider("Foam push", 0.0, 250.0, 2.0, foam_push, func(x: float) -> void: foam_push = x)
	_slider("Current X", -60.0, 60.0, 1.0, 0.0, func(x: float) -> void: sim.current.x = x)
	_slider("Current Y", -60.0, 60.0, 1.0, 0.0, func(x: float) -> void: sim.current.y = x)
	_slider("Viscosity", 0.0, 0.5, 0.005, sim.viscosity, func(x: float) -> void: sim.viscosity = x)
	_slider("Dissipation", 0.0, 3.0, 0.02, sim.dissipation, func(x: float) -> void: sim.dissipation = x)
	_slider("Wake size", 0.02, 0.13, 0.002, wake_size, func(x: float) -> void: wake_size = x)
	_slider("Speed", 0.02, 1.0, 0.01, sim.time_scale, func(x: float) -> void: sim.time_scale = x)
	_slider("Ink outline", 0.0, 1.0, 0.02, 0.35, func(x: float) -> void:
		(water.material as ShaderMaterial).set_shader_parameter("ink", x))
	_build_streak_panel()

func _streak(name: String, v: Variant) -> void:
	(water.material as ShaderMaterial).set_shader_parameter(name, v)

func _streak_slider(label: String, uniform_name: String, lo: float, hi: float, step: float, value: float) -> void:
	_slider(label, lo, hi, step, value, func(x: float) -> void: _streak(uniform_name, x))

func _build_streak_panel() -> void:
	var sep := HSeparator.new(); _panel.add_child(sep)
	var tog := CheckButton.new(); tog.text = "Radiating streaks (S)"; tog.button_pressed = true
	tog.toggled.connect(func(on: bool) -> void: _streak("streaks_on", on))
	_panel.add_child(tog)
	var row := HBoxContainer.new(); _panel.add_child(row)
	var cl := Label.new(); cl.text = "Streak colour"; cl.custom_minimum_size = Vector2(120, 0); row.add_child(cl)
	var cp := ColorPickerButton.new(); cp.color = Color(1.0, 0.88, 0.5); cp.custom_minimum_size = Vector2(120, 26)
	cp.color_changed.connect(func(c: Color) -> void: _streak("streak_color", c))
	row.add_child(cp)
	_streak_slider("Arc groups", "streak_count", 3, 32, 1, 10)
	_streak_slider("Arcs per group", "streak_group", 1, 4, 1, 3)
	_streak_slider("Arc spacing", "streak_gap", 6.0, 40.0, 0.5, 16.0)
	_streak_slider("Arc length", "streak_length", 0.2, 0.95, 0.01, 0.7)
	_streak_slider("Streak speed", "streak_speed", 10.0, 200.0, 1.0, 60.0)
	_streak_slider("Streak width", "streak_width", 1.0, 12.0, 0.1, 4.5)
	_streak_slider("Streak fade", "streak_fade", 0.0, 0.01, 0.0002, 0.004)
	_streak_slider("Sideways drift", "streak_curl", -0.01, 0.01, 0.0002, 0.0)
	_streak_slider("Streak opacity", "streak_opacity", 0.0, 1.0, 0.02, 0.9)

func _auto_shots() -> void:
	for i in 4:
		await get_tree().create_timer(3.0).timeout
		get_viewport().get_texture().get_image().save_png(_shot.replace(".png", "_%d.png" % i))
	get_tree().quit()
