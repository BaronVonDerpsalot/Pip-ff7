class_name CypressHelping
extends HelpingQuest
## In trouble on Cypress Banks (THE-495): Mr Pellow, whom a butterfly has picked to sit on, and Mrs Joist, who has built a house round herself and forgotten the
## door. Their words: lines/helping/cypress.txt.

const KEPT: Array[String] = ["home", "thanked", "flat"]
const PELLOW := {"creature": "toad_gent_bright", "height": 1.0, "hue": 0.12}
const JOIST := {"creature": "mole_lady_bright", "height": 1.0}
const PELLOW_AT := Vector2(214, 206.5)
const TREE := Vector2(170, 184)            ## cypress.gd's tree of butterflies
const TREE_NEAR := 9.0
const HUT := Vector2(170, 258)             ## the middle of her house: its front looks north, to the top road
const DEEP := 1.9                          ## metres from its front to its back,
const WIDE := 2.3
const TALL := 2.3
const PANE := 1.25                         ## how high the middle of the window is: when the front is flat, that far out from the house
const PAYS := {"pellow": 20, "joist": 15}
const BOARD := Color("c99a62")
const BOARD_2 := Color("b9854f")
const ROOF := Color("8d5b78")
const WING := Color("ff9a2e")

var home := false                          ## the butterfly is back in its tree,
var thanked := false                       ## and Mr Pellow knows
var flat := false                          ## the front of Mrs Joist's house is down
var carrying := false                      ## it is on Pip. Not kept: saved half way, it is on Mr Pellow again
var _butterfly: Node3D
var _wings: Array[Node3D] = []
var _on_him := 0.0                         ## how far over it is, from Mr Pellow's nose to Pip's
var _off := Vector3.INF                    ## where it is, when it is on neither
var _front: Node3D


func cast() -> Dictionary:
	return {"pellow": [PELLOW, PELLOW_AT, PELLOW_AT + Vector2(-4, 3)], "joist": [JOIST, HUT + Vector2(0, -DEEP * 0.5 + 0.45), HUT + Vector2(0, -6)]}


func people() -> Dictionary:
	return {"pellow": "Mr Pellow", "joist": "Mrs Joist"}


func set_up() -> void:
	_make_butterfly()
	_build_hut()
	folk.trouble.add("pellow", "cy_pellow_shouts", heard.bind("cy_pellow"), func() -> bool: return thanked, "cypress_butterfly", false)
	folk.trouble.add("joist", "cy_joist_shouts", heard.bind("cy_joist"), func() -> bool: return flat, "", false)


func show_all() -> void:
	_butterfly.visible = not home
	_front.rotation.x = PI * 0.5 if flat else 0.0
	put("joist", on(HUT + Vector2(0, -DEEP * 0.5 + 0.45)) + Vector3.UP * (0.0 if flat else 0.16), PI)
	if flat:
		put("joist", on(HUT + Vector2(0, -DEEP * 0.5 + 0.1)), PI)


## The end of somebody's nose and which way it points, however they hold their head: `tall` and `out` are where it is when they stand still.
func _nose(of: Node3D, tall: float, out: float) -> Transform3D:
	var skel: Skeleton3D = of.find_children("*", "Skeleton3D", true, false)[0]
	var bone := -1
	for i in skel.get_bone_count():
		if skel.get_bone_name(i).to_lower().ends_with("head"):
			bone = i
	var size := of.global_basis.get_scale().y
	var still := of.global_transform.affine_inverse() * skel.global_transform
	var turned := still * skel.get_bone_global_pose(bone) * skel.get_bone_global_rest(bone).affine_inverse() * still.affine_inverse() if bone >= 0 else Transform3D.IDENTITY
	var now := of.global_transform * turned * Transform3D(Basis.IDENTITY, Vector3(0, tall, out) / size)
	return now.orthonormalized()


func _process(delta: float) -> void:
	_t += delta
	if home and _off == Vector3.INF:
		return
	_on_him = move_toward(_on_him, 1.0 if carrying else 0.0, delta * 0.8)
	var his := _nose(body("pellow"), 0.74, 0.25)
	var pips := _nose(pip().look, 0.68, 0.36)
	var k := smoothstep(0.0, 1.0, _on_him)
	_butterfly.position = _off if _off != Vector3.INF else his.origin.lerp(pips.origin, k) + Vector3.UP * sin(k * PI) * 0.7
	_butterfly.basis = his.basis.slerp(pips.basis, k)
	var fast := 0.0 < k and k < 1.0 or _off != Vector3.INF
	var open := 0.95 + 0.35 * sin(_t * (19.0 if fast else 2.1))
	for i in 2:
		_wings[i].rotation.z = (1.0 if i == 0 else -1.0) * open


func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("cy_pellow") and not thanked:
		if carrying:
			out.append({"at": on(TREE + Vector2(2.6, 2.6)), "id": "tree", "quest": "cypress_butterfly", "kind": "step", "lift": 3.0})
		else:
			out.append({"at": folk.who("pellow")["pos"], "id": "pellow", "quest": "cypress_butterfly", "kind": "talk"})
	return out


func talk(id: String) -> void:
	if id == "pellow":
		if thanked:
			await folk.play(folk.next_talk("cy_pellow_ok"))
		elif home:
			await folk.play("cy_pellow_thanks", func(_i: int, text: String) -> void:
				if text.begins_with("I made it a friend"):
					give("paper_butterfly"))
			give("paper_butterfly")
			thanked = true
			folk.paid(PAYS["pellow"])
			keep()
		elif carrying:
			await folk.play("cy_pellow_again")
		else:
			frame(PELLOW_AT + Vector2(-1.9, 0.9), on(PELLOW_AT), Vector3(0.9, 1.5, 3.9), Vector3(-0.9, 0.72, 0.3))
			await folk.play("cy_pellow" if not heard("cy_pellow") else "cy_pellow_back", func(_i: int, text: String) -> void:
				if text.contains("gets on"):
					carrying = true
					sound("rustle", on(PELLOW_AT), -8.0, 1.8))
			carrying = true
			QuestLog.start("cypress_butterfly")
	elif flat:
		await folk.play(folk.next_talk("cy_joist_ok"))
	else:
		_by_the_window()
		await folk.play("cy_joist" if not heard("cy_joist") else "cy_joist_again")


func farted() -> void:
	if not carrying:
		return
	carrying = false
	begin_scene()
	await folk.play("cy_butterfly_fart")
	end_scene()


func watch(_delta: float) -> void:
	if carrying and not busy and Vector2(pip().position.x, pip().position.z).distance_to(TREE) < TREE_NEAR:
		_lets_go()


func _lets_go() -> void:
	begin_scene()
	var from := _butterfly.position
	var up := on(TREE) + Vector3(0, 9.0, 0)
	if not folk.quick:
		var way := (pip().position - on(TREE)).normalized()
		folk._turn_pip(on(TREE))
		folk.view = [pip().position + way * 3.6 + Vector3(way.z * 1.6, 1.2, -way.x * 1.6), pip().position.lerp(on(TREE), 0.35) + Vector3.UP * 2.6]
	await folk.play("cy_butterfly_home", func(_i: int, text: String) -> void:
		if text.begins_with("(The butterfly looks") and not folk.quick:
			_off = from
			var go := create_tween()
			go.tween_interval(0.9)
			go.tween_method(func(k: float) -> void: _off = from.lerp(up, k) + Vector3(sin(k * 17.0), 0, cos(k * 13.0) - 1.0) * 0.5 * (1.0 - k), 0.0, 1.0, 3.6).set_trans(Tween.TRANS_SINE)
			go.tween_callback(func() -> void: _butterfly.visible = false))
	home = true
	carrying = false
	_off = Vector3.INF
	show_all()
	end_scene()


# --- Mrs Joist -----------------------------------------------------------------------------------------------------------------------------

func _window() -> Vector2:
	return HUT + Vector2(0, -DEEP * 0.5 - PANE)


func _by_the_window() -> void:
	frame(_window() + Vector2(0, 0.0), on(HUT), Vector3(-3.6, 1.9, -4.4), Vector3(0, 0.95, -1.5))


func wants_a_fart(id: String) -> bool:
	return id == "joist" and heard("cy_joist") and not flat


func fart_did_it(_id: String) -> void:
	begin_scene()
	_by_the_window()
	if not folk.quick:   # with his back to it
		folk._turn_pip(on(_window() + Vector2(0, -3)))
		folk.firefly_at = on(_window()) + Vector3(1.5, 1.6, -0.9)
	await folk.play("cy_joist_wall", func(_i: int, text: String) -> void:
		if text.begins_with("(The little house"):
			sound("squeak", on(HUT), 0.0, 0.5)
			if not folk.quick:
				var creak := create_tween()
				for a: float in [0.05, 0.02, 0.09]:
					creak.tween_property(_front, "rotation:x", a, 0.35)
		elif text.begins_with("(The whole front"):
			if not folk.quick:
				create_tween().tween_property(_front, "rotation:x", PI * 0.5, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				get_tree().create_timer(0.55).timeout.connect(sound.bind("slam", on(HUT), 3.0, 0.8)))
	flat = true
	show_all()
	if not folk.quick:
		folk._turn_pip(on(HUT))
	await folk.play("cy_joist_out", func(_i: int, text: String) -> void:
		if text.contains("have my hat"):
			give("joist_hat"))
	give("joist_hat")
	end_scene()
	folk.paid(PAYS["joist"])


func acts() -> Array[String]:
	return ["pellow", "joist", "fart", "tree"]


func act(what: String) -> void:
	if what == "tree":
		if carrying:
			town.call("put_pip", TREE + Vector2(4, 4))
			await _lets_go()
	else:
		await super(what)


# --- Things made by script -------------------------------------------------------------------------------------------------------------------

func _make_butterfly() -> void:
	_butterfly = Node3D.new()
	add_child(_butterfly)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = WING
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var dark := paint.duplicate() as StandardMaterial3D
	dark.albedo_color = Color("7c2f1c")
	for s: float in [1.0, -1.0]:
		var wing := Node3D.new()
		_butterfly.add_child(wing)
		_wings.append(wing)
		for w: Array in [[1.0, 0.005, paint], [1.0, -0.005, paint], [1.22, 0.0, dark]]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for rim: Array in [[Vector2(0.95, 0.42), Vector2(1.12, 0.80), Vector2(0.95, 1.08), Vector2(0.35, 0.88)], [Vector2(0.30, -0.08), Vector2(0.66, -0.12), Vector2(0.86, 0.14), Vector2(0.78, 0.44)]]:
				for i in 3:
					for uv: Vector2 in [Vector2(0, 0.45), rim[i], rim[i + 1]]:
						var p := (uv - Vector2(0.5, 0.5)) * float(w[0]) + Vector2(0.5, 0.5) if uv.x > 0.0 else uv
						st.add_vertex(Vector3(s * maxf(p.x, 0.0), w[1], p.y - 0.5) * 0.19)
			var mi := MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = w[2]
			wing.add_child(mi)
	folk._pole(0.011, 0.011, 0.14, Color("3a2430"), Vector3(0, 0.01, 0), Vector3(PI * 0.5, 0, 0), _butterfly)


## Four walls, one of them on a hinge at its foot, a window and a roof.
func _build_hut() -> void:
	var hut := Node3D.new()
	hut.position = on(HUT)
	hut.rotation.y = PI   # its front is its own +z
	add_child(hut)
	var walls := Node3D.new()
	hut.add_child(walls)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			folk._box(Vector3(0.08, TALL / 4.0 - 0.02, DEEP), BOARD if i % 2 == 0 else BOARD_2, Vector3(s * WIDE * 0.5, TALL * (i + 0.5) / 4.0, 0), Vector3.ZERO, walls)
	for i in 4:
		folk._box(Vector3(WIDE, TALL / 4.0 - 0.02, 0.08), BOARD_2 if i % 2 == 0 else BOARD, Vector3(0, TALL * (i + 0.5) / 4.0, -DEEP * 0.5), Vector3.ZERO, walls)
	folk._box(Vector3(WIDE + 0.06, 0.05, DEEP), Color("6b4a35"), Vector3(0, 0.03, 0), Vector3.ZERO, walls)
	for s: float in [-1.0, 1.0]:   # the roof, and what is under it at the back
		folk._box(Vector3(WIDE * 0.62 + 0.25, 0.1, DEEP + 0.5), ROOF, Vector3(s * (WIDE * 0.25 + 0.06), TALL + 0.34, 0), Vector3(0, 0, -s * 0.5), walls)
	folk._box(Vector3(0.3, 0.16, 0.3), Color("c8553d"), Vector3(0.5, TALL + 0.75, -0.3), Vector3.ZERO, walls)
	folk._box(Vector3(0.24, 0.5, 0.24), Color("c8553d"), Vector3(0.5, TALL + 0.5, -0.3), Vector3.ZERO, walls)
	_front = Node3D.new()
	_front.position = Vector3(0, 0.02, DEEP * 0.5 + 0.04)
	hut.add_child(_front)
	const HOLE := 0.5   # half the window
	var side := WIDE * 0.5 - HOLE
	for s: float in [-1.0, 1.0]:
		for i in 4:
			folk._box(Vector3(side, TALL / 4.0 - 0.02, 0.08), BOARD if i % 2 == 0 else BOARD_2, Vector3(s * (HOLE + side * 0.5), TALL * (i + 0.5) / 4.0, 0), Vector3.ZERO, _front)
		folk._box(Vector3(0.09, HOLE * 2.0 + 0.16, 0.14), Color("f2ead8"), Vector3(s * (HOLE + 0.02), PANE, 0.01), Vector3.ZERO, _front)
		folk._box(Vector3(HOLE * 2.0 + 0.2, 0.09, 0.14), Color("f2ead8"), Vector3(0, PANE + s * (HOLE + 0.02), 0.01), Vector3.ZERO, _front)
	folk._box(Vector3(HOLE * 2.0, PANE - HOLE, 0.08), BOARD_2, Vector3(0, (PANE - HOLE) * 0.5, 0), Vector3.ZERO, _front)
	folk._box(Vector3(HOLE * 2.0, TALL - PANE - HOLE, 0.08), BOARD, Vector3(0, TALL - (TALL - PANE - HOLE) * 0.5, 0), Vector3.ZERO, _front)
	for i in 3:   # the gable
		folk._box(Vector3(WIDE * (0.72 - 0.25 * i), 0.17, 0.08), BOARD_2 if i % 2 == 0 else BOARD, Vector3(0, TALL + 0.1 + 0.18 * i, 0), Vector3.ZERO, _front)
	solid(on(HUT + Vector2(0, 0.1)), Vector3(WIDE, 3.0, DEEP - 0.1))


# --- Checking it -----------------------------------------------------------------------------------------------------------------------------

func check_all(ok: Callable) -> void:
	var who := await by(PELLOW_AT + Vector2(-1.6, 0.9))
	ok.call(who == "pellow", "he can talk to Mr Pellow: %s" % who)
	await folk.talk(folk.who("pellow"))
	ok.call(carrying and QuestLog.is_active("cypress_butterfly") and targets()[0]["id"] == "tree", "the butterfly is on Pip")
	await folk.talk(folk.who("pellow"))
	folk._farting = false
	await folk.let_fart()
	await farted()
	ok.call(not carrying and targets()[0]["id"] == "pellow", "a fart sends it back")
	await folk.talk(folk.who("pellow"))
	town.call("put_pip", TREE + Vector2(5, 5))
	watch(0.1)
	while busy:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	ok.call(home and not carrying and not _butterfly.visible, "it is home")
	await folk.talk(folk.who("pellow"))
	ok.call(thanked and PipWear.on("head") == "paper_butterfly", "and Mr Pellow knows")
	await small_talk("pellow")
	who = await by(_window())
	ok.call(who == "joist", "he can talk to Mrs Joist through the window: %s" % who)
	ok.call(not wants_a_fart("joist"), "a fart before he has asked is only a fart")
	await folk.talk(folk.who("joist"))
	await folk.talk(folk.who("joist"))
	folk._farting = false
	await folk.let_fart()
	ok.call(flat and PipWear.on("head") == "joist_hat", "the front's off")
	await small_talk("joist")
