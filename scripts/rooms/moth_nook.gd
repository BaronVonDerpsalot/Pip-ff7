extends Room3D
## The fortune teller's nook. She's a moth, she sees all, and all she sees is what has really happened: how often he has
## farted, waded, dug in bins (PlayStats). She also can't leave the lamp alone.

const TABLE := Vector3(0, 0, -1.25)
const TOLD := "room_moth_told"

var _moth: Node3D
var _wings: Array[Node3D] = []
var _feelers: Array[Node3D] = []
var _ball: MeshInstance3D
var _ball_light: OmniLight3D
var _mist: Array[MeshInstance3D] = []
var _seeing := 0.0
var _lamp_at := Vector3(2.15, 2.55, -1.7)
var _lost := 0.0            # how far she has drifted to the lamp


func _init() -> void:
	size = Vector2(7.0, 5.4)
	ambient = Color(0.5, 0.42, 0.68)
	ambient_strength = 0.62
	backdrop = Color(0.05, 0.03, 0.09)


func _furnish() -> void:
	var wood := Color("4f3550")
	shell(Color("5d4472"), wood, Color("6d4d55"))
	var cloth := [KitForms.paint(Color("7a3f78"), 0.0), KitForms.paint(Color("8f4f86"), 0.0)]
	for i in 22:   # drapes, fold by fold
		var x := -size.x / 2.0 + (i + 0.5) * size.x / 22.0
		KitForms.tube(_set, 0.2, 0.17, 3.0, cloth[i % 2], Vector3(x, 0.05, -size.y / 2.0 + 0.14 + 0.05 * (i % 2)))
	for i in 7:   # and a swag along the top
		KitForms.ball(_set, 0.55, KitForms.paint(Color("c98a3c"), INK_LINE), Vector3(-size.x / 2.0 + (i + 0.5) * size.x / 7.0, 3.1, -size.y / 2.0 + 0.34), Vector3(1, 0.5, 0.3))
	var star := KitForms.paint(Color("ffe49a"), 0.0, 1.0)
	for i in 16:   # stars hung on threads
		var a := i * 2.4
		var at := Vector3(sin(a) * 3.0, 2.3 + 0.7 * fmod(i * 0.37, 1.0), -1.9 + 1.0 * cos(a * 1.3))
		KitForms.ball(_set, 0.05, star, at)
		KitForms.tube(_set, 0.006, 0.006, 3.6 - at.y, KitForms.paint(Color("c9b28a"), 0.0), at, Vector3.ZERO, 4)
	round_rug(Vector3(0, 0, -0.6), 2.0, [Color("3f2f63"), Color("d9a23c"), Color("4f3b7a"), Color("7a3f78"), Color("4f3b7a")])
	furniture("tableRound", TABLE, 0.0, 1.05)
	furniture("chairCushion", TABLE + Vector3(-1.75, 0, 0.75), 120.0)
	furniture("bookcaseClosed", Vector3(-3.0, 0, -1.9), 60.0)
	furniture("pottedPlant", Vector3(3.0, 0, 0.9))
	furniture("lampRoundFloor", Vector3(2.35, 0, -1.9), 0.0, 1.0)
	_lamp_at = Vector3(2.3, 2.25, -1.55)
	lamp(Vector3(2.35, 1.75, -1.7), Color(1.0, 0.72, 0.4), 2.6, 5.0, true)
	lamp(Vector3(-2.4, 2.2, 0.0), Color(0.75, 0.5, 1.0), 1.4, 5.0)
	hide_lost(Vector3(3.1, 0, 0.3), -30.0, 0.9)
	_make_ball()
	_make_moth()
	spots.append({"at": TABLE + Vector3(0, 0, 1.45), "r": 1.15, "words": "have your fortune told", "call": _tell})


func _make_ball() -> void:
	var at := TABLE + Vector3(0, 0.9, 0.1)
	KitForms.tube(self, 0.2, 0.13, 0.12, KitForms.paint(Color("d9a23c"), INK_LINE), at)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.72, 0.86, 1.0, 0.42)
	for i in 3:
		_mist.append(KitForms.ball(self, 0.1, KitForms.paint([Color("ff9ad0"), Color("9fd8ff"), Color("c7ff9a")][i], 0.0, 1.2), at + Vector3(0, 0.35, 0)))
	_ball = KitForms.ball(self, 0.27, glass, at + Vector3(0, 0.36, 0))
	KitForms.ball(self, 0.27, KitForms.ink(0.014), at + Vector3(0, 0.36, 0))
	_ball_light = lamp(at + Vector3(0, 0.5, 0.75), Color(0.7, 0.85, 1.0), 0.3, 3.2)


func _make_moth() -> void:
	_moth = Node3D.new()
	add_child(_moth)
	var fluff := KitForms.paint(Color("e9d7bd"), INK_LINE)
	var ruff := KitForms.paint(Color("efdcc0"), INK_LINE)
	var dark := KitForms.paint(Color("2a1a26"), 0.0)
	for i in 4:   # a plump striped body
		KitForms.ball(_moth, 0.34 - i * 0.045, fluff if i % 2 == 0 else KitForms.paint(Color("b98d6c"), INK_LINE), Vector3(0, -0.05 - i * 0.2, -0.03 * i), Vector3(1, 0.72, 0.95))
	for i in 9:   # the ruff
		var a := TAU * i / 9.0
		KitForms.ball(_moth, 0.15, ruff, Vector3(sin(a) * 0.26, 0.2, cos(a) * 0.22))
	KitForms.ball(_moth, 0.3, fluff, Vector3(0, 0.46, 0.04), Vector3(1.08, 0.92, 0.95))
	for sx: float in [-1.0, 1.0]:
		KitForms.ball(_moth, 0.115, dark, Vector3(sx * 0.135, 0.5, 0.26), Vector3(1, 1.15, 0.6))
		KitForms.ball(_moth, 0.035, KitForms.paint(Color.WHITE, 0.0, 0.6), Vector3(sx * 0.135 + 0.04, 0.56, 0.335))
		KitForms.ball(_moth, 0.05, KitForms.paint(Color("f0a0a0"), 0.0), Vector3(sx * 0.24, 0.4, 0.23), Vector3(1, 0.6, 0.4))
		var feeler := Node3D.new()
		feeler.position = Vector3(sx * 0.12, 0.7, 0.1)
		feeler.rotation.z = -sx * 0.5
		_moth.add_child(feeler)
		KitForms.tube(feeler, 0.018, 0.012, 0.45, dark, Vector3.ZERO, Vector3.ZERO, 6)
		for k in 6:   # feathery, as a moth's are
			for side: float in [-1.0, 1.0]:
				KitForms.tube(feeler, 0.012, 0.004, 0.17 - k * 0.018, KitForms.paint(Color("b98d6c"), 0.0), Vector3(0, 0.1 + k * 0.06, 0), Vector3(0, 0, -side * 1.0), 5)
		_feelers.append(feeler)
		var wing := Node3D.new()
		wing.position = Vector3(sx * 0.16, 0.12, -0.16)
		_moth.add_child(wing)
		var upper := KitForms.paint(Color("cfa878"), INK_LINE)
		var lower := KitForms.paint(Color("a87a5a"), INK_LINE)
		KitForms.ball(wing, 0.5, upper, Vector3(sx * 0.52, 0.24, 0), Vector3(1.12, 0.78, 0.07)).rotation.z = sx * 0.45
		KitForms.ball(wing, 0.36, lower, Vector3(sx * 0.4, -0.3, -0.03), Vector3(1.0, 0.9, 0.08)).rotation.z = -sx * 0.4
		KitForms.ball(wing, 0.17, KitForms.paint(Color("5b3a63"), 0.0), Vector3(sx * 0.64, 0.3, 0.035), Vector3(1, 1, 0.12))
		KitForms.ball(wing, 0.085, KitForms.paint(Color("ffd36a"), 0.0, 0.5), Vector3(sx * 0.64, 0.3, 0.055), Vector3(1, 1, 0.12))
		KitForms.ball(wing, 0.09, KitForms.paint(Color("5b3a63"), 0.0), Vector3(sx * 0.44, -0.32, 0.03), Vector3(1, 1, 0.12))
		_wings.append(wing)
	if LostThings.home("glasses"):   # the newt has given them back to her
		var specs := LostThings.make("glasses")
		specs.position = Vector3(0, 0.38, 0.37)
		specs.scale = Vector3(1.12, 1.12, 0.6)
		_moth.add_child(specs)
	# a headscarf with a coin on it, because she's a professional
	KitForms.ball(_moth, 0.305, KitForms.paint(Color("c9434a"), INK_LINE), Vector3(0, 0.56, -0.01), Vector3(1.06, 0.7, 0.96))
	KitForms.ball(_moth, 0.05, KitForms.paint(Color("ffd36a"), 0.01, 0.4), Vector3(0, 0.66, 0.24), Vector3(1, 1, 0.4))


## What she can truthfully say, the most telling first: [conversation, how many].
static func fortunes() -> Array[Array]:
	var bins := int(GameState.get_flag("bins_searched", 0))
	var all: Array[Array] = [
		["moth_farts", PlayStats.count(PlayStats.FARTS)],
		["moth_bins", bins],
		["moth_hellos", PlayStats.hellos()],
		["moth_ponds", PlayStats.count(PlayStats.PONDS)],
		["moth_ices", PlayStats.count(PlayStats.ICE_CREAMS)],
		["moth_scoops", int(GameState.get_flag("room_scoops_best", 0))],
		["moth_pebbles", GameState.pebbles],
	]
	return all.filter(func(f: Array) -> bool: return int(f[1]) > 1)


func _tell() -> void:
	var before := int(GameState.get_flag(TOLD, 0))
	GameState.set_flag(TOLD, before + 1)
	put(TABLE + Vector3(-0.0, 0, 1.45), PI)
	shot = {"at": Vector3(1.9, 2.7, 3.6), "look": TABLE + Vector3(0, 1.15, 0.0), "fov": 38.0}
	_seeing = 1.0
	var known := fortunes()
	var parts: Array[String] = []
	var fills := {}
	for i in mini(2, known.size()):   # two at a time, round and round what she knows
		var f := known[(before * 2 + i) % known.size()]
		if not parts.has(f[0]):
			parts.append(f[0])
		fills[String(f[0]).trim_prefix("moth_")] = str(f[1])
	if parts.is_empty():
		parts.append("moth_nothing")
	parts.append("moth_end_%d" % (before % 4))
	if LostThings.home("glasses") and not GameState.get_flag("room_moth_sees"):
		GameState.set_flag("room_moth_sees")
		parts.push_front("moth_glasses")
	await say("moth_hello" if before == 0 else "moth_again", fills, parts)
	_seeing = 0.0
	shot = {}


func _farted() -> void:
	await wait(0.6)
	float_word("I foresaw that.", _moth.position + Vector3(0, 1.3, 0))


func _step(delta: float) -> void:
	# she forgets herself and drifts to the lamp, then remembers
	var want := 0.0 if busy or fmod(clock, 17.0) < 11.0 else 1.0
	_lost = move_toward(_lost, want, delta * (0.45 if want > 0.0 else 1.1))
	var home := TABLE + Vector3(0, 1.62, -0.75)
	var at := home.lerp(_lamp_at + Vector3(-0.55, 0.1, 0.3), smoothstep(0.0, 1.0, _lost))
	_moth.position = at + Vector3(sin(clock * 1.1) * 0.06, sin(clock * 2.3) * 0.07, 0)
	var to := pip.position + Vector3(0, 0.8, 0) - _moth.position
	_moth.rotation.y = lerp_angle(_moth.rotation.y, clampf(atan2(to.x, to.z), -0.7, 0.7) if _lost < 0.3 else 0.9, minf(1.0, delta * 4.0))
	_moth.rotation.z = sin(clock * 1.1) * 0.05
	var flap := sin(clock * (9.0 + 10.0 * _lost)) * 0.5 + 0.12
	_wings[0].rotation.y = flap
	_wings[1].rotation.y = -flap
	for i in 2:
		_feelers[i].rotation.x = sin(clock * 3.1 + i) * 0.12
	var glow := 0.5 + _seeing * 0.7
	_ball_light.light_energy = lerpf(_ball_light.light_energy, 0.25 + 0.35 * _seeing + 0.1 * sin(clock * 3.0), minf(1.0, delta * 3.0))
	for i in _mist.size():
		var a := clock * (0.8 + _seeing * 1.8) + TAU * i / 3.0
		_mist[i].position = _ball.position + Vector3(sin(a) * 0.1, sin(a * 1.7) * 0.08, cos(a) * 0.1)
		_mist[i].scale = Vector3.ONE * (glow + 0.15 * sin(clock * 2.0 + i))
