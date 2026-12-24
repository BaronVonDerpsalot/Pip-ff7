extends Room3D
## The Counting House: a squirrel twenty short of the end of a very long count, who needs perfect quiet; and Pip, who had
## beans. The wind builds; talk clenches. Clench too soon and it squeaks, too late and it's back to where she started. Get her
## to the end and he can finally let go.

const DESK := Vector3(0.0, 0, -1.55)
const STOOL := Vector3(0.0, 0, 0.55)
const START := 7980
const END := 8000
const EACH := 0.85            # seconds a pebble
const CLENCH := 0.34
const TOO_SOON := 0.32        # below this a clench only squeaks
const DONE := "room_count_done"

enum { IDLE, COUNTING, LOST, FREE }

var _state := IDLE
var _at := START
var _next := 0.0
var _wind := 0.0
var _gurgle := 3.0
var _tries := 0
var _slate: Label3D
var _counter: KitCreature
var _heaps: Array[Node3D] = []
var _meter: Control
var _fill: ColorRect
var _squash := 0.0


func _init() -> void:
	size = Vector2(7.8, 5.8)
	ambient = Color(0.62, 0.54, 0.46)
	ambient_strength = 0.62


func _furnish() -> void:
	shell(Color("d9bd84"), Color("4f5f55"), Color("9a7650"))
	var z := -size.y / 2.0
	box(Vector3(2.7, 1.1, 0.07), KitForms.paint(Color("7a5236"), INK_LINE), Vector3(0, 1.72, z + 0.06))
	box(Vector3(2.5, 0.9, 0.05), KitForms.paint(Color("2f3b3a"), 0.0), Vector3(0, 1.82, z + 0.1))
	_slate = words_on("", Vector3(0, 2.27, z + 0.17), 0.0095, Color("f6f0dc"))
	furniture("desk", DESK, 0.0, 1.15)
	_counter = creature("squirrel_lady", "", 1.05, DESK + Vector3(0, 0.68, -0.66), 0.0, "idle_2")
	box(Vector3(0.8, 0.68, 0.5), KitForms.paint(Color("4f5f55"), INK_LINE), DESK + Vector3(0, 0, -0.75))
	KitForms.tube(_set, 0.25, 0.22, 0.06, KitForms.paint(Color("c9743f"), INK_LINE), STOOL + Vector3(0, 0.3, 0))
	for i in 3:
		var a := TAU * i / 3.0
		KitForms.tube(_set, 0.03, 0.03, 0.31, KitForms.paint(Color("7a5236"), 0.01), STOOL + Vector3(sin(a) * 0.16, 0, cos(a) * 0.16))
	blockers.append({"c": Vector2(STOOL.x, STOOL.z), "r": 0.24})
	for h: Array in [[Vector3(-2.65, 0, -1.7), 1.0], [Vector3(2.65, 0, -1.6), 1.1], [Vector3(-3.0, 0, 0.45), 0.7], [Vector3(3.0, 0, 0.5), 0.62]]:
		_heap(h[0], h[1])
	for sx: float in [-1.0, 1.0]:   # hush
		box(Vector3(0.95, 0.42, 0.04), KitForms.paint(Color("f3dfb8"), 0.012), Vector3(sx * 2.45, 1.95, z + 0.05))
		words_on("SHH" if sx < 0.0 else "SHHHH", Vector3(sx * 2.45, 2.16, z + 0.09), 0.0036, Color("a02c24"))
	furniture("rugRectangle", Vector3(0, 0, 0.7), 0.0, 1.0, false)
	hide_lost(Vector3(-2.2, 0, 1.25), 200.0, 0.9)
	lamp(Vector3(-0.9, 2.5, -0.5), Color(1.0, 0.8, 0.5), 1.9, 5.5, true)
	lamp(Vector3(2.0, 2.5, 0.2), Color(1.0, 0.76, 0.46), 1.2, 5.0)
	_make_meter()
	_show_count()
	spots.append({"at": STOOL + Vector3(0, 0, 0.5), "r": 0.95, "words": "sit down and be quiet", "call": _sit})
	spots.append({"at": DESK + Vector3(0, 0, 0.95), "r": 0.8, "words": "talk to the squirrel", "call": _ask})


## Pebbles in a cone, `k` metres high.
func _heap(at: Vector3, k: float) -> void:
	var all := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(at.x * 100.0) + 7
	KitForms.tube(all, k * 0.98, 0.12, k * 0.9, KitForms.paint(Color("7d8894"), 0.0), Vector3.ZERO, Vector3.ZERO, 16)
	for i in int(130 * k):
		var up := rng.randf()
		var a := rng.randf() * TAU
		var shade := KitForms.paint([Color("9aa6b2"), Color("b9b4a8"), Color("8794a6"), Color("c9c3b4")][i % 4], 0.012)
		var r := rng.randf_range(0.07, 0.12)
		KitForms.ball(all, r, shade, Vector3(sin(a) * (1.0 - up) * k, up * k * 0.92, cos(a) * (1.0 - up) * k), Vector3(1.15, 0.75, 1.0))
	var heap := Node3D.new()
	heap.position = at
	add_child(heap)
	var one := MeshInstance3D.new()
	one.mesh = KitForms.baked(all)
	heap.add_child(one)
	_heaps.append(heap)
	blockers.append({"c": Vector2(at.x, at.z), "r": k * 0.95})


func _make_meter() -> void:
	_meter = Panel.new()
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(0.09, 0.08, 0.07, 0.8)
	plate.set_corner_radius_all(14)
	_meter.add_theme_stylebox_override("panel", plate)
	_meter.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_meter.offset_left = -260
	_meter.offset_right = 260
	_meter.offset_top = 40
	_meter.offset_bottom = 92
	_hud.add_child(_meter)
	var soon := ColorRect.new()   # clenching in here only squeaks
	soon.color = Color(0.45, 0.6, 0.75, 0.35)
	soon.position = Vector2(12, 12)
	soon.size = Vector2(496.0 * TOO_SOON, 28)
	_meter.add_child(soon)
	_fill = ColorRect.new()
	_fill.position = Vector2(12, 12)
	_fill.size = Vector2(0, 28)
	_meter.add_child(_fill)
	_meter.visible = false


## The number as the slate has it: she has no nines until somebody hands hers in.
static func chalked(n: int) -> String:
	var words := "%d,%03d" % [n / 1000, n % 1000]
	return words if LostThings.home("nine") else words.replace("9", "_")


func _show_count() -> void:
	_slate.text = "1" if _state == IDLE and GameState.get_flag(DONE) else chalked(_at)


func _ask() -> void:
	if LostThings.home("nine") and not GameState.get_flag("room_count_nine"):
		GameState.set_flag("room_count_nine")
		await say("count_nine")
		return
	say("count_again" if GameState.get_flag(DONE) else "count_hello")


func _sit() -> void:
	captive = true
	put(STOOL + Vector3(0, 0, 0.12), 0.0)
	clip("pip_idle")
	shot = {"at": Vector3(0.9, 2.3, 4.7), "look": Vector3(0, 1.1, -0.5), "fov": 36.0}
	perch(0.36)
	if not GameState.get_flag("room_count_met"):
		GameState.set_flag("room_count_met")
		await say("count_sit")
	_begin()


func _begin() -> void:
	_at = START
	_next = EACH
	_wind = 0.12
	_gurgle = 3.0
	_state = COUNTING
	_counter.play_clip("talk")
	_show_count()


func _get_up() -> void:
	_state = IDLE
	_at = START
	stand()
	pip.scale = Vector3.ONE * StageGame3D.PIP_SCALE
	put(STOOL + Vector3(0, 0, 0.75), 0.0)
	shot = {}
	captive = false
	_show_count()


func _press(action: StringName) -> void:
	if _state != COUNTING:
		return
	match action:
		&"talk":
			_clench()
		&"fart":
			_lose()
		&"cancel":
			_get_up()


func _clench() -> void:
	_squash = 1.0
	if _wind < TOO_SOON:
		_wind += 0.12
		play("res://assets/audio/town/peep_2.ogg", -8.0, 1.5)
		float_word("*squeak*", pip.position + Vector3(0.3, 0.9, 0), Color("dff0ff"), 0.0032)
		_next += 0.6   # she looks up
		return
	_wind -= CLENCH
	play("res://assets/audio/stack/move.ogg", -12.0, 0.6)


## Out it comes, and the count with it.
func _lose() -> void:
	_state = LOST
	_wind = 0.0
	hint("")
	var was := _at
	let_fart()
	await wait(FART_RELEASE + 0.1)
	puff(pip.position + Vector3(0, 0.4, 0), Color(0.72, 0.8, 0.42), 0.8)
	_counter.play_clip("headache")
	play("res://assets/audio/stack/no.ogg", -4.0)
	_at = START
	_show_count()
	await wait(1.0)
	_tries += 1
	await say("count_lost_%d" % ((_tries - 1) % 3 + 1), {"n": str(was % 1000 if was % 1000 > 0 else 0), "left": str(END - was)})
	if captive:
		_begin()


func _win() -> void:
	_state = FREE
	hint("")
	_meter.visible = false
	_counter.play_clip("cheer")
	play("res://assets/audio/stack/clear_4.ogg", -4.0)
	await wait(1.0)
	await say("count_done")
	busy = true
	_face.flash(&"happy", 4.0)
	for i in 3:   # it has been a long time coming
		float_word(["oh...", "oh no...", "HERE IT COMES"][i], pip.position + Vector3(0, 1.0, 0), Color("fff1d0"), 0.004 + 0.0012 * i)
		await wait(0.6)
	let_fart()
	await wait(FART_RELEASE)
	play("whoomph.ogg", 0.0, 0.7)
	puff(pip.position + Vector3(0, 0.4, 0), Color(0.72, 0.8, 0.42), 1.0)
	for heap in _heaps:
		for k in 3:
			burst(heap.position + Vector3(0, 0.3 + 0.3 * k, 0), [Color("9aa6b2"), Color("c9c3b4"), Color("8794a6")][k], 60, 7.0, 0.09)
		var tw := heap.create_tween()
		tw.tween_property(heap, "scale", Vector3(1.5, 0.12, 1.5), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_strew()
	GameState.set_flag(DONE)
	GameState.pebbles += 25
	await wait(1.8)
	_counter.play_clip("idle_2")
	_slate.text = ""
	await wait(0.9)
	_slate.text = "1"
	await say("count_after")
	_get_up()


## Pebbles all over the floor, where they landed.
func _strew() -> void:
	var all := Node3D.new()
	for i in 90:
		var at := Vector3(randf_range(-0.47, 0.47) * size.x, 0.03, randf_range(-0.45, 0.42) * size.y)
		KitForms.ball(all, randf_range(0.05, 0.09), KitForms.paint([Color("9aa6b2"), Color("b9b4a8"), Color("8794a6")][i % 3], 0.01), at, Vector3(1.15, 0.7, 1.0))
	var one := MeshInstance3D.new()
	one.mesh = KitForms.baked(all)
	one.visible = false
	add_child(one)
	await wait(0.7)
	one.visible = true


func _farted() -> void:
	if _state != IDLE:
		return
	await wait(0.5)
	_counter.play_clip("headache")
	float_word("SHHHH!", _counter.position + Vector3(0, 1.4, 0), Color("ffb0a0"))


func _step(delta: float) -> void:
	_meter.visible = _state == COUNTING and not busy
	_squash = move_toward(_squash, 0.0, delta * 3.0)
	if _state != COUNTING or busy:
		return
	var along := (_at - START) / float(END - START)
	_wind += delta * lerpf(0.17, 0.36, along)
	_gurgle -= delta
	if _gurgle <= 0.0:   # the beans have a say
		_gurgle = randf_range(2.6, 4.4)
		_wind += 0.12
		play("res://assets/audio/skim/plop.ogg", -6.0, 0.5)
		float_word(["glorp", "blub", "grrrl"].pick_random(), pip.position + Vector3(-0.3, 0.6, 0), Color("cfe39a"), 0.0034)
	_fill.size.x = 496.0 * clampf(_wind, 0.0, 1.0)
	_fill.color = Color("9be36a").lerp(Color("e8452c"), smoothstep(0.45, 0.95, _wind))
	var fat := 1.0 + 0.16 * clampf(_wind, 0.0, 1.0) - 0.12 * _squash
	pip.scale = Vector3(fat, 2.0 - fat, fat) * StageGame3D.PIP_SCALE
	pip.rotation.z = sin(clock * 38.0) * 0.03 * smoothstep(0.55, 1.0, _wind)
	rester.pose.swing = sin(clock * 2.6) * (1.0 - smoothstep(0.3, 0.6, _wind))   # his feet go still as it builds
	if _wind > 0.7:
		_face.flash(&"puffed", 0.3)
	_next -= delta
	if _next <= 0.0:
		_next = EACH
		_at += 1
		_show_count()
		play("res://assets/audio/stack/turn.ogg", -14.0, 1.0 + 0.4 * along)
	hint("{talk}: clench     {cancel}: give up")
	if _wind >= 1.0:
		pip.rotation.z = 0.0
		_lose()
	elif _at >= END:
		pip.rotation.z = 0.0
		_win()
