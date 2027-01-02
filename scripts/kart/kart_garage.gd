class_name KartGarage
extends CanvasLayer
## Inside Tad Fairweather's garage (THE-361): the kart turns on a stand with Pip sat in it, and he picks a body, wheels, an exhaust, one
## silly thing and a colour out of what he has been given (KartParts). Up and down pick which, left and right change it, Talk is done, Fart
## tries the engine. Nothing is kept until he is done. It is a small world of its own (a SubViewport), so any scene can open one: add it, wait for `closed`.
## The boat and the plane are TadHome, and Tad is by his bench. On later visits he has something to say about what is there to be seen.

signal closed
signal rest                          ## he has picked his bed: till night, or till morning (KartTown.rest)

const LINES := "res://lines/tad.txt"
const ROWS: Array[String] = ["body", "wheels", "exhaust", "top", "colour"]
const MET := "tad_met"               ## flags
const SHOWN_ROUND := "tad_garage"
const DRIFT := "tad_drift"         ## Tad has taught the hop and drift
const HOLD_TOLD := "tad_hold_told"   ## Tad has said how to hold one in
const HOP_AT := "tad_hop_at"       ## how many races for a cousin he had finished when Tad taught him
const SEAT := "tad_seat"
const MEASURED := "tad_measured"      ## Pip has been measured for "a shelf" (dv_tad_measure); whoever plays Day 1 sets these two
const BED := "tad_bed"               ## and given his bed (dv_tad_bed)
const LOOKED := "tad_sheet"            ## he has asked what is under the sheet
const LAMPS := "tad_lamps"             ## Tad has admired Firefly
const NAMED := "tad_plane"             ## and said what the plane is called
const STAND := Vector3(1.05, 0.22, 0.0)
const TAD_AT := Vector3(2.75, 0, -1.15)
const LOOKING_AT := Vector3(0.2, 0.22, 0.05)   ## where Pip stands to look at the seat: on the stand, beside it
const EYE := Vector3(0.1, 1.65, 3.8)
const LOOK := Vector3(0.1, 0.66, 0.0)
const GUARD := 0.3                   ## seconds before a press counts, so that the one that opened it doesn't

var build := {}
var row := 0
var busy := false                    ## somebody is talking
var not_yet: Array[String] = []      ## talks he keeps for later
var quick := false                   ## for tests: conversations are over at once
var said := ""                       ## the last of Tad's conversations or lines, by name
var kart: KartModel
var _looking: KartPip                 ## Pip, out of the kart to look at the seat
var _was_off := false
var _body := KartBody.new()          ## what the kart thinks it is doing: a boost, a drift
var _turn := 0.6
var _show := 0.0                     ## seconds of showing off left
var _age := 0.0
var home: TadHome                    ## the inside of the boat, and the plane
var _world: Node3D
var _stand: Node3D
var _cam: Camera3D
var _close := 0.0                    ## how far the camera has gone in on the seat
var _want_close := 0.0
var _face_in := 0.0                   ## how far the camera has gone in on Pip's face, 0 to 1
var _to_camera := false   ## he says it straight down the lens
var _want_face := 0.0
var tad: Tad
var _tap := 0.0                      ## seconds his mouth goes on
var _says := false
var _aim: Array[Vector3] = []        ## a talk about something in the room: where the camera stands, and what it looks at
var _cloud: CPUParticles3D
var _nav := MenuNav.new()
var dusk := false             ## the light has gone outside. Set before it is in the scene
var _window: UIWindow
var _caption: UIWindow
var _words: Label
var _arm: LitArm
var _keys: Label
var _keys_text := ""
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
	var first: bool = GameState.get_flag(SHOWN_ROUND) != true
	if first:
		GameState.set_flag(SHOWN_ROUND)
		await _talk("dv_tad_garage")
		if not is_inside_tree():
			return
	match lesson_due(KartMemory.recall()):
		"hop":
			GameState.set_flag(DRIFT)
			GameState.set_flag(HOP_AT, KartMemory.recall().sided)
			await _talk("dv_tad_race_word")
			if is_inside_tree():
				await _talk("dv_tad_hop")
			return
		"seat":
			await _talk("dv_tad_catching_up")
			if is_inside_tree():
				await _explain_the_seat()
			if is_inside_tree():
				await _explain_holding()
			return
	if GameState.get_flag(SEAT) == true and GameState.get_flag(HOLD_TOLD) != true:   # had the seat before there was holding
		await _explain_holding()
		return
	if first:
		return
	if shelf_so_far() == TadHome.Bed.SHEET and GameState.get_flag(LOOKED) != true and not not_yet.has("dv_tad_sheet"):
		await _about("dv_tad_sheet", LOOKED, Vector3(-0.4, 1.35, -1.5), Vector3(-3.5, 0.55, -4.1))
	elif GameState.get_flag(LAMPS) != true and not not_yet.has("dv_tad_firefly"):
		await _about("dv_tad_firefly", LAMPS, Vector3(-1.9, 2.2, -1.2), Vector3(1.3, 1.25, -5.4))
	elif GameState.get_flag(NAMED) != true and not not_yet.has("dv_tad_2"):
		await _about("dv_tad_2", NAMED, Vector3(-1.9, 1.5, -2.6), Vector3(1.0, 1.25, -5.8))
	if is_inside_tree():
		_line("dv_tad_garage")


## A few words about something in the room, once, with the camera on it.
func _about(id: String, flag: String, eye: Vector3, at: Vector3) -> void:
	GameState.set_flag(flag)
	_aim = [eye, at]
	await _talk(id)
	_aim = []


# --- Choosing -----------------------------------------------------------------------------------------------------------------------------

func pick_row(by: int) -> void:
	row = posmod(row + by, ROWS.size() + (1 if has_bed() else 0))
	Feel.rumble(&"tick")
	_tell()


## The next thing he owns in this row, either way round.
func change(by: int) -> void:
	if on_bed():
		return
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


## What Tad has to show him next, if he is home: "hop" (and the drift) once a race for a cousin is finished, then "seat"
## (the big ones) once another is finished after that; "" nothing yet, or nothing left. Winning doesn't come into it.
static func lesson_due(memory: KartMemory) -> String:
	if memory.sided < 1 or GameState.get_flag(SEAT) == true:
		return ""
	if GameState.get_flag(DRIFT) != true:
		return "hop"
	var at: Variant = GameState.get_flag(HOP_AT)
	return "seat" if memory.sided > int(at if at != null else 0) else ""


## Is there a bed of his own to rest in? Not while an evening is waiting: Tad has supper on, and that ends in bed.
func has_bed() -> bool:
	return not dusk and shelf_so_far() == TadHome.Bed.MADE


func on_bed() -> bool:
	return row == ROWS.size()


## Keeps this kart, and rests till night, or till morning.
func rest_in_bed() -> void:
	if busy or not has_bed():
		return
	KartParts.keep(build)
	rest.emit()


## Keeps this kart and goes.
func finish() -> void:
	if busy:
		return
	KartParts.keep(build)
	closed.emit()


func leave() -> void:
	if not busy:
		closed.emit()


func try_engine() -> void:
	if busy:
		return
	if GameState.get_flag(SEAT) != true:
		await _talk("dv_tad_engine_not_yet")
		return
	_roar()
	_line("dv_tad_seat_again")


func _explain_the_seat() -> void:
	GameState.set_flag(SEAT)
	_get_out(true)
	_want_close = 1.0
	await _talk("dv_tad_seat", func(text: String) -> void:
		if text.begins_with("(Pip farts"):
			_get_out(false)
			_want_close = 0.0
			_roar())
	_get_out(false)
	_want_close = 0.0


## Straights good, bends bad.
func _explain_holding() -> void:
	GameState.set_flag(HOLD_TOLD)
	await _talk("dv_tad_seat_hold", _act_holding)
	_want_face = 0.0
	if kart != null:
		kart.pip.act = &""
		kart.pip.act_strain = 0.0


## The camera goes in on his face while he holds it in, and again for his one bit of wisdom (the user, 2027-01-01).
func _act_holding(text: String) -> void:
	var holds := text.begins_with("(Pip holds it in") or text.begins_with("Pip, you've stopped") or text.begins_with("I can't do BOTH")
	var crazy := text.begins_with("Crazy. Not STUPID")
	_want_face = 1.0 if holds or crazy else 0.0
	_to_camera = crazy
	kart.pip.act = &"strain" if holds else &"wry" if crazy else &""
	kart.pip.act_strain = 0.85 if holds else 0.0


## Out of the kart and stood beside the seat to look in it, or back at the wheel.
func _get_out(out: bool) -> void:
	kart.pip.visible = not out
	if out and _looking == null:
		_looking = KartPip.new()
		_looking.standing = true
		_looking.position = LOOKING_AT
		_looking.rotation.y = atan2(STAND.x - LOOKING_AT.x, STAND.z - LOOKING_AT.z)
		_world.add_child(_looking)
	if _looking != null:
		_looking.visible = out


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
	_face_in = move_toward(_face_in, _want_face, delta * 2.6)
	if _close <= 0.0 and _want_face <= 0.0:
		_turn = wrapf(_turn + delta * 0.55, -PI, PI)
	else:
		_turn = lerp_angle(_turn, 2.6, minf(delta * 5.0, 1.0))
	kart.follow(_body, sin(_age * 5.0) * 0.6 if _show > 0.0 else 0.0, 0.0, 0.0, delta)
	_stand.rotation.y = _turn
	var k := smoothstep(0.0, 1.0, _close)
	var at := EYE.lerp(STAND + Vector3(0.15, 1.65, 1.15), k)
	_cam.transform = Transform3D(Basis.IDENTITY, at).looking_at(LOOK.lerp(STAND + Vector3(0.0, 0.25, 0.0), k), Vector3.UP)
	if _face_in > 0.0:
		var face := kart.pip.face_at()
		var ahead := kart.pip.global_basis.z.normalized()
		var side := kart.pip.global_basis.x.normalized()
		# a touch to one side, and low in the frame's top half: the box has the bottom
		var close := Transform3D(Basis.IDENTITY, face + ahead * (1.25 if _to_camera else 1.15) + side * (0.22 if _to_camera else 0.7) + Vector3(0.0, 0.62 if _to_camera else 0.32, 0.0)) \
				.looking_at(face + Vector3(0.0, -0.13, 0.0), Vector3.UP)
		_cam.transform = _cam.transform.interpolate_with(close, smoothstep(0.0, 1.0, _face_in))
	_tap = maxf(_tap - delta, 0.0)
	if (_tap > 0.0) != _says:
		_says = _tap > 0.0
		tad.play_clip("talk" if _says else "idle")
	if _aim.size() == 2:
		_cam.transform = Transform3D(Basis.IDENTITY, _aim[0]).looking_at(_aim[1], Vector3.UP)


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
		if on_bed():
			rest_in_bed()
		else:
			finish()
	elif _age > GUARD and MenuNav.is_back(event):
		get_viewport().set_input_as_handled()
		leave()
	elif _age > GUARD and event.is_action_pressed("fart") and not event.is_echo():
		get_viewport().set_input_as_handled()
		try_engine()


func _build_words() -> void:
	_window = _plate(Rect2(70, 70, 760, 700))
	_label(_window, "Tad's garage", 52, Rect2(40, 26, 680, 70), "gold").add_theme_font_override("font", UIStyle.sign_font("place"))
	var count := ROWS.size() + (1 if has_bed() else 0)
	var apart := 94 if count > ROWS.size() else 112
	for i in count:
		var y := 120 + i * apart
		var called: String = "Pip's bed" if i == ROWS.size() else "Colour" if ROWS[i] == "colour" else (KartParts.kinds()[i] as Dictionary)["name"]
		_names.append(_label(_window, called, 30, Rect2(84, y, 360, 40), "dim"))
		_counts.append(_label(_window, "", 28, Rect2(420, y, 300, 40), "dim", HORIZONTAL_ALIGNMENT_RIGHT))
		_values.append(_label(_window, "", 42, Rect2(84, y + 38, 640, 60)))
	_arm = LitArm.new()
	_window.get_child(0).add_child(_arm)
	_caption = _plate(Rect2(70, 800, 1780, 150))
	_words = _label(_caption, "", 38, Rect2(40, 20, 1700, 112))
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.visible = false
	var done := _done_name()
	var pad := not Input.get_connected_joypads().is_empty()
	var fart := "Fart" if _on_a_phone() else GameSettings.binding_name(&"fart", pad)
	_keys_text = "Up and down: which part    Left and right: change it    %s: try the engine    %s: " % [fart, done]
	_keys = _label(self, _keys_text + "keep this kart", 32, Rect2(70, 975, 1780, 50))
	_keys.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.05, 0.9))
	_keys.add_theme_constant_override("outline_size", 10)


func _done_name() -> String:
	if _on_a_phone():
		return "Done"
	return GameSettings.pad_button_name(JOY_BUTTON_A) if not Input.get_connected_joypads().is_empty() else GameSettings.binding_name(&"talk", false)


func _tell() -> void:
	_keys.text = _keys_text + ("rest" if on_bed() else "keep this kart")
	if has_bed():
		var i := ROWS.size()
		if on_bed():
			_arm.lay(Rect2(_values[i].position - Vector2(44, 4), Vector2(676, 60)))
		_values[i].text = "Rest till morning" if TadDay.late() else "Rest till night"
		_values[i].add_theme_color_override("font_color", UIStyle.colour("text"))
		_names[i].add_theme_color_override("font_color", UIStyle.colour("text" if on_bed() else "dim"))
	for i in ROWS.size():
		var parts := KartParts.all_of(ROWS[i])
		var have := parts.filter(KartParts.owns).size()
		var on := i == row
		if on:
			_arm.lay(Rect2(_values[i].position - Vector2(44, 4), Vector2(676, 60)))
		var called: String = KartParts.part(ROWS[i], build[ROWS[i]])["name"]
		_values[i].text = "<  %s  >" % called if on and have > 1 else called
		_values[i].add_theme_color_override("font_color", UIStyle.colour("text"))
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
	l.position = rect.position - (Vector2(pad, pad * UIStyle.PAD_TALL) if parent is UIWindow else Vector2.ZERO)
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
	sub.screen_space_aa = get_viewport().screen_space_aa
	holder.add_child(sub)
	_world = Node3D.new()
	sub.add_child(_world)
	home = TadHome.new()
	_world.add_child(home)
	home.make_bed(shelf_so_far())
	if dusk:
		home.dusk()
	elif TadDay.late():
		home.dusk(true)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_world.add_child(_cam)
	_cam.make_current()
	_stand_tad()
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


## "The shelf": under its sheet once he has measured Pip for it, and Pip's own bed from the first night on (lines/tad.txt, Day 1).
static func shelf_so_far() -> TadHome.Bed:
	if GameState.get_flag(BED) == true:
		return TadHome.Bed.MADE
	return TadHome.Bed.SHEET if GameState.get_flag(MEASURED) == true else TadHome.Bed.NONE


## Him, by his bench, across the kart from the door.
func _stand_tad() -> void:
	tad = Tad.new()
	tad.position = TAD_AT
	tad.rotation.y = -0.45
	_world.add_child(tad)
