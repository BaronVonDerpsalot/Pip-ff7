class_name MarketHelping
extends HelpingQuest
## In trouble at the Floating Market (THE-495): Mr Bundle, who is so good at selling that he has nothing left, and Ern and Stan, carrying a sofa in two directions. Their
## words: lines/helping/market.txt. The market's own story is haggling by insult, and this keeps clear of it.

const KEPT: Array[String] = ["shell", "sold", "sat"]
const BUNDLE := {"creature": "donkey_bright", "height": 1.15}
const ERN := {"creature": "badger_gent_bright", "height": 1.1, "outfit": "cap", "hue": 0.12}
const STAN := {"creature": "badger_gent_bright", "height": 1.0}
const BUNDLE_AT := Vector2(171.5, 41.4)
const SHELL_AT := Vector2(178, 54.2)       ## over the landing shingle, dry at every tide
const SOFA := Vector2(196, 146.6)          ## on the Long Bridge, near its north side, and it looks south over the boats
const CARRIED := 0.42
const SEAT := 0.5                          ## metres up, where they sit
const PAYS := {"bundle": 20, "sofa": 20}
const PLUSH := Color("b8455c")
const PLUSH_2 := Color("9c3650")
const WOODEN := Color("8f6a45")

var shell := false                         ## Pip has found one,
var sold := false                          ## and bought it
var sat := false                           ## Ern and Stan have sat down
var _shell: Node3D
var _for_sale: Node3D
var _sofa: Node3D
var _pose: PipRestPose


func cast() -> Dictionary:
	return {"bundle": [BUNDLE, BUNDLE_AT, BUNDLE_AT + Vector2(-0.6, -5)], "ern": [ERN, SOFA + Vector2(-1.75, 0), SOFA], "stan": [STAN, SOFA + Vector2(1.75, 0), SOFA]}


func people() -> Dictionary:
	return {"bundle": "Mr Bundle", "ern": "Ern", "stan": "Stan"}


var _grips: Array[Node3D] = []

func set_up() -> void:
	_build_barrel()
	_build_sofa()
	_shell = _make_shell()
	_shell.position = on(SHELL_AT) + Vector3.UP * 0.14
	_shell.scale = Vector3.ONE * 1.5
	add_child(_shell)
	_for_sale = _make_shell()
	body("bundle").add_child(_for_sale)
	_for_sale.position = Vector3(0.0, 0.66, 0.5) * body("bundle").height
	for id: String in ["ern", "stan"]:
		_grips.append_array(hold(id, Vector3(0.17, 0.5, 0.42), Vector3(-0.17, 0.5, 0.42)))
	_pose = PipRester.give(pip().look.get_child(0) as Node3D).pose
	folk.trouble.add("bundle", "mk_bundle_shouts", heard.bind("mk_bundle"), func() -> bool: return sold, "market_shell")
	folk.trouble.add("ern", "mk_ern_shouts", heard.bind("mk_sofa"), func() -> bool: return sat, "", false)
	folk.trouble.add("stan", "mk_ern_shouts", heard.bind("mk_sofa"), func() -> bool: return sat, "", false)


func show_all() -> void:
	_shell.visible = heard("mk_bundle") and not shell
	_for_sale.visible = false
	_set_sofa()


func _set_sofa() -> void:
	var at := on(SOFA)
	_sofa.position = at + Vector3.UP * (0.0 if sat else CARRIED)
	for i in 2:
		var id: String = ["ern", "stan"][i]
		var s := -1.0 if i == 0 else 1.0
		if sat:
			put(id, at + Vector3(s * 0.78, SEAT - 0.05, 0.16), 0.0)
			does(id, "sit")
			folk.who(id)["reach"] = 0.6
		for k in 2:
			var b := body(id)
			_grips[i * 2 + k].position = (Vector3(0.14, 0.42, 0.34) if k == 0 else Vector3(-0.14, 0.42, 0.34)) * b.height if sat else (Vector3(0.17, 0.5, 0.42) if k == 0 else Vector3(-0.17, 0.5, 0.42)) * b.height


func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("mk_bundle") and not sold:
		if shell:
			out.append({"at": folk.who("bundle")["pos"], "id": "bundle", "quest": "market_shell", "kind": "talk"})
		else:
			out.append({"at": on(SHELL_AT), "id": "shell", "quest": "market_shell", "kind": "item", "lift": 1.4})
	return out


func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("mk_bundle") and not shell:
		out.append({"id": "shell", "at": on(SHELL_AT), "say": "pick up the shell", "far": 1.7})
	return out


func use(id: String) -> void:
	if id != "shell" or shell:
		return
	begin_scene()
	folk._turn_pip(on(SHELL_AT))
	if not folk.quick:
		folk.look_between(pip().position, on(SHELL_AT), 0.9)
	await folk.play("mk_shell_found")
	shell = true
	show_all()
	sound("pop", on(SHELL_AT), 0.0, 1.3)
	end_scene()
	town.call("say", "A shell, with a wiggly bit.")


func talk(id: String) -> void:
	if id == "bundle":
		if sold:
			await folk.play(folk.next_talk("mk_bundle_ok"))
			return
		frame(BUNDLE_AT + Vector2(-0.5, -1.9), on(BUNDLE_AT), Vector3(3.5, 1.7, -3.3), Vector3(-0.2, 0.85, -0.8))
		if shell:
			await _sell()
		else:
			await folk.play("mk_bundle" if not heard("mk_bundle") else "mk_bundle_again")
			QuestLog.start("market_shell")
			show_all()
	elif sat:
		await folk.play(folk.next_talk("mk_sofa_ok"))
	elif not heard("mk_sofa"):
		_by_the_sofa()
		await folk.play("mk_sofa", func(_i: int, text: String) -> void:
			if text.begins_with("(They both nod") and not folk.quick:
				for i in 2:   # each his own way, along the bridge
					var grip := _grips[i * 2]
					var was := grip.position
					var go := create_tween()
					go.tween_property(grip, "position", Vector3(0.25 if i == 0 else 0.25, 0.95, -0.55) * body(["ern", "stan"][i]).height, 0.3)
					go.tween_interval(1.5)
					go.tween_property(grip, "position", was, 0.3))
	elif not heard("mk_sofa_again"):
		_by_the_sofa()
		await folk.play("mk_sofa_again")
		await _sit_down()
	else:
		await _sit_down()


func _by_the_sofa() -> void:
	frame(SOFA + Vector2(-0.35, 2.0), on(SOFA), Vector3(0.5, 2.5, 6.2), Vector3(0, 0.45, 0.2))
	folk.firefly_at = on(SOFA) + Vector3(0.7, 1.15, 2.0)


func _sell() -> void:
	busy = true
	await folk.play("mk_bundle_shell", func(_i: int, text: String) -> void:
		if text.begins_with("(Mr Bundle puts"):
			_for_sale.visible = true
		elif text.begins_with("(Pip gives him"):
			_for_sale.visible = false
			if GameState.pebbles > 0:
				Shop.pay(-1)
			sound("ting", on(BUNDLE_AT))
			give("shell_string"))
	_for_sale.visible = false
	give("shell_string")
	sold = true
	await folk.play("mk_bundle_change")
	busy = false
	folk.paid(PAYS["bundle"])
	keep()


## Down goes the sofa, and all three are on it.
func _sit_down() -> void:
	busy = true
	_by_the_sofa()
	await folk.play("mk_sofa_sit", func(_i: int, text: String) -> void:
		if text.begins_with("(They put the sofa") and not folk.quick:
			create_tween().tween_property(_sofa, "position:y", on(SOFA).y, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			sound("slam", on(SOFA), -3.0, 0.7))
	sat = true
	_set_sofa()
	var look := pip().look
	var stood := on(SOFA + Vector2(0, 1.9))
	if not folk.quick:
		for id: String in ["ern", "stan"]:
			folk.who(id).erase("faces")
		pip().position = on(SOFA) + Vector3(0, SEAT - 0.02, 0.2)
		look.position = Vector3.ZERO
		look.rotation = Vector3.ZERO
		_pose.seat = SEAT / KartPip.SIZE
		_pose.perch = 1.0
		folk.firefly_at = on(SOFA) + Vector3(0.45, 1.75, 0.2)
		folk.view = [on(SOFA) + Vector3(0.7, 1.5, 4.3), on(SOFA) + Vector3(0, 0.95, 0)]
	await folk.play("mk_sofa_sat", func(_i: int, text: String) -> void:
		if text.begins_with("(A boat") and not folk.quick:   # from behind them, to see what they see
			folk.view = [on(SOFA) + Vector3(0.5, 3.0, -4.6), on(SOFA) + Vector3(0, 0.9, 3.5)])
	if not folk.quick:
		_pose.perch = 0.0
		pip().put(stood)
		folk.firefly_at = Vector3.INF
	busy = false
	folk.paid(PAYS["sofa"])
	keep()


func acts() -> Array[String]:
	return ["bundle", "ern", "stan", "shell"]


# --- Things made by script --------------------------------------------------------------------------------------------------------------------

func _make_shell() -> Node3D:
	var root := Node3D.new()
	PipMade.shell(root, 1.0)
	return root


func _build_barrel() -> void:
	var b := body("bundle")
	var tub := Node3D.new()
	tub.scale = Vector3(1.0, 0.6, 1.0) * b.height
	b.add_child(tub)
	for i in 14:   # staves, fat in the middle
		var a := TAU * i / 14.0
		for part: Array in [[0.24, 0.13, 0.13], [0.46, 0.13, -0.13]]:
			folk._box(Vector3(0.185, 0.235, 0.035), WOODEN if i % 2 == 0 else WOODEN.lightened(0.12), Vector3(sin(a) * 0.375, part[0], cos(a) * 0.375), Vector3(part[2], a, 0), tub)
	for y: float in [0.16, 0.35, 0.54]:
		var hoop := TorusMesh.new()
		hoop.outer_radius = 0.415 if y == 0.35 else 0.395
		hoop.inner_radius = hoop.outer_radius - 0.035
		hoop.rings = 24
		hoop.ring_segments = 6
		folk._thing(hoop, Color("5b5560"), Vector3(0, y, 0), Vector3.ZERO, tub)
	for s: float in [-1.0, 1.0]:   # braces over his shoulders
		for z: float in [0.3, -0.3]:
			PipWear._rod(tub, Vector3(s * 0.2, 0.56, z), Vector3(s * 0.17, 0.74, z * 0.5), 0.022, folk._shade(Color("c8553d")))


func _build_sofa() -> void:
	_sofa = Node3D.new()
	add_child(_sofa)
	folk._box(Vector3(2.5, 0.26, 0.85), PLUSH_2, Vector3(0, 0.27, 0), Vector3.ZERO, _sofa)
	for x: float in [-0.78, 0.0, 0.78]:
		folk._box(Vector3(0.76, 0.16, 0.78), PLUSH, Vector3(x, 0.44, 0.06), Vector3.ZERO, _sofa)
		folk._box(Vector3(0.76, 0.62, 0.2), PLUSH, Vector3(x, 0.8, -0.3), Vector3(-0.14, 0, 0), _sofa)
	for s: float in [-1.0, 1.0]:
		folk._box(Vector3(0.2, 0.42, 0.85), PLUSH_2, Vector3(s * 1.27, 0.5, 0), Vector3.ZERO, _sofa)
		folk._pole(0.15, 0.15, 0.87, PLUSH, Vector3(s * 1.27, 0.72, 0), Vector3(PI * 0.5, 0, 0), _sofa)
		for z: float in [-0.33, 0.33]:
			folk._pole(0.035, 0.05, 0.16, Color("5a3a28"), Vector3(s * 1.12, 0.08, z), Vector3.ZERO, _sofa)
	solid(on(SOFA), Vector3(2.7, 1.2, 0.9))


# --- Checking it ------------------------------------------------------------------------------------------------------------------------------

func check_all(ok: Callable) -> void:
	var who := await by(BUNDLE_AT + Vector2(-0.5, -1.9))
	ok.call(who == "bundle", "he can talk to Mr Bundle: %s" % who)
	await folk.talk(folk.who("bundle"))
	await folk.talk(folk.who("bundle"))
	ok.call(QuestLog.is_active("market_shell") and targets()[0]["id"] == "shell" and _shell.visible, "who would sell anything")
	town.call("put_pip", SHELL_AT + Vector2(0.6, 0.6))
	ok.call(near(pip().position) == "shell" and ground.can_walk(SHELL_AT + Vector2(0.6, 0.6)), "there is a shell")
	await use("shell")
	GameState.pebbles = 5
	await folk.talk(folk.who("bundle"))
	ok.call(sold and PipWear.on("neck") == "shell_string" and GameState.pebbles == 4 + int(PAYS["bundle"]), "and he buys it")
	await small_talk("bundle")
	who = await by(SOFA + Vector2(-1.2, 1.4))
	ok.call(who in ["ern", "stan"], "he can talk to the two with the sofa: %s" % who)
	await folk.talk(folk.who("ern"))
	await folk.talk(folk.who("stan"))
	ok.call(sat, "they sit down")
	await small_talk("stan")
	who = await by(SOFA + Vector2(0.9, 1.5))
	ok.call(who in ["ern", "stan"], "and can be talked to sitting: %s" % who)
