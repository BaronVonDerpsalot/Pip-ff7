extends Control
## Fluid sim test: auto bursts, drag with the mouse, tweak panel with the few settings that matter.

var sim: FluidSim
var view: ColorRect
var _next_burst := 0.5
var _auto := true
var _panel: VBoxContainer
var _shot_path := ""

const PRESETS := {
	"Pip fart": {"palette": 0, "dissipation": 0.6, "viscosity": 0.02, "splat_radius": 0.05, "neon": 1.0, "bloom": 0.5, "palette_rate": 0.25},
	"Lowmere smoke": {"palette": 2, "dissipation": 0.25, "viscosity": 0.12, "splat_radius": 0.07, "neon": 0.0, "bloom": 0.1, "palette_rate": 0.03},
	"Bath steam": {"palette": 3, "dissipation": 1.0, "viscosity": 0.15, "splat_radius": 0.06, "neon": 0.0, "bloom": 0.05, "palette_rate": 0.0},
}

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	sim = FluidSim.new()
	add_child(sim)
	view = ColorRect.new()
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/fluid/fl_display.gdshader")
	view.material = m
	add_child(view)
	await get_tree().process_frame
	m.set_shader_parameter("dye", sim.get_dye_texture())
	_build_panel()
	_apply_preset("Pip fart")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot_path = a.substr(7)
			_auto_shots()

func _apply_preset(n: String) -> void:
	var p: Dictionary = PRESETS[n]
	for k in p:
		sim.set(k, p[k])
	_sync_panel()

var _sliders := {}
func _slider(label: String, prop: String, lo: float, hi: float, step: float) -> void:
	var h := HBoxContainer.new()
	var l := Label.new(); l.text = label; l.custom_minimum_size = Vector2(110, 0)
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = step
	s.custom_minimum_size = Vector2(170, 0); s.value = sim.get(prop)
	var v := Label.new(); v.text = "%.2f" % s.value; v.custom_minimum_size = Vector2(46, 0)
	s.value_changed.connect(func(x: float) -> void:
		sim.set(prop, x); v.text = "%.2f" % x)
	h.add_child(l); h.add_child(s); h.add_child(v)
	_panel.add_child(h)
	_sliders[prop] = [s, v]

func _build_panel() -> void:
	var cl := CanvasLayer.new(); add_child(cl)
	var pc := PanelContainer.new(); pc.position = Vector2(10, 10); cl.add_child(pc)
	_panel = VBoxContainer.new(); pc.add_child(_panel)
	var t := Label.new(); t.text = "Fluid tweaks (Tab hides)"; _panel.add_child(t)
	var ob := OptionButton.new()
	for k in PRESETS: ob.add_item(k)
	ob.item_selected.connect(func(i: int) -> void: _apply_preset(ob.get_item_text(i)))
	_panel.add_child(ob)
	_slider("Dissipation", "dissipation", 0.0, 3.0, 0.01)
	_slider("Viscosity", "viscosity", 0.0, 0.5, 0.005)
	_slider("Puff size", "splat_radius", 0.01, 0.12, 0.002)
	_slider("Speed", "time_scale", 0.2, 2.0, 0.05)
	_slider("Colour rate", "palette_rate", 0.0, 1.0, 0.01)
	_slider("Neon edge", "neon", 0.0, 2.0, 0.05)
	_slider("Bloom", "bloom", 0.0, 1.0, 0.02)
	_slider("Bloom threshold", "bloom_threshold", 0.0, 1.0, 0.02)
	var po := OptionButton.new()
	for n in ["Neon acid", "Soft Ghibli", "Lowmere purple", "Steam white"]: po.add_item(n)
	po.item_selected.connect(func(i: int) -> void: sim.palette = i)
	_panel.add_child(po)
	var ro := OptionButton.new()
	for r in [64, 128, 256]: ro.add_item("Sim res %d" % r)
	ro.select(1)
	ro.item_selected.connect(func(i: int) -> void:
		sim.sim_res = [64, 128, 256][i]; sim.build(); await get_tree().process_frame
		(view.material as ShaderMaterial).set_shader_parameter("dye", sim.get_dye_texture())
		(view.material as ShaderMaterial).set_shader_parameter("texel", Vector2.ONE / sim.sim_res))
	_panel.add_child(ro)
	var b := Button.new(); b.text = "Burst (Space)"; b.pressed.connect(_burst); _panel.add_child(b)

func _sync_panel() -> void:
	for p in _sliders:
		var pair: Array = _sliders[p]
		(pair[0] as HSlider).set_value_no_signal(sim.get(p))
		(pair[1] as Label).text = "%.2f" % sim.get(p)

func _burst() -> void:
	var pos := Vector2(randf_range(0.25, 0.75), randf_range(0.55, 0.85))
	var dir := Vector2.UP.rotated(randf_range(-0.9, 0.9))
	sim.burst(pos, dir, randf_range(120.0, 220.0), 4)

func _process(delta: float) -> void:
	var m := view.material as ShaderMaterial
	m.set_shader_parameter("neon", sim.neon)
	m.set_shader_parameter("bloom", sim.bloom)
	m.set_shader_parameter("bloom_threshold", sim.bloom_threshold)
	m.set_shader_parameter("texel", Vector2.ONE / sim.sim_res)
	sim.aspect = size.x / maxf(size.y, 1.0)
	if _auto:
		_next_burst -= delta
		if _next_burst <= 0.0:
			_burst()
			_next_burst = randf_range(0.5, 1.2)

func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var p := (e as InputEventMouseMotion).position / size
		sim.splat(p, (e as InputEventMouseMotion).relative * 6.0 * (sim.sim_res / 128.0))
	elif e is InputEventKey and e.pressed:
		if e.keycode == KEY_SPACE:
			_burst()
		elif e.keycode == KEY_TAB:
			_panel.get_parent().visible = not _panel.get_parent().visible

func _auto_shots() -> void:
	for i in 4:
		await get_tree().create_timer(2.5).timeout
		get_viewport().get_texture().get_image().save_png(_shot_path.replace(".png", "_%d.png" % i))
	get_tree().quit()
