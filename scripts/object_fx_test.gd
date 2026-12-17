extends Node2D

## Test scene for per-object motion effects (docs/recipes/object-effects.md): the Pond Square painting with five
## ObjectFxLayer nodes over it, one per kind of object (water, trees, lanterns, awning, grass).
## Keys: 1 to 5 toggle a layer, 0 all layers off/on (compare with the plain painting), T swaps the trees between
## shiver-and-tilt and wind ripples through the inner leaves, Space pauses, [ and ] slow down/speed up.
## Run: godot --path . res://scenes/object_fx_test.tscn
## Flags after `--`: `--ripple` trees start on ripples, `--demo` 2 s plain then effects (for --write-movie),
## `--amp=0` layers with no movement (must reproduce the painting exactly), `--shots=<dir>` save screenshots and quit.

const DIR := "res://assets/tests/object_fx/"
const KINDS := ["water", "tree", "lantern", "awning", "grass"]
const KIND_EFFECT := [
	ObjectFxLayer.Kind.WATER, ObjectFxLayer.Kind.FOLIAGE, ObjectFxLayer.Kind.LANTERN,
	ObjectFxLayer.Kind.CLOTH, ObjectFxLayer.Kind.GRASS,
]

var _layers: Array[ObjectFxLayer] = []
var _all_on := true
var _speed_mul := 1.0
var _paused := false
var _label: Label
var _shots_dir := ""
var _frame := 0
var _ripple := false
var _demo := false
var _amp_mul := 1.0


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
		elif a.begins_with("--shots="):
			_shots_dir = a.substr(8)
	var base := Sprite2D.new()
	base.name = "Background"
	base.texture = load(DIR + "painting.jpg") as Texture2D
	base.centered = false
	add_child(base)
	for i in KINDS.size():
		var l := ObjectFxLayer.new()
		l.name = String(KINDS[i]).capitalize()
		l.kind = ObjectFxLayer.Kind.CANOPY if _ripple and KINDS[i] == "tree" else KIND_EFFECT[i]
		l.mask = load(DIR + "mask_%s.png" % KINDS[i]) as Texture2D
		if KINDS[i] == "lantern":
			l.halo = load(DIR + "halo_lantern.png") as Texture2D
		if _amp_mul != 1.0:
			# amp 0 / glint 0 check: the preset is overridden with a scaled copy
			l.amp = 0.0
			l.glint = 0.0
		add_child(l)
		_layers.append(l)
	_label = Label.new()
	_label.position = Vector2(8, 4)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	_refresh()


func _refresh() -> void:
	var names := PackedStringArray()
	for i in _layers.size():
		names.append("%d %s %s" % [i + 1, KINDS[i], "on" if _layers[i].visible else "off"])
	_label.text = "  |  ".join(names)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var code := (event as InputEventKey).keycode
	if code >= KEY_1 and code <= KEY_5:
		_layers[code - KEY_1].visible = not _layers[code - KEY_1].visible
	elif code == KEY_0:
		_all_on = not _all_on
		for l in _layers:
			l.visible = _all_on
	elif code == KEY_T:
		var t := _layers[1]
		t.kind = ObjectFxLayer.Kind.FOLIAGE if t.kind == ObjectFxLayer.Kind.CANOPY else ObjectFxLayer.Kind.CANOPY
	elif code == KEY_SPACE:
		_paused = not _paused
		_apply_speed()
	elif code == KEY_BRACKETLEFT or code == KEY_BRACKETRIGHT:
		_speed_mul *= 0.7 if code == KEY_BRACKETLEFT else 1.4
		_apply_speed()
	_refresh()


func _apply_speed() -> void:
	for l in _layers:
		var preset: Array = ObjectFxLayer.PRESETS[l.kind]
		l.speed = 0.0 if _paused else float(preset[1]) * _speed_mul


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
