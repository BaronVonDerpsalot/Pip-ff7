class_name Poke
extends Node3D
## One silly thing to poke (THE-334): it does something the moment Talk is pressed, the joke moves on each time, and it changes
## nothing. This is what they share: words in the air over whoever says them, sounds, the count, and noticing a fart nearby.
## Each kind has a script of its own beside this one, and overrides `prompt`, `_build`, `_poked` and `_farted`.
## Which there are and where they stand: Pokes. Words: lines/pokes.txt. How to add one: docs/recipes/surprises.md.
## Flag: `poke_<kind>` counts the presses, wherever that kind stands.

const FILE := "res://lines/pokes.txt"
const SOUNDS := "res://assets/audio/pokes/%s.ogg"
const HEARS := 6.0               ## metres from which it notices the everyday fart
const FART_S := 0.8              ## after he squats
const LEAVES := 14.0             ## metres at which it stops talking to him
const PIP_UP := 1.75
const LIVELY_MS := 3000          ## after a press, before he may sit down where he is

static var _on_air: WeakRef      # whichever is speaking
static var _pressed_ms := -LIVELY_MS

var kind := ""
var id := ""
var mouth := Vector3(0.0, 1.8, 0.0)   ## where its words go, from its foot
var voice := "villager"          ## whose gibberish it borrows (assets/voice/presets.json)
var model: Node3D                ## what the district had already drawn there, when it is built on something

var _host: Node3D
var _farts := 0
var _run := 0                    # which chat is up: a newer one stops it
var _left := 0.0                 # of the line that is up
var _busy := false               # in the middle of something a press shouldn't interrupt
var _label := Label3D.new()
var _babble := Babble.new()


func _ready() -> void:
	_label.font_size = 40
	_label.pixel_size = 0.0068
	_label.width = 480.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.outline_size = 18
	_label.outline_modulate = Color("2a1a10")
	_label.top_level = true
	_label.visible = false
	_label.add_to_group(&"speech")
	add_child(_label)
	_babble.rank = SoundMix.Rank.REPLY
	add_child(_babble)
	_farts = int(_host.get("farts_let"))
	_build()


# --- What each kind writes for itself --------------------------------------------------------------------------

func prompt() -> String:
	return ""


## Its shapes.
func _build() -> void:
	pass


## Talk was pressed, for the `n`th time (from 1).
func _poked(_n: int) -> void:
	pass


## He let one off nearby, `size` times the everyday one.
func _farted(_size: float) -> void:
	pass


## Every frame.
func _tick(_delta: float) -> void:
	pass


# --- The rest ---------------------------------------------------------------------------------------------------

## Story3D's talk. It gives Pip straight back: whatever happens goes on by itself. A press while it is speaking hurries it along.
func talk(_box_top: bool) -> void:
	_pressed_ms = Time.get_ticks_msec()
	if _busy:
		return
	if speaking():
		_left = 0.0
		return
	_poked(_count("poke_" + kind))


func _count(flag: String) -> int:
	var n := int(GameState.get_flag(flag, 0)) + 1
	GameState.set_flag(flag, n)
	return n


func speaking() -> bool:
	return _label.visible


## Whether one of them is talking to Pip: Firefly and he keep quiet meanwhile.
static func on_air() -> bool:
	var p := _on_air.get_ref() as Poke if _on_air != null else null
	return p != null and p.speaking()


## Whether he is busy with one of them, so he doesn't lie down in the middle of it.
static func lively() -> bool:
	return on_air() or Time.get_ticks_msec() - _pressed_ms < LIVELY_MS


func pip() -> Node3D:
	return _host.pip_node()


func pip_away() -> float:
	return pip().global_position.distance_to(global_position) if pip() != null else INF


func _process(delta: float) -> void:
	_left -= delta
	_tick(delta)
	var let: int = _host.get("farts_let")
	if let != _farts:
		_farts = let
		var size: float = _host.get("fart_size")
		if pip_away() < HEARS * maxf(1.0, size) and not _host._story.busy and not _host._interior_open:
			_smell(size)
	if speaking() and (pip_away() > LEAVES or DialogueBox.is_open(get_tree()) or _host._story.cinema.on):
		hush()


func _smell(size: float) -> void:
	await get_tree().create_timer(FART_S).timeout
	if is_inside_tree():
		_farted(size)


## Says conversation `conv` of lines/pokes.txt in the air, line by line. Returns when it is over, or something else is said.
## True if it was all said.
func say(conv: String) -> bool:
	_run += 1
	var run := _run
	_on_air = weakref(self)
	_host._firefly.chat.stop()
	for l: Dictionary in DialogueBox.load_conversation(conv, FILE):
		var his: bool = l["speaker"] == "Pip"
		_label.text = l["text"]
		_label.modulate = Color("fff6d8") if his else Color("d6f0e4")
		_label.visible = true
		if his:
			PipFace.say_aloud(minf(1.8, 0.4 + _label.text.length() * 0.05), &"happy")
		elif _label.text != "...":
			_babble.say(voice, _label.text)
		_left = RoadChat.reading_time(_label.text)
		while _left > 0.0:
			_label.global_position = pip().global_position + Vector3.UP * PIP_UP if his else to_global(_mouth(l["speaker"]))
			await get_tree().process_frame
			if not is_inside_tree() or run != _run:
				return false
	_label.visible = false
	return true


## Where `speaker`'s words go, for things with more than one mouth.
func _mouth(_speaker: String) -> Vector3:
	return mouth


func hush() -> void:
	_run += 1
	_label.visible = false
	_babble.stop()


## A sound of its own from assets/audio/pokes/, or any stream.
func noise(what: Variant, pitch := 1.0, db := 0.0, at := Vector3(0.0, 1.0, 0.0)) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = what if what is AudioStream else load(SOUNDS % what)
	p.pitch_scale = pitch
	p.volume_db = db
	p.unit_size = 7.0
	p.bus = GameSettings.bus("Effects")
	p.position = at
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


func secs(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s).timeout


# --- Shapes -------------------------------------------------------------------------------------------------------

func paint(colour: String) -> Material:
	return _host._mat(0, Color(colour))


func pivot(at: Vector3, parent: Node3D = null) -> Node3D:
	var n := Node3D.new()
	n.position = at
	(parent if parent != null else self).add_child(n)
	return n


func ball(r: float, colour: String, at: Vector3, parent: Node3D = null, squash := 1.0, ink := 0.02) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0 * squash
	m.radial_segments = 20
	m.rings = 10
	return _host._shape(m, paint(colour), at, 0.0, parent if parent != null else self, ink > 0.0, ink)


func box(size: Vector3, colour: String, base: Vector3, parent: Node3D = null) -> MeshInstance3D:
	return _host._box(size, paint(colour), base, 0.0, parent if parent != null else self)


## A round thing `d` across at the foot and `top` across at the top.
func can(d: float, h: float, colour: String, base: Vector3, parent: Node3D = null, top := -1.0, ink := 0.02) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = d / 2.0
	m.top_radius = (top if top >= 0.0 else d) / 2.0
	m.height = h
	m.radial_segments = 24
	m.rings = 1
	return _host._shape(m, paint(colour), base + Vector3(0.0, h / 2.0, 0.0), 0.0, parent if parent != null else self, ink > 0.0, ink)


## Two eyes looking out along +z from `at`, `apart` metres between them.
func eyes(at: Vector3, apart: float, r: float, parent: Node3D = null) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for side: float in [-0.5, 0.5]:
		var e := pivot(at + Vector3(side * apart, 0.0, 0.0), parent)
		ball(r, "fffaf0", Vector3.ZERO, e, 1.0, 0.012)
		ball(r * 0.52, "2a1c1a", Vector3(0.0, 0.0, r * 0.66), e, 1.0, 0.0)
		out.append(e)
	return out


## Painted words on something, facing +z.
func words_on(text: String, at: Vector3, tall: float, parent: Node3D = null, colour := "3a2418") -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = UIStyle.board_font()
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = tall / 64.0
	l.modulate = Color(colour)
	l.position = at
	(parent if parent != null else self).add_child(l)
	return l


## A ready model fitted to `tall`, standing on this one's ground.
func stand(path: String, tall: float, at: Vector3, yaw := 0.0) -> Node3D:
	var n: Node3D = _host._piece(path, at, yaw, 0.0, tall, Color.WHITE, 0.025)
	n.reparent(self, false)
	return n


func squash(n: Node3D, by := 0.25, seconds := 0.7) -> void:
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3(1.0 + by * 0.7, 1.0 - by, 1.0 + by * 0.7), 0.07)
	tw.tween_property(n, "scale", Vector3.ONE, seconds).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## The number on the end of a conversation's name: 1 to `last`, then round again from `from`.
static func turn(n: int, last: int, from := 1) -> int:
	return n if n <= last else from + (n - last - 1) % (last - from + 1)
