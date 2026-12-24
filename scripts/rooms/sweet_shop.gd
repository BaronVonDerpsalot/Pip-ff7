extends Room3D
## The sweet shop: one cone, and as many scoops as he can get on it. The scoop swings over the cone, talk drops it, and
## each one lands as crooked as he dropped it. The higher it goes the more it wobbles, until it's on the floor.

const COUNTER := Vector3(0.0, 0, -1.55)
const BEST := "room_scoops_best"
const SCOOP := 0.2           # radius
const RISE := 0.25           # how much higher each scoop sits
const MISS := 0.27           # this far off the one below and it's gone
const TIP := 0.3             # the whole tower's weight this far off the cone and it goes
const CONE_TOP := 0.52

enum { IDLE, SWING, DROP, TOPPLE, OVER }

var _state := IDLE
var _tower: Node3D
var _scoops: Array[Node3D] = []
var _missed: Node3D          # the one that went past, melting on the counter
var _goes := 0               # so a tower he has walked away from has no say in the next
var _xs: Array[float] = []
var _next: Node3D
var _next_x := 0.0
var _next_y := 0.0
var _fall := 0.0
var _t := 0.0
var _jolt := 0.0
var _keeper: KitCreature
var _count: Label
var _top := 0.0              # the counter's height


func _init() -> void:
	size = Vector2(7.6, 5.6)
	ambient = Color(0.72, 0.62, 0.62)
	ambient_strength = 0.6


func _furnish() -> void:
	var wood := Color("d98f8a")
	shell(Color("fbe6c4"), wood, Color("c79a72"))
	var day := ShaderMaterial.new()
	day.shader = preload("res://scripts/rooms/rain_pane.gdshader")
	day.set_shader_parameter("wet", 0.0)
	day.set_shader_parameter("high", Color("6a78b8"))
	day.set_shader_parameter("low", Color("e8a878"))
	window(2.55, 2.0, 1.3, 1.2, day, Color("a85f5c"))
	_counter()
	_shelves()
	furniture("rugRectangle", Vector3(0, 0, 0.75), 0.0, 1.1, false)
	model("res://assets/rooms/table_round.glb", 0.62, Vector3(-2.7, 0, 0.7), 20.0)
	model("res://assets/new_models/ice_cream_cone.glb", 0.75, Vector3(-2.7, 0.62, 0.7), 0.0, false)
	furniture("pottedPlant", Vector3(3.3, 0, 1.3))
	model("res://assets/rooms/gumball.glb", 1.35, Vector3(3.15, 0, -0.5), -30.0)
	hide_lost(Vector3(-2.7, 0, 0.75), 15.0, 1.15)
	picture("h1_market_day_01", -1, -0.6, 2.1, 1.2)
	picture("h1_festival_dusk_01", 1, 0.0, 2.1, 1.2)
	_keeper = creature("hedgehog", "", 1.15, COUNTER + Vector3(1.0, 0.18, -0.75), -12.0, "idle_2")
	lamp(Vector3(-1.6, 2.7, -0.4), Color(1.0, 0.82, 0.6), 1.3, 6.0, true)
	lamp(Vector3(1.8, 2.7, -0.6), Color(1.0, 0.75, 0.75), 0.9, 5.0)
	_tower = Node3D.new()
	_tower.position = COUNTER + Vector3(-0.25, _top, 0.05)
	add_child(_tower)
	_cone()
	_count = Label.new()
	UIStyle.menu_font_on(_count)
	_count.add_theme_font_size_override("font_size", 64)
	_count.add_theme_color_override("font_outline_color", KitForms.INK)
	_count.add_theme_constant_override("outline_size", 16)
	_count.set_anchors_preset(Control.PRESET_TOP_LEFT)   # clear of the scoop that swings over the middle
	_count.offset_left = 80
	_count.offset_top = 60
	_hud.add_child(_count)
	spots.append({"at": COUNTER + Vector3(0, 0, 1.2), "r": 1.3, "words": "ask for an ice cream", "call": _order})
	spots.append({"at": Vector3(2.6, 0, -1.6), "r": 0.8, "words": "look at the jars", "call": say.bind("sweets_jars")})


func _counter() -> void:
	var front := KitForms.paint(Color("f7b7bd"), INK_LINE)
	var top := KitForms.paint(Color("fff6e6"), INK_LINE)
	_top = 0.92
	box(Vector3(3.4, 0.84, 0.7), front, COUNTER)
	box(Vector3(3.56, 0.08, 0.86), top, COUNTER + Vector3(0, 0.84, 0))
	for i in 8:
		box(Vector3(0.21, 0.66, 0.03), KitForms.paint(Color("fff0e2"), 0.0), COUNTER + Vector3(-1.47 + i * 0.42, 0.06, 0.36))
	block(Rect2(COUNTER.x - 1.75, -size.y / 2.0, 3.5, COUNTER.z + 0.42 + size.y / 2.0))
	for i in 5:   # the tubs
		KitForms.tube(_set, 0.15, 0.17, 0.12, KitForms.paint(Color("d8dde2"), 0.012), COUNTER + Vector3(0.55 + (i % 3) * 0.38, 0.92, 0.18 - 0.3 * (i / 3)))
		KitForms.ball(_set, 0.15, KitForms.paint(KitForms.FLAVOURS[i], 0.0), COUNTER + Vector3(0.55 + (i % 3) * 0.38, 1.03, 0.18 - 0.3 * (i / 3)), Vector3(1, 0.5, 1))


func _shelves() -> void:
	var plank := KitForms.paint(Color("a85f5c"), INK_LINE)
	var glass := KitForms.paint(Color("e6f1f2"), 0.014)
	var z := -size.y / 2.0 + 0.24
	for row in 2:
		var y := 1.55 + row * 0.72
		box(Vector3(4.3, 0.07, 0.4), plank, Vector3(-1.3, y, z))
		for i in 8:
			var x := -3.2 + i * 0.54
			var sweet: Color = KitForms.FLAVOURS[(i * 2 + row) % 5]
			KitForms.tube(_set, 0.17, 0.17, 0.34, KitForms.paint(sweet, 0.014), Vector3(x, y + 0.07, z))
			KitForms.tube(_set, 0.172, 0.172, 0.08, glass, Vector3(x, y + 0.36, z))
			KitForms.tube(_set, 0.12, 0.12, 0.07, plank, Vector3(x, y + 0.44, z))


func _cone() -> void:
	var wafer := KitForms.paint(Color(0.88, 0.64, 0.34), INK_LINE)
	KitForms.tube(_tower, 0.14, 0.14, 0.05, KitForms.paint(Color("d9a23c"), INK_LINE))
	KitForms.tube(_tower, 0.045, 0.17, 0.46, wafer, Vector3(0, 0.03, 0))
	KitForms.tube(_tower, 0.185, 0.195, 0.06, wafer, Vector3(0, 0.46, 0))


func _order() -> void:
	captive = true
	_look_at_counter()
	put(COUNTER + Vector3(-1.05, 0, 1.0), 2.6)
	clip("pip_idle")
	if not GameState.get_flag("room_sweets_met"):
		GameState.set_flag("room_sweets_met", true)
		await say("sweets_hello")
	_fresh()


func _look_at_counter() -> void:
	var up := maxf(_scoops.size() - 3, 0) * RISE
	shot = {"at": Vector3(-0.1, 2.35 + up * 0.8, 3.5 + up * 0.75), "look": COUNTER + Vector3(-0.15, 1.55 + up * 0.8, 0), "fov": 36.0}


func _fresh() -> void:
	_goes += 1
	for s in _scoops:
		s.queue_free()
	if _missed != null:
		_missed.queue_free()
		_missed = null
	_scoops.clear()
	_xs.clear()
	_tower.rotation = Vector3.ZERO
	_jolt = 0.0
	_new_scoop()


func _new_scoop() -> void:
	_next = Node3D.new()
	_tower.add_child(_next)
	var paint := KitForms.paint(KitForms.FLAVOURS[_scoops.size() % 5], INK_LINE)
	KitForms.ball(_next, SCOOP, paint)
	for k in 7:
		var a := TAU * k / 7.0 + _scoops.size()
		KitForms.ball(_next, 0.06, paint, Vector3(cos(a) * SCOOP * 0.92, -SCOOP * 0.55, sin(a) * SCOOP * 0.92), Vector3(1, 0.75, 1))
	_t = randf() * TAU
	_state = SWING


func _landing() -> float:
	return CONE_TOP + SCOOP * 0.62 + _scoops.size() * RISE


func _press(action: StringName) -> void:
	match action:
		&"cancel":
			if _state != DROP:
				_finish()
		&"fart":
			_jolt = 1.0
			let_fart()
		&"talk":
			if _state == SWING:
				_state = DROP
				_fall = 0.0
				play("res://assets/audio/stack/drop.ogg", -4.0)
			elif _state == OVER:
				_fresh()


func _finish() -> void:
	_goes += 1
	if _state == SWING:   # a tower he leaves standing counts too
		_remember(_scoops.size())
	if _next != null and is_instance_valid(_next) and not _scoops.has(_next) and _next != _missed:
		_next.queue_free()
	_next = null
	_state = IDLE
	shot = {}
	captive = false


func _remember(n: int) -> void:
	if n > int(GameState.get_flag(BEST, 0)):
		GameState.set_flag(BEST, n)


## The weight's middle over the cone, for a tower whose scoops sit at `xs`.
static func lean(xs: Array[float]) -> float:
	var sum := 0.0
	for x in xs:
		sum += x
	return sum / maxf(xs.size(), 1.0)


func _land() -> void:
	var under := _xs[-1] if not _xs.is_empty() else 0.0
	_scoops.append(_next)
	_xs.append(_next_x)
	if absf(_next_x - under) > MISS or absf(lean(_xs)) > TIP:
		if absf(_next_x - under) > MISS:
			_scoops.pop_back()
			_xs.pop_back()
			_missed = _next
			_splat(_next)
		_topple()
		return
	play("res://assets/audio/stack/land.ogg", -2.0, 0.9 + 0.05 * _scoops.size())
	_jolt = minf(_jolt + 0.35, 1.0)
	var squash := create_tween()
	squash.tween_property(_next, "scale", Vector3(1.18, 0.78, 1.18), 0.07)
	squash.tween_property(_next, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK)
	if _scoops.size() % 5 == 0:
		float_word(["", "five!", "TEN!", "FIFTEEN!!", "TWENTY?!"][mini(_scoops.size() / 5, 4)], _tower.position + Vector3(0.7, _landing(), 0), Color("ffd98a"))
		_keeper.play_clip("cheer")
	_new_scoop()
	_look_at_counter()


func _splat(scoop: Node3D) -> void:
	var tw := create_tween()
	var side := signf(_next_x) if _next_x != 0.0 else 1.0
	tw.tween_property(scoop, "position", Vector3(_next_x + side * 0.35, 0.06, 0.2), 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(scoop, "scale", Vector3(1.6, 0.25, 1.6), 0.08)


func _topple() -> void:
	_state = TOPPLE
	var go := _goes
	var n := _scoops.size()
	var side := signf(lean(_xs)) if lean(_xs) != 0.0 else 1.0
	_keeper.play_clip("headache")
	if n > 0 and absf(lean(_xs)) > TIP:   # the lot goes, top first
		for i in n:
			var s := _scoops[n - 1 - i]
			var tw := create_tween()
			tw.tween_interval(i * 0.05)
			tw.tween_property(s, "position", Vector3(side * (0.55 + 0.17 * (n - i)), 0.05, 0.15), 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tw.tween_property(s, "scale", Vector3(1.6, 0.25, 1.6), 0.08)
	await wait(0.55)
	play("res://assets/audio/stack/munch.ogg", -4.0, 0.7)
	burst(_tower.position + Vector3(side * 0.7, 0.1, 0.2), KitForms.FLAVOURS[n % 5], 40, 3.0, 0.06)
	_remember(n)
	await wait(0.9)
	if go != _goes:
		return
	var id := "sweets_none" if n == 0 else ("sweets_few" if n < 5 else ("sweets_many" if n < 10 else "sweets_loads"))
	await say(id, {"n": str(n)})
	_state = OVER


func _step(delta: float) -> void:
	_t += delta
	_jolt = maxf(_jolt - delta * 0.5, 0.0)
	var n := _scoops.size()
	if _state in [SWING, DROP]:
		var sway := sin(_t * 1.7) * (0.006 * n + 0.05 * _jolt)
		for i in n:   # it bends, the top most
			_scoops[i].position = Vector3(_xs[i] + sway * (i + 1) * 0.8, CONE_TOP + SCOOP * 0.62 + i * RISE, 0)
		if _state == SWING:
			var over := _xs[-1] if n > 0 else 0.0
			_next_x = over + sin(_t * (1.7 + 0.09 * n)) * 0.75
			_next_y = _landing() + 0.55
		else:
			_fall += delta * 9.0
			_next_y -= _fall * delta
		_next.position = Vector3(_next_x, _next_y, 0)
		if _state == DROP and _next_y <= _landing():
			var top_sway := sway * n * 0.8
			_next_x -= top_sway
			_next.position.y = _landing()
			_land()
	var best := int(GameState.get_flag(BEST, 0))
	_count.visible = captive and not busy and _state != IDLE
	_count.text = str(n) + (" scoop" if n == 1 else " scoops") + ("   (best %d)" % best if best > 0 else "")
	if captive and not busy:
		hint("{talk}: %s     {cancel}: that'll do" % ("drop the scoop" if _state != OVER else "another go"))
