class_name KartGarage
extends CanvasLayer
## Inside Tad Fairweather's garage (THE-361): the kart turns on a stand with Pip sat in it, and he picks a body, wheels, an exhaust, one
## silly thing and a colour out of what he has been given (KartParts). Up and down pick which, left and right change it, Talk is done, Fart
## tries the engine. Nothing is kept until he is done. It is a small world of its own (a SubViewport), so any scene can open one: add it, wait for `closed`.
## Stand-ins until Tad has a model (THE-362): he is under his plane with his feet sticking out, and the plane is boxes.

signal closed

const LINES := "res://lines/tad.txt"
const ROWS: Array[String] = ["body", "wheels", "exhaust", "top", "colour"]
const MET := "tad_met"               ## flags
const SHOWN_ROUND := "tad_garage"
const SEAT := "tad_seat"
const STAND := Vector3(1.05, 0.22, 0.0)
const EYE := Vector3(0.1, 1.65, 3.8)
const LOOK := Vector3(0.1, 0.66, 0.0)
const GUARD := 0.3                   ## seconds before a press counts, so that the one that opened it doesn't
const PLANE := Color("9c3b2c")
const GREENS := Color("4a5a3c")

var build := {}
var row := 0
var busy := false                    ## somebody is talking
var quick := false                   ## for tests: conversations are over at once
var said := ""                       ## the last of Tad's conversations or lines, by name
var kart: KartModel
var _was_off := false
var _body := KartBody.new()          ## what the kart thinks it is doing: a boost, a drift
var _turn := 0.6
var _show := 0.0                     ## seconds of showing off left
var _age := 0.0
var _world: Node3D
var _stand: Node3D
var _cam: Camera3D
var _close := 0.0                    ## how far the camera has gone in on the seat
var _want_close := 0.0
var _feet: Array[Node3D] = []
var _tap := 0.0
var _cloud: CPUParticles3D
var _nav := MenuNav.new()
var _window: UIWindow
var _caption: UIWindow
var _words: Label
var _keys: Label
var _values: Array[Label] = []
var _names: Array[Label] = []
var _counts: Array[Label] = []
var _touch_names := {}


func _ready() -> void:
	layer = 40
	build = KartParts.build()
	_was_off = get_viewport().disable_3d
	get_viewport().disable_3d = true   # nobody sees the town meanwhile
	_build_world()
	_build_words()
	add_child(_nav)
	_nav.moved.connect(func(dir: Vector2i, _again: bool) -> void:
		if busy or _age < GUARD:
			return
		if dir.y != 0:
			pick_row(dir.y)
		else:
			change(dir.x))
	_name_touch(true)
	_put_kart()
	_tell()
	_welcome()


func _exit_tree() -> void:
	get_viewport().disable_3d = _was_off
	_name_touch(false)


## The first time, Tad says who he is and what all this is. After that it is only a line under the kart.
func _welcome() -> void:
	if GameState.get_flag(MET) != true:
		GameState.set_flag(MET)
		await _talk("dv_tad")
	if not is_inside_tree():
		return
	if GameState.get_flag(SHOWN_ROUND) != true:
		GameState.set_flag(SHOWN_ROUND)
		await _talk("dv_tad_garage")
	else:
		_line("dv_tad_garage")


# --- Choosing -----------------------------------------------------------------------------------------------------------------------------

func pick_row(by: int) -> void:
	row = posmod(row + by, ROWS.size())
	Feel.rumble(&"tick")
	_tell()


## The next thing he owns in this row, either way round.
func change(by: int) -> void:
	var kind := ROWS[row]
	var have := KartParts.all_of(kind).filter(KartParts.owns)
	var at := 0
	for i in have.size():
		if have[i]["id"] == build[kind]:
			at = i
	var to: Dictionary = have[posmod(at + by, have.size())]
	if to["id"] == build[kind]:
		return
	build[kind] = to["id"]
	Feel.rumble(&"tick")
	_put_kart()
	_show_off(kind)
	_tell()
	if to.get("say", "") != "":
		_line(to["say"])


## Keeps this kart and goes. The first one he builds has a hole in the seat that needs explaining.
func finish() -> void:
	if busy:
		return
	KartParts.keep(build)
	if GameState.get_flag(SEAT) != true:
		await _explain_the_seat()
		if not is_inside_tree():
			return
	closed.emit()


func leave() -> void:
	if not busy:
		closed.emit()


func try_engine() -> void:
	if busy:
		return
	if GameState.get_flag(SEAT) != true:
		await _explain_the_seat()
		return
	_roar()
	_line("dv_tad_seat_again")


func _explain_the_seat() -> void:
	GameState.set_flag(SEAT)
	kart.pip.visible = false   # he has got out to look
	_want_close = 1.0
	await _talk("dv_tad_seat", func(text: String) -> void:
		if text.begins_with("(Pip farts"):
			kart.pip.visible = true
			_want_close = 0.0
			_roar())
	kart.pip.visible = true
	_want_close = 0.0


# --- The kart -------------------------------------------------------------------------------------------------------------------------------

func _put_kart() -> void:
	if kart != null:
		kart.queue_free()
	kart = KartModel.new()
	kart.build = build.duplicate()
	kart.rang.connect(func(hard: float) -> void: _sound(kart.bell, linear_to_db(clampf(hard, 0.2, 1.0)) - 8.0))
	_stand.add_child(kart)
	kart._shadow.visible = false


## What he has just put on does its thing.
func _show_off(kind: String) -> void:
	kart.thump(0.7)
	match kind:
		"exhaust": _roar()
		"top", "wheels": _show = 1.6
		_: pass
	if kind == "top":
		_body.boost = 0.35


func _roar() -> void:
	_body.boost = 0.8
	kart.thump(1.0)
	var stream := PipSounds.fart_stream()
	if stream != null:
		_sound(stream, -3.0, float(kart.voice["pitch"]))
	if kart.voice["wave"] != null:
		_sound(kart.voice["wave"], -9.0)
	Feel.rumble(&"fart")
	_cloud.restart()
	_cloud.emitting = true


func _process(delta: float) -> void:
	_age += delta
	_show = maxf(_show - delta, 0.0)
	_body.boost = maxf(_body.boost - delta, 0.0)
	_body.drift = 1 if _show > 0.0 else 0
	_body.speed = 7.0 if _show > 0.0 else 0.0
	_close = move_toward(_close, _want_close, delta * 1.8)
	if _close <= 0.0:
		_turn = wrapf(_turn + delta * 0.55, -PI, PI)
	else:
		_turn = lerp_angle(_turn, 2.6, minf(delta * 5.0, 1.0))
	kart.follow(_body, sin(_age * 5.0) * 0.6 if _show > 0.0 else 0.0, 0.0, 0.0, delta)
	_stand.rotation.y = _turn
	var k := smoothstep(0.0, 1.0, _close)
	var at := EYE.lerp(STAND + Vector3(0.15, 1.65, 1.15), k)
	_cam.transform = Transform3D(Basis.IDENTITY, at).looking_at(LOOK.lerp(STAND + Vector3(0.0, 0.25, 0.0), k), Vector3.UP)
	_tap = maxf(_tap - delta, 0.0)
	for i in _feet.size():
		_feet[i].rotation.x = sin(_age * 11.0 + i * 2.0) * 0.16 if _tap > 0.0 else 0.0


# --- Talking ------------------------------------------------------------------------------------------------------------------------------------

## One of Tad's lines, under the kart, with nothing to press.
func _line(id: String) -> void:
	said = id
	var lines := DialogueBox.load_conversation(id, LINES)
	_words.text = lines[0]["text"] if not lines.is_empty() else ""
	_caption.visible = _words.text != ""
	_tap = 1.2


func _talk(id: String, on_line := Callable()) -> void:
	said = id
	if quick:
		if on_line.is_valid():
			for l in DialogueBox.load_conversation(id, LINES):
				on_line.call(l["text"])
		return
	var box := DialogueBox.open(get_tree(), id, false, LINES)
	if box == null:
		return
	busy = true
	_window.visible = false
	_caption.visible = false
	_keys.visible = false
	var show := func(i: int) -> void:
		_tap = 1.5 if box.speaker_at(i) == "Tad" else 0.0
		if on_line.is_valid():
			on_line.call(box.text_at(i))
	box.line_shown.connect(show)
	show.call(0)
	await box.finished
	if not is_inside_tree():
		return
	busy = false
	_age = 0.0
	_nav.rest()
	_window.visible = true
	_keys.visible = true
	_words.text = ""


func _unhandled_input(event: InputEvent) -> void:
	if busy:
		return
	if _nav.feed(event):
		get_viewport().set_input_as_handled()
	elif _age > GUARD and MenuNav.is_pick(event):
		get_viewport().set_input_as_handled()
		finish()
	elif _age > GUARD and MenuNav.is_back(event):
		get_viewport().set_input_as_handled()
		leave()
	elif _age > GUARD and event.is_action_pressed("fart") and not event.is_echo():
		get_viewport().set_input_as_handled()
		try_engine()


func _build_words() -> void:
	_window = _plate(Rect2(70, 70, 760, 700))
	_label(_window, "Tad's garage", 52, Rect2(40, 26, 680, 70), "gold")
	for i in ROWS.size():
		var y := 120 + i * 112
		var called: String = "Colour" if ROWS[i] == "colour" else (KartParts.kinds()[i] as Dictionary)["name"]
		_names.append(_label(_window, called, 30, Rect2(40, y, 400, 40), "dim"))
		_counts.append(_label(_window, "", 28, Rect2(420, y, 300, 40), "dim", HORIZONTAL_ALIGNMENT_RIGHT))
		_values.append(_label(_window, "", 42, Rect2(40, y + 38, 680, 60)))
	_caption = _plate(Rect2(70, 800, 1780, 150))
	_words = _label(_caption, "", 38, Rect2(40, 20, 1700, 112))
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.visible = false
	var pad := not Input.get_connected_joypads().is_empty()
	var done := "Done" if _on_a_phone() else GameSettings.pad_button_name(JOY_BUTTON_A) if pad else GameSettings.binding_name(&"talk", false)
	var fart := "Fart" if _on_a_phone() else GameSettings.binding_name(&"fart", pad)
	_keys = _label(self, "Up and down: which part    Left and right: change it    %s: try the engine    %s: keep this kart" % [fart, done], 32, Rect2(70, 975, 1780, 50))
	_keys.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	_keys.add_theme_constant_override("outline_size", 10)


func _tell() -> void:
	for i in ROWS.size():
		var parts := KartParts.all_of(ROWS[i])
		var have := parts.filter(KartParts.owns).size()
		var on := i == row
		var called: String = KartParts.part(ROWS[i], build[ROWS[i]])["name"]
		_values[i].text = "<  %s  >" % called if on and have > 1 else called
		_values[i].add_theme_color_override("font_color", UIStyle.colour("gold" if on else "text"))
		_names[i].add_theme_color_override("font_color", UIStyle.colour("text" if on else "dim"))
		_counts[i].text = "%d of %d found" % [have, parts.size()] if have < parts.size() else ""


func _plate(rect: Rect2) -> UIWindow:
	var w := UIWindow.new()
	w.position = rect.position
	w.custom_minimum_size = rect.size
	w.size = rect.size
	w.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(w)
	var inside := Control.new()   # a PanelContainer lays out its children; this one doesn't
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	w.add_child(inside)
	return w


func _label(parent: Node, text: String, font_size: int, rect: Rect2, colour := "text", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UIStyle.label(text, font_size, colour)
	UIStyle.menu_font_on(l)
	var pad := UIStyle.window_padding()
	l.position = rect.position - (Vector2(pad, pad * 0.75) if parent is UIWindow else Vector2.ZERO)
	l.size = rect.size
	l.horizontal_alignment = align
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(parent.get_child(0) if parent is UIWindow else parent).add_child(l)
	return l


static func _on_a_phone() -> bool:
	return OS.has_feature("mobile") and Input.get_connected_joypads().is_empty()


func _name_touch(on: bool) -> void:
	for t in get_tree().root.find_children("*", "TouchControls", true, false):
		for b: Dictionary in (t as TouchControls).buttons:
			if on and b["action"] == &"talk":
				_touch_names[b] = b["label"]
				b["label"] = "Done"
			elif not on and _touch_names.has(b):
				b["label"] = _touch_names[b]
		(t as TouchControls)._canvas.queue_redraw()


func _sound(stream: AudioStream, volume_db: float, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.bus = GameSettings.bus("Effects")
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


# --- The inside of an upturned boat ------------------------------------------------------------------------------------------------------------------

const HALF := 4.4
const HIGH := 4.3
const NEAR := 5.5
const FAR := -9.5

func _build_world() -> void:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(holder)
	var sub := SubViewport.new()
	sub.own_world_3d = true
	sub.handle_input_locally = false
	sub.msaa_3d = get_viewport().msaa_3d
	holder.add_child(sub)
	_world = Node3D.new()
	sub.add_child(_world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f3e6c2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f1dfc8")
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 32, 0)
	sun.light_color = Color("ffe9c4")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 16.0
	_world.add_child(sun)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_world.add_child(_cam)
	_cam.make_current()
	_shell()
	_plane()
	_clutter()
	var post := Node3D.new()   # what the kart stands on
	post.position = Vector3(STAND.x, 0, STAND.z)
	_world.add_child(post)
	KartModel._drum(post, 1.18, 0.2, Vector3(0, 0.1, 0), KartModel.WOOD)
	KartModel._drum(post, 1.1, 0.04, Vector3(0, 0.2, 0), KartModel.PALE_WOOD)
	KartModel._melt(post)
	_stand = Node3D.new()
	_stand.position = STAND
	_world.add_child(_stand)
	_cloud = KartGame._puff(Color(0.62, 0.78, 0.25, 0.7), 22, 0.9, 0.18)
	_cloud.one_shot = true
	_cloud.explosiveness = 0.3
	_cloud.position = Vector3(0, 0.45, -1.0)
	_stand.add_child(_cloud)


func _arch(a: float, out: float, z: float) -> Vector3:
	return Vector3(-cos(a) * (HALF + out), pow(sin(a), 0.75) * (HIGH + out), z)


func _shell() -> void:
	var hull := Node3D.new()
	_world.add_child(hull)
	const PLANKS := 16
	for k in PLANKS:
		var a := PI * k / PLANKS
		var b := PI * (k + 1) / PLANKS
		var rows: Array[PackedVector3Array] = [PackedVector3Array([_arch(b, -0.05, FAR), _arch(b, -0.05, NEAR)]), PackedVector3Array([_arch(a, 0, FAR), _arch(a, 0, NEAR)])]
		KartModel._loft(hull, rows, Color("6e4a37") if k % 2 == 0 else Color("7c5540"), false)
	var z := FAR + 0.3
	while z < NEAR:   # her ribs
		for k in 12:
			var a := _arch(PI * k / 12.0, -0.12, z)
			var b := _arch(PI * (k + 1) / 12.0, -0.12, z)
			var rib := KartModel._box(hull, Vector3(0.2, 0.2, a.distance_to(b) + 0.06), (a + b) * 0.5, Color("553728"))
			rib.basis = Basis.looking_at(b - a, Vector3.BACK)
		z += 1.7
	for i in 18:
		KartModel._box(hull, Vector3(0.49, 0.1, NEAR - FAR), Vector3(-4.25 + i * 0.5, -0.05, (NEAR + FAR) * 0.5), Color("8a6a4c") if i % 2 == 0 else Color("937354"))
	KartModel._melt(hull)
	(hull.get_child(-1) as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # the light comes through her
	# the open end, and the mudflats beyond
	var out := Node3D.new()
	_world.add_child(out)
	KartModel._box(out, Vector3(40, 0.1, 14), Vector3(0, -0.12, FAR - 7.2), Color("a08a68"))
	KartModel._box(out, Vector3(60, 0.1, 10), Vector3(0, -0.10, FAR - 18), Color("b9c4ae"))
	for i in 7:
		KartModel._box(out, Vector3(1.4 + i % 3, 1.0 + (i * 5) % 4 * 0.5, 1.0), Vector3(-10 + i * 3.4, 0.5, FAR - 23), Color("c9b594"))
	KartModel._melt(out)
	((out.get_child(-1) as MeshInstance3D).material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


## The Second Opinion, in boxes until she has a model, and whoever is under her.
func _plane() -> void:
	var p := Node3D.new()
	p.position = Vector3(1.0, 0.0, -5.0)
	p.rotation.y = 0.5
	_world.add_child(p)
	var skin: Array[PackedVector3Array] = []
	for r: Array in [[1.75, 0.30], [1.70, 0.44], [1.1, 0.52], [0.0, 0.52], [-1.4, 0.36], [-2.6, 0.16]]:
		skin.append(KartModel._ring(Vector3(0, 1.35 + (0.12 if r[0] < -1.0 else 0.0), r[0]), Vector3.FORWARD, Vector3.RIGHT, r[1], 12))
	KartModel._loft(p, skin, PLANE)
	KartModel._drum(p, 0.30, 0.08, Vector3(0, 1.35, 1.76), KartModel.IRON).rotation.x = PI / 2.0
	KartModel._box(p, Vector3(5.6, 0.09, 0.95), Vector3(0, 2.45, 0.75), PLANE)
	KartModel._box(p, Vector3(5.0, 0.09, 0.9), Vector3(0, 0.98, 0.6), PLANE)
	for side: float in [-1.0, 1.0]:
		KartModel._box(p, Vector3(0.5, 0.1, 0.97), Vector3(side * 2.2, 2.45, 0.75), KartModel.CREAM)
		for z: float in [0.4, 1.0]:
			KartModel._box(p, Vector3(0.05, 1.45, 0.05), Vector3(side * 1.9, 1.7, z), KartModel.PALE_WOOD)
			KartModel._box(p, Vector3(0.05, 0.75, 0.05), Vector3(side * 0.4, 2.1, z), KartModel.PALE_WOOD)
		KartModel._drum(p, 0.32, 0.12, Vector3(side * 0.75, 0.32, 0.95), KartModel.DARK).rotation.z = PI / 2.0
		KartModel._box(p, Vector3(0.06, 0.8, 0.06), Vector3(side * 0.6, 0.65, 0.95), KartModel.IRON).rotation.z = side * -0.35
	KartModel._box(p, Vector3(1.7, 0.06, 0.5), Vector3(0, 1.5, -2.45), PLANE)
	KartModel._box(p, Vector3(0.06, 0.8, 0.5), Vector3(0, 1.9, -2.5), KartModel.CREAM)
	KartModel._ball(p, 0.13, Vector3(0, 1.35, 1.85), KartModel.BRASS)
	KartModel._box(p, Vector3(0.16, 2.1, 0.05), Vector3(0, 1.35, 1.9), KartModel.PALE_WOOD).rotation.z = 0.5
	KartModel._melt(p)
	# Tad: two yellow legs in turned-up trousers
	for side: float in [-1.0, 1.0]:
		var leg := Node3D.new()
		leg.position = Vector3(-0.5 + side * 0.19, 0.12, -2.55)
		_world.add_child(leg)
		var shin := KartModel._drum(leg, 0.05, 0.6, Vector3(0, 0, 0.35), Color("e0a13a"))
		shin.rotation.x = PI / 2.0
		var trouser := KartModel._drum(leg, 0.15, 0.7, Vector3(0, 0.03, -0.2), Color("7a5236"))
		trouser.rotation.x = PI / 2.0
		var cuff := KartModel._drum(leg, 0.17, 0.1, Vector3(0, 0.03, 0.15), Color("93694a"))
		cuff.rotation.x = PI / 2.0
		for toe: float in [-0.5, 0.0, 0.5]:
			var t := KartModel._box(leg, Vector3(0.07, 0.34, 0.07), Vector3(sin(toe) * 0.16, 0.05 + cos(toe) * 0.16, 0.66), Color("e0a13a"))
			t.rotation.z = -toe
		KartModel._box(leg, Vector3(0.07, 0.07, 0.16), Vector3(0, -0.02, 0.72), Color("e0a13a"))
		KartModel._melt(leg)
		_feet.append(leg)


## A heap of bits down both sides. None of them is a part he can win: those aren't here until he brings them.
func _clutter() -> void:
	var heap := Node3D.new()
	_world.add_child(heap)
	KartModel._box(heap, Vector3(0.9, 0.1, 3.4), Vector3(3.6, 0.95, -0.8), KartModel.PALE_WOOD)
	for z: float in [-2.3, 0.7]:
		KartModel._box(heap, Vector3(0.7, 0.95, 0.12), Vector3(3.6, 0.47, z), KartModel.WOOD)
	for i in 4:
		KartModel._drum(heap, 0.10 + 0.02 * (i % 2), 0.22 + 0.05 * (i % 3), Vector3(3.55, 1.12, -2.0 + i * 0.42), [GREENS, KartModel.CREAM, KartModel.IRON, PLANE][i])
	KartModel._box(heap, Vector3(0.45, 0.26, 0.6), Vector3(3.6, 1.13, 0.2), GREENS)
	for i in 5:
		var w := KartModel._drum(heap, 0.42 - i * 0.03, 0.2, Vector3(3.25, 0.1 + i * 0.2, 1.7), KartModel.DARK)
		w.rotation.y = i
		KartModel._drum(heap, 0.15, 0.21, Vector3(3.25, 0.1 + i * 0.2, 1.7), KartModel.CREAM)
	var prop := KartModel._box(heap, Vector3(0.16, 2.2, 0.07), Vector3(-3.35, 1.1, -2.6), KartModel.PALE_WOOD)
	prop.rotation = Vector3(0, 0.6, -0.28)
	for i in 3:
		KartModel._box(heap, Vector3(0.8, 0.6, 0.7), Vector3(-3.2 + 0.1 * i, 0.3 + (0.6 if i == 2 else 0.0), -4.2 + (i % 2) * 0.85), KartModel.WOOD if i % 2 == 0 else KartModel.PALE_WOOD).rotation.y = i * 0.3
	KartModel._melt(heap)
	for at: Vector3 in [Vector3(-1.6, 3.1, -2.2), Vector3(2.5, 2.9, -0.6), Vector3(-0.4, 3.3, -6.5)]:   # lamps on the ribs
		var lamp := Node3D.new()
		lamp.position = at
		_world.add_child(lamp)
		KartModel._box(lamp, Vector3(0.02, 1.0, 0.02), Vector3(0, 0.6, 0), KartModel.DARK)
		KartModel._drum(lamp, 0.12, 0.05, Vector3(0, 0.16, 0), KartModel.IRON)
		KartModel._melt(lamp)
		var glass := KartModel._ball(lamp, 0.13, Vector3.ZERO, Color("ffd98a"))
		(glass.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
