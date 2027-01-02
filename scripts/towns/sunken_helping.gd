class_name SunkenHelping
extends HelpingQuest
## In trouble in the Sunken Quarter (THE-495): Mrs Tidewell, who wonders if she shut her front door before the sea came in, and Bartle, a diver whose lamp has gone out.
## Quiet ones, as the place is, and away from its own four moments. Their words: lines/helping/sunken.txt.

const KEPT: Array[String] = ["looked", "told", "up"]
const TIDEWELL := {"creature": "snail_lady_bright", "height": 1.5}
const BARTLE := {"creature": "newt_bright", "height": 0.95, "hue": 0.45}
const TIDEWELL_AT := Vector2(227.6, 43.6)
const DOOR := Vector2(138.2, 53.4)         ## number nine, on the Long Street: its front looks south
const STREET := Vector2(185, 168)          ## the Long Street, by the Old Square (he can't step down off that): where Bartle has stopped,
const WALL := Vector2(232.5, 228)          ## and where he stands once he is up
const DRY := 2.2                           ## metres: as high as this, they are up
const BEHIND := 1.5                        ## how far he keeps behind Pip
const PAYS := {"tidewell": 20, "bartle": 25}
const BLUE := Color("3f7fa8")
const STONE := Color("e6dfcf")
const FISHES: Array[Color] = [Color("ffb25e"), Color("7fd8e8"), Color("ff8fa3"), Color("ffe08a"), Color("bfa2ff")]

var looked := false                        ## he has seen number nine,
var told := false                          ## and Mrs Tidewell knows
var up := false                            ## Bartle is out
var leading := false                       ## Firefly is in his lamp, and he is coming. Not kept: saved half way, he is back in the square
var _fish: Array[Node3D] = []
var _helmet: Node3D
var _lamp: Node3D
var _glow: OmniLight3D
var _trail: Array[Vector3] = []
var _late := 0.0                           ## the last fish has stopped to look


func cast() -> Dictionary:
	return {"tidewell": [TIDEWELL, TIDEWELL_AT, TIDEWELL_AT + Vector2(-3, 4)], "bartle": [BARTLE, STREET, STREET + Vector2(2, 5)]}


func people() -> Dictionary:
	return {"tidewell": "Mrs Tidewell", "bartle": "Bartle"}


func set_up() -> void:
	_build_number_nine()
	_dress_bartle()
	folk.trouble.add("tidewell", "sk_tidewell_shouts", heard.bind("sk_tidewell"), func() -> bool: return told, "sunken_door", false)
	folk.trouble.add("bartle", "sk_bartle_shouts", heard.bind("sk_bartle"), func() -> bool: return up, "sunken_lamp", false)


func show_all() -> void:
	_helmet.visible = not up
	_lamp.visible = not up
	if up:
		put("bartle", on(WALL), TownFolk._towards(WALL, WALL + Vector2(-4, 2)))
	elif not leading:
		put("bartle", on(STREET), TownFolk._towards(STREET, STREET + Vector2(2, 5)))
	_tide_is()


## Down in the streets there is only him while the sea is out.
func _tide_is() -> void:
	var n := folk.who("bartle")
	if up or leading or ground.tide == "low" and ground.level < 0.0:
		n.erase("gone")
	else:
		n["gone"] = true


func _process(delta: float) -> void:
	_t += delta
	_tide_is()
	_late = move_toward(_late, 0.0, delta)
	for i in _fish.size():   # in at the door, and up the stairs
		var f := _fish[i]
		var k := fposmod(_t * 0.085 + float(i) / _fish.size(), 1.0)
		if i == 0 and _late > 0.0:
			_t -= delta * 0.9   # they all wait for it
		var way := _up_the_stairs(k)
		var ahead := _up_the_stairs(minf(k + 0.01, 1.0))
		f.position = way + Vector3(0, 0.05 * sin(_t * 3.0 + i), 0)
		var to := ahead - way
		f.rotation.y = lerp_angle(f.rotation.y, 0.0, 0.1) if i == 0 and _late > 0.0 else atan2(to.x, to.z) + 0.25 * sin(_t * 8.0 + i * 2.0)
		f.scale = Vector3.ONE * smoothstep(0.0, 0.07, k) * (1.0 - smoothstep(0.92, 1.0, k)) * (0.75 if i == 2 else 1.0)
	_glow.light_energy = 1.6 if leading else 0.0


func _up_the_stairs(k: float) -> Vector3:
	var pts: Array[Vector3] = [Vector3(1.9, 1.0, 2.6), Vector3(0.1, 0.95, 1.3), Vector3(0, 0.95, -0.4), Vector3(0.0, 1.15, -1.2), Vector3(0.0, 2.95, -3.5), Vector3(0.6, 3.4, -4.6)]
	var at := k * (pts.size() - 1)
	var i := mini(int(at), pts.size() - 2)
	return pts[i].lerp(pts[i + 1], at - i)


func holds_the_tide() -> bool:
	return leading


func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("sk_tidewell") and not told:
		if looked:
			out.append({"at": folk.who("tidewell")["pos"], "id": "tidewell", "quest": "sunken_door", "kind": "talk"})
		else:
			out.append({"at": on(DOOR + Vector2(0, 1.0)), "id": "door", "quest": "sunken_door", "kind": "step", "lift": 3.3})
	if heard("sk_bartle") and not up:
		out.append({"at": on(WALL) if leading else on(STREET), "id": "wall" if leading else "bartle", "quest": "sunken_lamp", "kind": "step" if leading else "talk"})
	return out


func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("sk_tidewell") and not looked:
		out.append({"id": "door", "at": on(DOOR + Vector2(0, 1.2)), "say": "look in", "far": 2.0})
	return out


func use(id: String) -> void:
	if id != "door" or looked:
		return
	begin_scene()
	frame(DOOR + Vector2(-0.9, 2.3), on(DOOR), Vector3(2.6, 2.0, 5.8), Vector3(0, 0.85, -0.6))
	await folk.play("sk_door", func(_i: int, text: String) -> void:
		if text.begins_with("(One of them"):
			_late = 3.0)
	looked = true
	end_scene()


func talk(id: String) -> void:
	if id == "tidewell":
		if told:
			await folk.play(folk.next_talk("sk_tidewell_ok"))
		elif looked:
			await folk.play("sk_tidewell_told", func(_i: int, text: String) -> void:
				if text.contains("have the key"):
					give("number_nine_key"))
			give("number_nine_key")
			told = true
			folk.paid(PAYS["tidewell"])
			keep()
		else:
			await folk.play("sk_tidewell" if not heard("sk_tidewell") else "sk_tidewell_again")
			QuestLog.start("sunken_door")
	elif up:
		await folk.play(folk.next_talk("sk_bartle_ok"))
	elif leading:
		await folk.play("sk_bartle_again")
	else:
		await folk.play("sk_bartle" if not heard("sk_bartle") else "sk_bartle_more", func(_i: int, text: String) -> void:
			if text.contains("into the lamp"):
				_follow_him())
		_follow_him()
		QuestLog.start("sunken_lamp")


func _follow_him() -> void:
	leading = true
	_trail = [pip().position]


func watch(delta: float) -> void:
	if not leading:
		return
	folk.firefly_at = _lamp.global_position + Vector3(0, -0.02, 0)
	var at := pip().position
	if _trail.is_empty() or _trail[-1].distance_to(at) > 0.3:
		_trail.append(at)
	var n := folk.who("bartle")
	var b: Node3D = n["body"]
	var off := Vector2(at.x - b.position.x, at.z - b.position.z).length()
	var go := clampf((off - BEHIND) * 2.2, 0.0, 7.5) * delta
	var was := b.position
	while go > 0.0 and not _trail.is_empty():
		var d := b.position.distance_to(_trail[0])
		if d <= go:
			b.position = _trail.pop_front()
			go -= d
		else:
			b.position = b.position.move_toward(_trail[0], go)
			go = 0.0
	var to := b.position - was
	if Vector2(to.x, to.z).length() > 0.002:
		n["turn"] = atan2(to.x, to.z)
		b.rotation.y = lerp_angle(b.rotation.y, n["turn"], minf(1.0, delta * 9.0))
		does("bartle", "walk")
	elif off < BEHIND + 0.3:
		does("bartle", "idle")
	n["pos"] = b.position
	n["path"] = PackedVector3Array([b.position])
	if at.y > DRY and b.position.y > DRY - 0.6:
		_up()


func _up() -> void:
	begin_scene()
	var n := folk.who("bartle")
	var b: Node3D = n["body"]
	does("bartle", "idle")
	folk._turn_pip(b.position)
	b.rotation.y = TownFolk._towards(Vector2(b.position.x, b.position.z), Vector2(pip().position.x, pip().position.z))
	n["turn"] = b.rotation.y
	if not folk.quick:
		folk.frame_two(b.position, n)
		folk.firefly_at = Vector3.INF
	await folk.play("sk_bartle_up", func(_i: int, text: String) -> void:
		if text.begins_with("(He takes off"):
			_helmet.visible = false)
	leading = false
	up = true
	_helmet.visible = false
	_lamp.visible = false
	await folk.play("sk_bartle_helmet")
	give("diving_helmet")
	(n["stops"] as Array)[0]["at"] = b.position
	end_scene()
	folk.paid(PAYS["bartle"])


func acts() -> Array[String]:
	return ["tidewell", "bartle", "door", "wall"]


func act(what: String) -> void:
	if what == "door" and ground.tide != "low":
		return
	if what == "wall":
		if leading:
			town.call("put_pip", WALL)
			_trail = [on(WALL)]
			body("bartle").position = on(WALL + Vector2(1, 1))
			await _up()
	else:
		await super(what)


# --- Things made by script --------------------------------------------------------------------------------------------------------------------

## All there is left of it: the front step, the door, one wall and the stairs.
func _build_number_nine() -> void:
	var house := Node3D.new()
	house.position = on(DOOR)
	add_child(house)
	folk._box(Vector3(2.0, 0.16, 0.9), STONE, Vector3(0, 0.08, 0.55), Vector3.ZERO, house)
	for s: float in [-1.0, 1.0]:
		folk._box(Vector3(0.26, 2.5, 0.34), STONE, Vector3(s * 0.78, 1.25, 0), Vector3.ZERO, house)
	folk._box(Vector3(2.1, 0.3, 0.42), STONE, Vector3(0, 2.62, 0), Vector3.ZERO, house)
	for part: Array in [[-1.45, 1.0, 1.1], [1.4, 0.95, 1.7]]:   # the wall either side, as the sea left it
		folk._box(Vector3(part[1], part[2], 0.3), STONE.darkened(0.08), Vector3(part[0], float(part[2]) * 0.5, -0.02), Vector3(0, 0, 0.03), house)
	var hinge := Node3D.new()   # the door, back against the hall wall
	hinge.position = Vector3(0.62, 0.0, 0.0)
	hinge.rotation.y = -1.95
	house.add_child(hinge)
	folk._box(Vector3(1.22, 2.3, 0.09), BLUE, Vector3(-0.61, 1.33, 0), Vector3.ZERO, hinge)
	for y: float in [0.85, 1.8]:
		for x: float in [-0.9, -0.34]:
			folk._box(Vector3(0.4, 0.68, 0.12), BLUE.darkened(0.16), Vector3(x, y, 0), Vector3.ZERO, hinge)
	var knob := SphereMesh.new()
	knob.radius = 0.06
	knob.height = 0.12
	folk._thing(knob, Color("e0b64a"), Vector3(-1.08, 1.28, 0.09), Vector3.ZERO, hinge)
	var nine := Label3D.new()
	nine.text = "9"
	nine.font_size = 72
	nine.pixel_size = 0.005
	nine.outline_size = 0
	nine.modulate = Color("37506a")
	nine.position = Vector3(0, 2.62, 0.22)
	house.add_child(nine)
	UIStyle.paint_sign(nine, "notice")
	folk._box(Vector3(1.9, 0.08, 3.0), Color("b9a68e"), Vector3(0, 0.1, -1.4), Vector3.ZERO, house)
	for i in 9:   # up to nowhere
		folk._box(Vector3(1.15, 0.24 * (i + 1), 0.32), STONE.darkened(0.04 * (i % 2)), Vector3(0, 0.12 * (i + 1), -1.35 - 0.3 * i), Vector3.ZERO, house)
		if i % 2 == 0:
			folk._pole(0.035, 0.035, 0.8, Color("8a5f48"), Vector3(0.52, 0.24 * (i + 1) + 0.4, -1.35 - 0.3 * i), Vector3.ZERO, house)
	PipWear._rod(house, Vector3(0.52, 1.05, -1.35), Vector3(0.52, 2.98, -3.75), 0.05, folk._shade(Color("a9765a")))
	solid(on(DOOR + Vector2(0, -2.3)), Vector3(1.3, 2.4, 2.9))
	for s: float in [-1.0, 1.0]:
		solid(on(DOOR) + Vector3(s * 1.5, 0, 0), Vector3(1.7, 2.4, 0.4))
	for i in 7:
		var f := Node3D.new()
		house.add_child(f)
		var big := SphereMesh.new()
		big.radius = 0.11
		big.height = 0.22
		big.radial_segments = 12
		big.rings = 6
		var mid := folk._thing(big, FISHES[i % FISHES.size()], Vector3.ZERO, Vector3.ZERO, f)
		mid.scale = Vector3(0.6, 1.0, 1.7)
		var tail := PrismMesh.new()
		tail.size = Vector3(0.2, 0.17, 0.03)
		folk._thing(tail, FISHES[i % FISHES.size()].darkened(0.15), Vector3(0, 0, -0.22), Vector3(PI * 0.5, 0, PI * 0.5), f)
		for s: float in [-1.0, 1.0]:
			var eye := SphereMesh.new()
			eye.radius = 0.022
			eye.height = 0.044
			folk._thing(eye, Color("2a2230"), Vector3(s * 0.058, 0.03, 0.11), Vector3.ZERO, f)
		_fish.append(f)


func _dress_bartle() -> void:
	var b := body("bartle")
	_helmet = Node3D.new()
	b.add_child(_helmet)
	var made := PipMade.make("diving_helmet")
	made.scale = Vector3.ONE * 0.2 * b.height
	made.position = Vector3(0, 0.74 * b.height - 3.6 * 0.2 * b.height, 0.02)
	_helmet.add_child(made)
	var hands := hold("bartle", Vector3(0.10, 0.44, 0.36), Vector3(-0.10, 0.44, 0.36))
	_lamp = Node3D.new()
	_lamp.position = Vector3(0, 0.36, 0.42) * b.height
	b.add_child(_lamp)
	for y: float in [-0.13, 0.15]:
		folk._pole(0.11, 0.11, 0.04, Color("b98a3c"), Vector3(0, y, 0), Vector3.ZERO, _lamp)
	for i in 4:
		folk._pole(0.012, 0.012, 0.28, Color("b98a3c"), Vector3(cos(i * PI * 0.5) * 0.095, 0.01, sin(i * PI * 0.5) * 0.095), Vector3.ZERO, _lamp)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(1.0, 0.8, 0.45)
	_glow.omni_range = 7.0
	_glow.light_energy = 0.0
	_lamp.add_child(_glow)
	if not hands.is_empty():
		hands[0].name = "Lamp hand"


# --- Checking it ------------------------------------------------------------------------------------------------------------------------------

func check_all(ok: Callable) -> void:
	town.call("set_tide", "high", true)
	await get_tree().process_frame
	ok.call(folk.who("bartle").has("gone") and not folk.who("tidewell").has("gone"), "with the sea in, only Mrs Tidewell is there")
	var who := await by(TIDEWELL_AT + Vector2(-1.2, 1.2))
	ok.call(who == "tidewell", "he can talk to Mrs Tidewell: %s" % who)
	await folk.talk(folk.who("tidewell"))
	await folk.talk(folk.who("tidewell"))
	town.call("set_tide", "low", true)
	await get_tree().process_frame
	town.call("put_pip", DOOR + Vector2(0, 2.4))
	ok.call(ground.can_walk(DOOR + Vector2(0, 2.4)) and near(pip().position) == "door" and targets()[0]["id"] == "door", "number nine is there when it's out")
	await use("door")
	await folk.talk(folk.who("tidewell"))
	ok.call(looked and told and PipWear.on("neck") == "number_nine_key", "and she knows")
	await small_talk("tidewell")
	who = await by(STREET + Vector2(1.0, 1.4))
	ok.call(who == "bartle", "he can talk to Bartle: %s" % who)
	await folk.talk(folk.who("bartle"))
	await folk.talk(folk.who("bartle"))
	ok.call(leading and holds_the_tide() and targets()[0]["id"] == "wall", "who has Firefly in his lamp")
	leading = false
	show_all()
	await folk.talk(folk.who("bartle"))
	# and now he really leads him out, by the end of the Long Street
	var path := PackedVector2Array([Vector2(213, 186), Vector2(216, 216), Vector2(192, 237.5), Vector2(206, 237), Vector2(230, 236), WALL])
	var worst := 0.0
	var t := 0
	for p in path:
		while Vector2(pip().position.x, pip().position.z).distance_to(p) > 0.9 and t < 4000 and not busy and not up:
			town.call("step", (p - Vector2(pip().position.x, pip().position.z)).normalized(), 1.0 / 60.0)
			watch(1.0 / 60.0)
			worst = maxf(worst, body("bartle").position.distance_to(pip().position))
			t += 1
			if t % 30 == 0:
				await get_tree().physics_frame
				if not is_inside_tree():
					return
	for i in 120:
		if up:
			break
		watch(1.0 / 60.0)
		await get_tree().process_frame
		if not is_inside_tree():
			return
	ok.call(up and PipWear.on("head") == "diving_helmet" and worst < 6.0, "he brings him up in %.0f s, never more than %.1f m behind" % [t / 60.0, worst])
	await small_talk("bartle")
