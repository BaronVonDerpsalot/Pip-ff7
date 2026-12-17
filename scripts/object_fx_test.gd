extends Node2D

## Test scene for per-object motion effects (docs/plans/object-effects.md): the Pond Square painting with five
## layers over it, one per kind of object (water, trees, lanterns, awning, grass), each running scripts/object_fx.gdshader.
## Keys: 1 to 5 toggle a layer, 0 turns all layers off/on (compare with the plain painting), Space pauses,
## [ and ] slow down/speed up every effect, M shows the masks.
## T swaps the tree layer between shiver-and-tilt (effect 1) and wind ripples through the inner leaves (effect 5).
## Run: godot --path . res://scenes/object_fx_test.tscn   (add `-- --shots=<dir>` to save screenshots and quit)

const DIR := "res://assets/tests/object_fx/"
const KINDS := [
	{"name": "water", "effect": 0, "amp": 2.2, "speed": 0.45, "scale": 1.0, "glint": 0.35},
	{"name": "tree", "effect": 1, "amp": 2.0, "speed": 0.8, "scale": 1.0, "glint": 0.12},
	{"name": "lantern", "effect": 2, "amp": 0.0, "speed": 1.0, "scale": 1.0, "glint": 0.5},
	{"name": "awning", "effect": 3, "amp": 4.0, "speed": 0.8, "scale": 1.0, "glint": 0.5},
	{"name": "grass", "effect": 4, "amp": 3.5, "speed": 0.7, "scale": 1.0, "glint": 0.0},
]

var _layers: Array[Sprite2D] = []
var _mats: Array[ShaderMaterial] = []
var _all_on := true
var _paused := false
var _show_masks := false
var _label: Label
var _shots_dir := ""
var _frame := 0
var _ripple := false  # `-- --ripple` starts the trees on the canopy-ripple effect
var _demo := false  # `-- --demo`: first 2 s plain painting, then effects on, for a recorded clip (--write-movie)
var _amp_mul := 1.0  # `-- --amp=0` checks that layers with no movement reproduce the painting exactly


func _ready() -> void:
	# The painting is 1344x768 and drawn 1:1; the project's stretch settings would shrink it.
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--amp="):
			_amp_mul = float(a.substr(6))
		elif a == "--ripple":
			_ripple = true
		elif a == "--demo":
			_demo = true
	var tex := load(DIR + "painting.jpg") as Texture2D
	var base := Sprite2D.new()
	base.texture = tex
	base.centered = false
	add_child(base)
	var shader := load("res://scripts/object_fx.gdshader") as Shader
	for k in KINDS:
		var s := Sprite2D.new()
		s.texture = tex
		s.centered = false
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("effect", 5 if _ripple and k["name"] == "tree" else int(k["effect"]))
		mat.set_shader_parameter("mask", load(DIR + "mask_%s.png" % k["name"]))
		mat.set_shader_parameter("halo", load(DIR + "halo_lantern.png"))
		mat.set_shader_parameter("amp", float(k["amp"]) * _amp_mul)
		mat.set_shader_parameter("speed", float(k["speed"]))
		mat.set_shader_parameter("scale", float(k["scale"]))
		mat.set_shader_parameter("glint", (0.5 if _ripple and k["name"] == "tree" else float(k["glint"])) * _amp_mul)
		s.material = mat
		add_child(s)
		_layers.append(s)
		_mats.append(mat)
	_label = Label.new()
	_label.position = Vector2(8, 4)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			_shots_dir = a.substr(8)
	_refresh()


func _refresh() -> void:
	var names := PackedStringArray()
	for i in _layers.size():
		names.append("%d %s %s" % [i + 1, KINDS[i]["name"], "on" if _layers[i].visible else "off"])
	_label.text = "  |  ".join(names) + ("   [masks]" if _show_masks else "")


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var code := (event as InputEventKey).keycode
	if code >= KEY_1 and code <= KEY_5:
		var i := code - KEY_1
		_layers[i].visible = not _layers[i].visible
	elif code == KEY_0:
		_all_on = not _all_on
		for l in _layers:
			l.visible = _all_on
	elif code == KEY_SPACE:
		_paused = not _paused
		for m in _mats:
			m.set_shader_parameter("speed", 0.0 if _paused else float(KINDS[_mats.find(m)]["speed"]))
	elif code == KEY_BRACKETLEFT or code == KEY_BRACKETRIGHT:
		var f := 0.7 if code == KEY_BRACKETLEFT else 1.4
		for j in _mats.size():
			_mats[j].set_shader_parameter("speed", float(_mats[j].get_shader_parameter("speed")) * f)
	elif code == KEY_T:
		var tm := _mats[1]
		var to_ripple := int(tm.get_shader_parameter("effect")) == 1
		tm.set_shader_parameter("effect", 5 if to_ripple else 1)
		tm.set_shader_parameter("glint", 0.5 if to_ripple else float(KINDS[1]["glint"]))
	elif code == KEY_M:
		_show_masks = not _show_masks
		for j in _mats.size():
			_mats[j].set_shader_parameter("strength", 1.0)
	_refresh()


func _process(_delta: float) -> void:
	_frame += 1
	if _demo:
		var on := _frame > 48
		for l in _layers:
			l.visible = on
		_label.text = "effects on" if on else "plain painting"
		return
	if _shots_dir.is_empty():
		return
	# Screenshots at fixed frames: all off, then all on at three moments (the clock keeps running).
	if _frame == 30:
		for l in _layers:
			l.visible = false
		_shot("off")
	elif _frame == 34:
		for l in _layers:
			l.visible = true
		_shot("on_a")
	elif _frame == 90:
		_shot("on_b")
	elif _frame == 160:
		_shot("on_c")
		get_tree().quit()


func _shot(tag: String) -> void:
	DirAccess.make_dir_recursive_absolute(_shots_dir)
	get_viewport().get_texture().get_image().save_png(_shots_dir.path_join("%s.png" % tag))
