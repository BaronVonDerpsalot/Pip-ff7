extends Node3D
## Pip on the phone (THE-447, docs/recipes/pip-phone.md): an app of its own with the game's own Pip in it, to feed, poke and dress, and
## to let go of his wind. What he has been given in the game turns up in his wardrobe, and when a game on the computer wants
## tipping or blowing on, the phone is what gets tipped and blown on (PocketLink, PocketSenses).
## Nothing bad ever happens to him for being left: he gets peckish and has a lot to say about it, and that's as far as it goes.
## Built with tools/android/build_apk.sh --pocket.

const SAVE := "user://pocket.cfg"
const WORDS := "res://lines/pocket.cfg"
const TREATS: Array[String] = ["res://assets/new_models/ice_cream_cone.glb", "res://assets/new_models/sundae.glb"]
## Hours for his tummy to empty, for him to feel neglected, and for the wind to build by itself.
const TUMMY_HOURS := 9.0
const COMPANY_HOURS := 14.0
const WIND_HOURS := 5.0
const AGES_HOURS := 18.0
const WIND_PER_TREAT := 0.3
const INK := Color("2b2018")
const CREAM := Color("fff4dc")
const PATIENCE := 10.0        ## seconds more than usual he stands about before he sits
## The sky and the light by the hour: hour, top, bottom, lamp colour, lamp strength.
const HOURS := [
	[0.0, "0d1533", "27345f", "8fa4e8", 0.45], [5.0, "1a2450", "6a5a80", "9fa8e0", 0.5], [7.0, "7fa9d8", "ffd3a0", "ffe0b0", 0.8],
	[11.0, "5fa8e0", "d6efe4", "fff4dc", 0.95], [16.0, "6aa6d6", "f3e6c0", "ffe9c0", 0.95], [19.0, "4d5c9c", "ff9f6b", "ffb880", 0.85],
	[21.5, "1c2552", "6b5687", "a6a8e6", 0.55], [24.0, "0d1533", "27345f", "8fa4e8", 0.45],
]

var tummy := 0.6
var wind := 0.3
var company := 0.8
var link: PocketLink
var senses: PocketSenses
var face: PipFace
## For pictures and tests: the hour to draw, and no saving.
var hour := -1.0
var keep := true

var _pip: Node3D
var _anim: AnimationPlayer
var _rester: PipRester
var _skeleton: Skeleton3D
var _camera: Camera3D
var _sun: DirectionalLight3D
var _env: Environment
var _sky: GradientTexture2D
var _lamp: OmniLight3D
var _stink: CPUParticles3D
var _safe := 0.0
var _words: ConfigFile
var _last_said := {}
var _nag_in := 15.0
var _farting := 0.0
var _busy := 0.0              ## seconds left of something he shouldn't sit down in the middle of
var _awake := 0.0             ## and of being got up, when somebody has just touched him
var _was_blown := false
var _was_upside := 0.0
var _was_playing := false
var _dizzy := 0.0
var _treat := 0
var _muted := false
var _save_in := 30.0

var _ui: Control
var _bubble: PanelContainer
var _bubble_text: Label
var _bubble_left := 0.0
var _home: Control
var _bars := {}
var _wardrobe: PanelContainer
var _rack: GridContainer
var _ears_button: Button
var _status: Label
var _status_left := 0.0
var _play_page: Control
var _ring: Control
var _ask: PanelContainer
var _ask_text: Label
var _asking := ""


func _ready() -> void:
	TouchControls.put_away()
	_words = ConfigFile.new()
	_words.load(WORDS)
	PipWear.armed = 1          # here he may hold what he bonks with whenever he likes
	link = PocketLink.new()
	senses = PocketSenses.new()
	add_child(senses)
	var away := _load()
	_build_world()
	_build_ui()
	link.asked.connect(_on_asked)
	link.given.connect(_on_given)
	add_child(link)
	senses.shaken.connect(_on_shaken)
	get_tree().quit_on_go_back = false
	Engine.max_fps = 30
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()
	_fill_rack()
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		say("ages" if away > AGES_HOURS else "hello", &"happy", ["hello_hi"]))


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			if senses != null:
				senses.resting = true
			_save()
		NOTIFICATION_APPLICATION_RESUMED:
			if link != null and link.is_inside_tree():
				link.open()
				senses.resting = false
				if _pass_time(_load_when()) > AGES_HOURS:
					say("ages", &"happy", ["hello_hi"])
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if _wardrobe.visible:
				_open_wardrobe(false)
			else:
				_save()
				get_tree().quit()


# --- Keeping -----------------------------------------------------------------------------------------------

## Reads him back and lets the time since have happened to him. Returns the hours he was left.
func _load() -> float:
	var file := ConfigFile.new()
	var found := file.load(SAVE) == OK
	link.me = String(file.get_value("app", "me", ""))
	if link.me == "":
		link.me = "%08x" % randi()
	link.trusted = file.get_value("app", "trusted", [])
	link.rev = int(file.get_value("app", "rev", -1))
	_muted = bool(file.get_value("app", "muted", false))
	AudioServer.set_bus_mute(0, _muted)
	if not found:
		return 0.0
	for id: String in file.get_value("pip", "own", []):
		GameState.add_item(id)
	for flag: String in file.get_value("pip", "wears", {}):
		GameState.set_flag(flag, file.get_value("pip", "wears")[flag])
	tummy = float(file.get_value("pip", "tummy", tummy))
	wind = float(file.get_value("pip", "wind", wind))
	company = float(file.get_value("pip", "company", company))
	return _pass_time(float(file.get_value("pip", "at", 0.0)))


func _load_when() -> float:
	var file := ConfigFile.new()
	return float(file.get_value("pip", "at", 0.0)) if file.load(SAVE) == OK else 0.0


func _pass_time(since: float) -> float:
	var hours := maxf(Time.get_unix_time_from_system() - since, 0.0) / 3600.0 if since > 0.0 else 0.0
	_live(hours)
	return hours


func _live(hours: float) -> void:
	tummy = maxf(tummy - hours / TUMMY_HOURS, 0.0)
	company = maxf(company - hours / COMPANY_HOURS, 0.0)
	wind = minf(wind + hours / WIND_HOURS, 1.0)


func _save() -> void:
	if not keep or link == null:
		return
	var file := ConfigFile.new()
	var wears := {}
	for flag: String in [PipWear.FLAG + "head", PipWear.FLAG + "neck", Gear.FLAG + "bonk", PipHat.OFF_FLAG]:
		if GameState.get_flag(flag, null) != null:
			wears[flag] = GameState.get_flag(flag)
	file.set_value("app", "me", link.me)
	file.set_value("app", "trusted", link.trusted)
	file.set_value("app", "rev", link.rev)
	file.set_value("app", "muted", _muted)
	file.set_value("pip", "own", GameState.inventory.keys())
	file.set_value("pip", "wears", wears)
	file.set_value("pip", "tummy", tummy)
	file.set_value("pip", "wind", wind)
	file.set_value("pip", "company", company)
	file.set_value("pip", "at", Time.get_unix_time_from_system())
	file.save(SAVE)


# --- His place ---------------------------------------------------------------------------------------------

func _build_world() -> void:
	_env = Environment.new()
	_sky = GradientTexture2D.new()
	_sky.fill_to = Vector2(0, 1)
	_sky.gradient = Gradient.new()
	var back := TextureRect.new()
	back.texture = _sky
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.stretch_mode = TextureRect.STRETCH_SCALE
	var layer := CanvasLayer.new()
	layer.layer = -10
	layer.add_child(back)
	add_child(layer)
	_env.background_mode = Environment.BG_CANVAS
	_env.background_canvas_max_layer = -10
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var world := WorldEnvironment.new()
	world.environment = _env
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-48, 32, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 40.0
	add_child(_sun)
	_camera = Camera3D.new()
	_camera.fov = 30.0
	add_child(_camera)
	_camera.look_at_from_position(Vector3(0, 5.6, 24.0), Vector3(0, 1.9, 0))

	var hill := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 30.0
	ball.height = 60.0
	ball.radial_segments = 96
	ball.rings = 64
	hill.mesh = ball
	hill.position = Vector3(0, -30.0, 0)
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("5d8a40")
	grass.roughness = 1.0
	hill.material_override = grass
	add_child(hill)
	_stand("res://assets/new_models/stone_frog.glb", 2.1, Vector3(-3.3, 0, -1.4), 0.5)
	_stand("res://assets/new_models/rock_mossy.glb", 1.0, Vector3(3.5, 0, 0.9), 1.2)
	_stand("res://assets/new_models/rock_mossy.glb", 2.0, Vector3(5.2, 0, -5.0), 2.5)
	_stand("res://assets/new_models/glow_reed.glb", 4.2, Vector3(3.3, 0, -2.6), 0.3)
	_stand("res://assets/new_models/sym_cattail.glb", 3.4, Vector3(4.6, 0, -2.2), 0.2)
	_stand("res://assets/new_models/sym_cattail.glb", 2.8, Vector3(-4.9, 0, -3.0), -0.4)
	_stand("res://assets/new_models/sym_mushroom.glb", 0.9, Vector3(-2.7, 0, 1.6), 0.6)
	_tufts()
	_lamp = OmniLight3D.new()
	_lamp.position = Vector3(3.2, 3.6, -1.6)
	_lamp.light_color = Color("ffd27a")
	_lamp.omni_range = 9.0
	add_child(_lamp)

	_pip = (load(PipLoops.MODEL) as PackedScene).instantiate() as Node3D
	add_child(_pip)
	_anim = _pip.get_node(^"AnimationPlayer") as AnimationPlayer
	face = PipFace.wake(_pip)
	_rester = PipRester.give(_pip)
	_rester.patience = PATIENCE
	_skeleton = _pip.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_anim.animation_finished.connect(func(_clip: StringName) -> void: _anim.play("pip_idle", 0.2))
	_anim.get_animation(PipLive3D.FART_CLIP).loop_mode = Animation.LOOP_NONE
	_anim.play("pip_idle")

	_stink = CPUParticles3D.new()
	_stink.one_shot = true
	_stink.emitting = false
	_stink.amount = 16
	_stink.lifetime = 1.7
	_stink.explosiveness = 0.75
	_stink.direction = Vector3(0.9, 0.35, -0.2)
	_stink.spread = 35.0
	_stink.gravity = Vector3(0, 0.9, 0)
	_stink.initial_velocity_min = 1.2
	_stink.initial_velocity_max = 2.8
	_stink.scale_amount_min = 0.7
	_stink.scale_amount_max = 1.5
	var puff := QuadMesh.new()
	puff.size = Vector2(1.5, 1.5)
	var mist := StandardMaterial3D.new()
	mist.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mist.vertex_color_use_as_albedo = true
	var blot := GradientTexture2D.new()
	blot.fill = GradientTexture2D.FILL_RADIAL
	blot.fill_from = Vector2(0.5, 0.5)
	blot.fill_to = Vector2(0.5, 0.0)
	blot.gradient = Gradient.new()
	blot.gradient.set_color(0, Color(1, 1, 1, 0.75))
	blot.gradient.set_color(1, Color(1, 1, 1, 0.0))
	mist.albedo_texture = blot
	puff.material = mist
	_stink.mesh = puff
	var fade := Gradient.new()
	fade.set_color(0, Color(0.72, 0.86, 0.34, 0.9))
	fade.set_color(1, Color(0.55, 0.72, 0.3, 0.0))
	_stink.color_ramp = fade
	_stink.position = Vector3(0.9, 1.2, -0.8)
	add_child(_stink)
	_light()


## One of the game's models standing on the hill, `tall` units high.
func _stand(path: String, tall: float, at: Vector3, turn: float) -> Node3D:
	var thing := (load(path) as PackedScene).instantiate() as Node3D
	var box := _box(thing)
	var grow := tall / maxf(box.size.y, 0.01)
	thing.scale = Vector3.ONE * grow
	thing.position = Vector3(at.x, _hill(at.x, at.z) - box.position.y * grow - 0.06, at.z)
	thing.rotation.y = turn
	add_child(thing)
	return thing


static func _hill(x: float, z: float) -> float:
	return sqrt(maxf(900.0 - x * x - z * z, 0.0)) - 30.0


static func _box(thing: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for mi: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var to := Transform3D.IDENTITY
		var up: Node = mi
		while up != thing and up is Node3D:
			to = (up as Node3D).transform * to
			up = up.get_parent()
		out = to * mi.get_aabb() if first else out.merge(to * mi.get_aabb())
		first = false
	return out


func _tufts() -> void:
	var blade := PrismMesh.new()
	blade.size = Vector3(0.09, 0.36, 0.03)
	var green := StandardMaterial3D.new()
	green.vertex_color_use_as_albedo = true
	green.roughness = 1.0
	blade.material = green
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = blade
	many.instance_count = 900
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in many.instance_count:
		var at := Vector2.from_angle(rng.randf() * TAU) * (1.5 + 10.0 * sqrt(rng.randf()))
		if at.y > 6.0:
			at.y -= 12.0   # none right under the camera
		at.y = minf(at.y, 5.0)
		var lean := Basis.from_euler(Vector3(rng.randf_range(-0.35, 0.35), rng.randf() * TAU, rng.randf_range(-0.35, 0.35)))
		many.set_instance_transform(i, Transform3D(lean.scaled(Vector3.ONE * rng.randf_range(0.6, 1.25)), Vector3(at.x, _hill(at.x, at.y) + 0.15, at.y)))
		many.set_instance_color(i, Color("7fae52").lerp(Color("4f7c3a"), rng.randf()))
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = many
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)


func _light() -> void:
	var clock := Time.get_time_dict_from_system()
	var now := hour if hour >= 0.0 else float(clock["hour"]) + float(clock["minute"]) / 60.0
	for i in HOURS.size() - 1:
		var a: Array = HOURS[i]
		var b: Array = HOURS[i + 1]
		if now < a[0] or now > b[0]:
			continue
		var k := inverse_lerp(a[0], b[0], now)
		var top := Color(a[1]).lerp(Color(b[1]), k)
		var low := Color(a[2]).lerp(Color(b[2]), k)
		_sky.gradient.set_color(0, top)
		_sky.gradient.set_color(1, low)
		_sun.light_color = Color(a[3]).lerp(Color(b[3]), k)
		_sun.light_energy = lerpf(a[4], b[4], k)
		_env.ambient_light_color = top.lerp(low, 0.55).lerp(Color.WHITE, 0.25)
		_env.ambient_light_energy = lerpf(0.85, 0.5, clampf((_sun.light_energy - 0.4) * 2.0, 0.0, 1.0))
		_lamp.light_energy = clampf((0.9 - _sun.light_energy) * 5.0, 0.0, 2.2)


# --- Everything on top -------------------------------------------------------------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = UIStyle.menu_theme()
	_ui.gui_input.connect(_on_touch)
	layer.add_child(_ui)

	_status = _label("", 34)
	_ui.add_child(_status)
	_bubble = _panel(CREAM, 46)
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_text = _label("", 52, INK)
	_bubble_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble_text.custom_minimum_size.x = 760.0
	_bubble.add_child(_bubble_text)
	_bubble.visible = false
	_ui.add_child(_bubble)

	_home = Control.new()
	_home.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_home)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.size = Vector2(1000, 250)
	_home.add_child(row)
	row.add_child(_big_button("Feed him", "Tummy", "tummy", Color("f2a65a"), feed))
	row.add_child(_big_button("Dress him", "Company", "company", Color("e9828f"), func() -> void: _open_wardrobe(not _wardrobe.visible)))
	row.add_child(_big_button("Let one go", "Wind", "wind", Color("a9c94f"), fart))
	var small := HBoxContainer.new()
	small.add_theme_constant_override("separation", 24)
	small.position = Vector2(0, 274)
	small.size = Vector2(1000, 96)
	_home.add_child(small)
	_ears_button = _button("", 36, func() -> void: _set_ears(not senses.ears))
	small.add_child(_ears_button)
	var hush := _button("", 36, Callable())
	hush.text = "Sound off" if _muted else "Sound on"
	hush.pressed.connect(func() -> void:
		_muted = not _muted
		AudioServer.set_bus_mute(0, _muted)
		hush.text = "Sound off" if _muted else "Sound on")
	small.add_child(hush)
	_set_ears(false)

	_wardrobe = _panel(CREAM, 34)
	_wardrobe.visible = false
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rack = GridContainer.new()
	_rack.columns = 2
	_rack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rack.add_theme_constant_override("h_separation", 18)
	_rack.add_theme_constant_override("v_separation", 18)
	scroll.add_child(_rack)
	_wardrobe.add_child(scroll)
	_ui.add_child(_wardrobe)

	_play_page = Control.new()
	_play_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_page.visible = false
	_ui.add_child(_play_page)
	var how := _label("Tip me to steer. Blow on me for the button.", 42)
	how.position = Vector2(0, -70)
	how.size = Vector2(1000, 60)
	_play_page.add_child(how)
	_ring = Control.new()
	_ring.size = Vector2(1000, 420)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.draw.connect(_draw_ring)
	_play_page.add_child(_ring)
	var level := _button("This is level", 46, func() -> void:
		senses.set_level()
		Input.vibrate_handheld(40))
	level.position = Vector2(290, 440)
	level.size = Vector2(420, 120)
	_play_page.add_child(level)

	_ask = _panel(CREAM, 46)
	_ask.visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 36)
	_ask_text = _label("", 48, INK)
	_ask_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ask_text.custom_minimum_size.x = 820.0
	column.add_child(_ask_text)
	var answers := HBoxContainer.new()
	answers.add_theme_constant_override("separation", 24)
	for answer: Array in [["Yes, join in", true, Color("a9c94f")], ["Not that one", false, Color(INK, 0.12)]]:
		var b := _button(answer[0], 44, _answer.bind(answer[1]))
		b.add_theme_stylebox_override("normal", _flat(answer[2], 34, 14))
		b.add_theme_stylebox_override("hover", _flat(answer[2], 34, 14))
		answers.add_child(b)
	column.add_child(answers)
	_ask.add_child(column)
	_ui.add_child(_ask)


func _lay_out() -> void:
	var view := get_viewport().get_visible_rect().size
	var window := Vector2(DisplayServer.window_get_size())
	if OS.has_feature("mobile") and window.y > 0.0:
		_safe = DisplayServer.get_display_safe_area().position.y * view.y / window.y
	_status.position = Vector2(40, _safe + 24)
	_status.size = Vector2(view.x - 80, 50)
	_bubble.position = Vector2((view.x - 852.0) / 2.0, _safe + 110)
	_home.position = Vector2(40, view.y - 430)
	_play_page.position = Vector2(40, view.y - 620)
	_wardrobe.size = Vector2(1000, 560)
	_wardrobe.position = Vector2(40, view.y - 1030)
	_ask.position = Vector2((view.x - 912.0) / 2.0, view.y * 0.36)
	# Pip's feet sit a little above the buttons however long the phone is.
	var tall := view.y / view.x
	_camera.fov = rad_to_deg(2.0 * atan(3.15 * tall / 24.0))
	_camera.v_offset = 3.15 * tall * 0.4 - 1.9


func _label(text: String, size: int, colour := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UIStyle.menu_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", colour)
	if colour == Color.WHITE:
		l.add_theme_color_override("font_outline_color", Color(INK, 0.7))
		l.add_theme_constant_override("outline_size", 8)
	return l


func _flat(colour: Color, corner: int, pad := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = colour
	box.set_corner_radius_all(corner)
	box.set_content_margin_all(pad)
	return box


func _panel(colour: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _flat(colour, 44, pad))
	return p


func _button(text: String, size: int, what: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.y = 96.0
	b.add_theme_font_override("font", UIStyle.menu_font())
	b.add_theme_font_size_override("font_size", size)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, INK)
	b.add_theme_stylebox_override("normal", _flat(Color(CREAM, 0.86), 34, 14))
	b.add_theme_stylebox_override("hover", _flat(Color(CREAM, 0.86), 34, 14))
	b.add_theme_stylebox_override("pressed", _flat(Color("ffd98a"), 34, 14))
	if what.is_valid():
		b.pressed.connect(what)
	return b


func _big_button(text: String, of: String, key: String, colour: Color, what: Callable) -> Button:
	var b := _button("", 46, what)
	b.custom_minimum_size.y = 250.0
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 16)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(column)
	column.add_child(_label(text, 50, INK))
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.001
	bar.custom_minimum_size.y = 26.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _flat(Color(INK, 0.16), 13))
	bar.add_theme_stylebox_override("fill", _flat(colour, 13))
	column.add_child(bar)
	column.add_child(_label(of, 34, Color(INK, 0.75)))
	_bars[key] = bar
	return b


# --- Him ---------------------------------------------------------------------------------------------------

## Says one of `kind` in the bubble, moving his mouth, with one of his noises.
func say(kind: String, mood := &"neutral", noises: Array = []) -> void:
	var from: Array = _words.get_value("said", kind, [])
	if from.is_empty():
		return
	var i := randi() % from.size()
	if from.size() > 1 and i == int(_last_said.get(kind, -1)):
		i = (i + 1) % from.size()
	_last_said[kind] = i
	_bubble_text.text = from[i]
	_bubble.visible = true
	_bubble.reset_size()
	_bubble_left = 2.2 + 0.055 * String(from[i]).length()
	_nag_in = randf_range(12.0, 17.0)
	PipFace.say_aloud(minf(_bubble_left - 1.0, 2.6), mood)
	if not noises.is_empty():
		PipVoice.now(self, noises)


## A line at the very top for what isn't Pip's to say.
func _tell(what: String) -> void:
	_status.text = what
	_status_left = 7.0


func feed() -> void:
	if _busy > 0.0:
		return
	_attend(0.06)
	if tummy > 0.93:
		say("full", &"puffed", ["react_no"])
		return
	_busy = 2.6
	_rouse()
	tummy = minf(tummy + 0.34, 1.0)
	wind = minf(wind + WIND_PER_TREAT, 1.0)
	var treat := (load(TREATS[_treat % TREATS.size()]) as PackedScene).instantiate() as Node3D
	_treat += 1
	var hand := Node3D.new()
	hand.add_child(treat)
	add_child(hand)
	hand.scale = Vector3.ONE * 1.7
	hand.position = Vector3(1.9, 1.0, 5.5)
	var mouth := _head_at() + Vector3(0.1, 0.2, 1.6)
	var t := create_tween()
	t.tween_property(hand, "position", mouth, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for bite in 3:
		t.tween_callback(func() -> void:
			face.flash(&"happy", 0.5)
			Input.vibrate_handheld(20))
		t.tween_property(hand, "scale", Vector3.ONE * 1.7 * (1.0 - 0.33 * (bite + 1) + 0.01), 0.14)
		t.parallel().tween_property(hand, "position", mouth + Vector3(0, 0, -0.16 * (bite + 1)), 0.14)
		t.tween_interval(0.3)
	t.tween_callback(hand.queue_free)
	t.tween_callback(say.bind("fed", &"happy", ["react_yay"]))


func fart() -> void:
	if _farting > 0.0:
		return
	_attend(0.04)
	if wind < 0.12:
		say("nofart", &"strain", ["react_oh"])
		return
	var big := wind
	wind = 0.0
	_rouse()
	_farting = maxf(_anim.get_animation(PipLive3D.FART_CLIP).length, 0.9)
	_busy = _farting + 0.4
	_anim.play(PipLive3D.FART_CLIP, 0.08)
	face.flash(&"strain", 0.35)
	PipVoice._play_stream(self, PipSounds.fart_stream(), lerpf(1.3, 0.72, big), lerpf(-7.0, 3.0, big))
	_stink.amount = int(lerpf(8.0, 34.0, big))
	_stink.restart()
	Input.vibrate_handheld(int(lerpf(60.0, 480.0, big)))
	create_tween().tween_callback(say.bind("fart", &"cheeky", ["fart_proud", "fart_oops", "fart_relief"])).set_delay(0.9)


## On his feet. (PipRester.is_up means he hasn't been left alone for even a moment.)
func _standing() -> bool:
	return _rester.pose.sit <= 0.0 and _rester.pose.lie <= 0.0 and _rester.pose.doze <= 0.0


## Gets him up, and starts him waiting again before he sits down.
func _rouse() -> void:
	_awake = 0.6


func _attend(much: float) -> void:
	company = minf(company + much, 1.0)


func _head_at() -> Vector3:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("head")).origin


func _on_touch(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT or link.playing:
		return
	if _wardrobe.visible:
		_open_wardrobe(false)
		return
	poke(press.position)


## A finger on him somewhere.
func poke(at: Vector2) -> void:
	var head := _camera.unproject_position(_head_at() + Vector3.UP * 0.8)
	var tum := _camera.unproject_position(_skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone("spine")).origin)
	var foot := _camera.unproject_position(_pip.global_position)
	var near := 190.0
	var where := ""
	for spot: Array in [["head", head], ["tummy", tum], ["feet", foot]]:
		if at.distance_to(spot[1]) < near:
			near = at.distance_to(spot[1])
			where = spot[0]
	if where == "":
		return
	var was_up := _standing()
	_rouse()
	_attend(0.05)
	Input.vibrate_handheld(25)
	if not was_up:
		say("hello", &"surprised", ["react_oh"])
		return
	var t := create_tween()
	t.tween_property(_pip, "scale", Vector3(1.05, 0.93, 1.05), 0.07)
	t.tween_property(_pip, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	if where == "tummy" and wind > 0.85:
		fart()
	else:
		say(where, &"cheeky" if where == "head" else &"happy", ["feel_laugh"] if where != "head" else ["react_oh"])


func _on_shaken() -> void:
	if link.playing:
		return
	_rouse()
	_dizzy = 2.4
	_busy = maxf(_busy, 1.0)
	face.flash(&"surprised", 1.2)
	Input.vibrate_handheld(80)
	say("shaken", &"surprised", ["react_uhoh"])


# --- What he wears -----------------------------------------------------------------------------------------

func _place(id: String) -> String:
	if id == PipHat.ITEM:
		return "hat"
	return "hand" if Gear.slot_of(id) == "bonk" else PipWear.place_of(id)


func _has_on(id: String) -> bool:
	match _place(id):
		"hat":
			return PipHat.worn()
		"hand":
			return Gear.used("bonk") == id
		var where:
			return PipWear.on(where) == id


func wear(id: String, on := true) -> void:
	match _place(id):
		"hat":
			if on:
				GameState.clear_flag(PipHat.OFF_FLAG)
				PipWear.take_off("head")
			else:
				GameState.set_flag(PipHat.OFF_FLAG)
		"hand":
			if on:
				Gear.use(id)
			else:
				Gear.stop("bonk")
		var where:
			if on:
				PipWear.put_on(id)
			else:
				PipWear.take_off(where)
	_rouse()


## Only what this copy of the app has a model for. Something newer waits in the list for a newer app.
func _wearable(id: String) -> bool:
	return id == PipHat.ITEM or (_place(id) != "" and ResourceLoader.exists(PipWear.FOLDER + String(Inventory.item(id, "model", id)) + ".glb"))


func _on_given(own: Array) -> void:
	var fresh: Array[String] = []
	for id: String in own:
		if not GameState.has_item(id):
			GameState.add_item(id)
			if _wearable(id):
				fresh.append(id)
	_save()
	if fresh.is_empty():
		return
	for id in fresh:
		wear(id)
	_fill_rack()
	if not link.playing:
		say("new", &"surprised", ["react_yay"])
	WinFlourish.throw(_ui, false)
	Input.vibrate_handheld(200)
	var first := String(Inventory.item(fresh[0], "name", fresh[0]))
	_tell("New from the game: " + first + (" and more" if fresh.size() > 1 else ""))


func _open_wardrobe(open: bool) -> void:
	_wardrobe.visible = open
	if open:
		_fill_rack()
	_rouse()


func _fill_rack() -> void:
	for c in _rack.get_children():
		c.queue_free()
	var ids := GameState.inventory.keys().filter(_wearable)
	if ids.is_empty():
		var none := _label("Nothing to wear yet. Anything Pip is given in the game turns up here while it's running on the same Wi-Fi.", 44, INK)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.custom_minimum_size.x = 920.0
		_rack.add_child(none)
		return
	for id: String in ids:
		var b := _button(String(Inventory.item(id, "name", id)), 40, Callable())
		b.toggle_mode = true
		b.button_pressed = _has_on(id)
		b.custom_minimum_size = Vector2(440, 110)
		b.add_theme_stylebox_override("normal", _flat(Color(INK, 0.1), 30, 12))
		b.add_theme_stylebox_override("hover", _flat(Color(INK, 0.1), 30, 12))
		b.pressed.connect(func() -> void:
			var on := not _has_on(id)
			wear(id, on)
			_attend(0.03)
			say("dressed" if on else "undressed", &"happy" if on else &"surprised", ["react_oh"])
			_fill_rack.call_deferred())
		_rack.add_child(b)


# --- The game ----------------------------------------------------------------------------------------------

func _on_asked(game: String, called: String) -> void:
	if _asking != "":
		return
	_asking = game
	_ask_text.text = "Pip's game is running on %s. Shall this phone join in?\n\nNew clothes turn up here, and some games can be played by tipping the phone or blowing on it. It sends how loud it is, never any sound." \
			% (called if called != "" else "a computer")
	_ask.visible = true
	_ask.reset_size()


func _answer(yes: bool) -> void:
	if yes:
		link.trust(_asking)
	else:
		link.refused[_asking] = true
	_asking = ""
	_ask.visible = false
	_save()


func _set_ears(on: bool) -> void:
	senses.ears = on
	_ears_button.text = "He can hear you" if on else "Let him hear you"


func _play(on: bool) -> void:
	_was_playing = on
	_play_page.visible = on
	_home.visible = not on
	_open_wardrobe(false)
	DisplayServer.screen_set_keep_on(on)
	Engine.max_fps = 60 if on else 30   # he lives on a battery
	_rouse()
	if on:
		_set_ears(true)
		get_tree().create_timer(0.6).timeout.connect(senses.set_level)
		Input.vibrate_handheld(120)
		say("play", &"happy", ["react_yay"])
	else:
		_set_ears(false)
		_attend(0.3)
		say("played", &"happy")


func _draw_ring() -> void:
	var middle := Vector2(500, 200)
	_ring.draw_circle(middle, 190.0, Color(CREAM, 0.86))
	_ring.draw_arc(middle, 190.0, -PI / 2.0, -PI / 2.0 + TAU * senses.level, 64, Color("f2a65a"), 22.0, true)
	_ring.draw_arc(middle, 62.0, 0.0, TAU, 48, Color(INK, 0.25), 5.0, true)
	_ring.draw_circle(middle + senses.tilt * 128.0, 46.0, Color("7fb34d") if not senses.blowing else Color("f2a65a"))


func _process(delta: float) -> void:
	_live(delta / 3600.0)
	link.tilt = senses.tilt
	link.level = senses.level
	link.blowing = senses.blowing
	link.shakes = senses.shakes
	if link.playing != _was_playing:
		_play(link.playing)
	if link.playing:
		_ring.queue_redraw()
	_status_left -= delta
	if _status_left <= 0.0:
		_status.text = "The game's on" if link.game != "" and not link.playing else ""
	_bars["tummy"].value = tummy
	_bars["company"].value = company
	_bars["wind"].value = wind
	_farting = maxf(_farting - delta, 0.0)
	_busy = maxf(_busy - delta, 0.0)
	_awake = maxf(_awake - delta, 0.0)
	if senses.deaf:
		senses.deaf = false
		_set_ears(false)
		_tell("The phone said no to the microphone")
	_bubble_left -= delta
	_bubble.visible = _bubble_left > 0.0
	_feel(delta)
	_rester.tick(not link.playing and not _wardrobe.visible and _busy <= 0.0 and _awake <= 0.0, delta)
	_nag(delta)
	_save_in -= delta
	if _save_in <= 0.0:
		_save_in = 30.0
		_light()
		_save()


## He leans against the tilt to stay up, looks downhill, reels after a shaking, and squints into a blow.
func _feel(delta: float) -> void:
	_dizzy = maxf(_dizzy - delta, 0.0)
	var up := _standing()
	var reel := sin(_dizzy * 9.0) * 0.16 * minf(_dizzy, 1.0)
	var lean := Vector2.ZERO
	# Away from a game he only minds which way is sideways: nobody holds a phone level to look at it.
	var side := clampf(senses.gravity.x, -0.7, 0.7)
	if link.playing:
		lean = senses.tilt * 0.3
		side = senses.tilt.x * 0.5
	if up:
		_pip.rotation.z = lerp_angle(_pip.rotation.z, side * 0.45 + reel, 1.0 - exp(-7.0 * delta))
		_pip.rotation.x = lerp_angle(_pip.rotation.x, -lean.y * 0.6, 1.0 - exp(-7.0 * delta))
	else:
		_pip.rotation.z = lerp_angle(_pip.rotation.z, 0.0, 1.0 - exp(-7.0 * delta))
		_pip.rotation.x = lerp_angle(_pip.rotation.x, 0.0, 1.0 - exp(-7.0 * delta))
	_pip.rotation.y = -1.0 * smoothstep(0.0, 1.0, _rester.pose.lie)   # head on, he would be all feet
	face.wander = absf(side) < 0.2
	if not face.wander:
		face.gaze = Vector2(side * 22.0, -4.0)
	if senses.blowing:
		face.flash(&"strain", 0.25)
		_pip.rotation.x = lerp_angle(_pip.rotation.x, -0.22, 1.0 - exp(-10.0 * delta))
		if not _was_blown and not link.playing:
			_rouse()
			_attend(0.05)
			say("blown", &"strain")
	_was_blown = senses.blowing
	_was_upside = _was_upside + delta if senses.gravity.y > 0.75 else 0.0
	if _was_upside > 1.2:
		_was_upside = -600.0
		say("upside", &"surprised", ["react_oh"])


## Left alone for a bit, he mentions whatever is on his mind.
func _nag(delta: float) -> void:
	_nag_in -= delta
	if _nag_in > 0.0 or link.playing or _wardrobe.visible or _ask.visible or not _standing():
		return
	_nag_in = randf_range(12.0, 17.0)
	if wind > 0.8:
		say("windy", &"worried", ["react_uhoh"])
	elif tummy < 0.3:
		say("hungry", &"sad", ["feel_sigh"])
	elif company < 0.35:
		say("lonely", &"neutral", ["feel_hum"])
