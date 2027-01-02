class_name SluiceHelping
extends HelpingQuest
## In trouble at the Sluice Works (THE-495): Inspector Grice, going round over the roofs in a bucket he only got into to measure, and Miss Treadle, who has a goose in
## her organ. Their words: lines/helping/sluice.txt.

const KEPT: Array[String] = ["stopped", "goose_out"]
const GRICE := {"creature": "beetle_bright", "height": 1.0}
const TREADLE := {"creature": "newt_lady_bright", "height": 1.05}
const GOOSE := {"creature": "goose", "height": 0.95, "named": false}
const LEVER := Vector2(95.5, 117.5)        ## in front of the Winch Hall, by the west tow path
const DOWN := Vector2(93.6, 113.0)         ## where he climbs down: the rope goes over it
const PIPE := Vector2(109.4, 174)          ## the organ pipe with a goose in, one of sluice.gd's row,
const NEXT_PIPE := Vector2(109.4, 182)     ## and the one it fancies after that
const PIPE_TOP := 4.0
const TREADLE_AT := Vector2(106.4, 177.2)
const IN_BUCKET := -1.95                   ## his feet, from where the bucket hangs
const PACE := 2.4
const FAST := 11.0
const PAYS := {"grice": 25, "treadle": 15}

var stopped := false                       ## Inspector Grice is down
var goose_out := false
var _fast := false                         ## he has pulled it the wrong way. Not kept: it is only a minute's wait
var _handle: Node3D
var _line: MeshInstance3D
var _ride := 0                             ## which bucket he is in
var _landing := false
var _launching := false


func cast() -> Dictionary:
	return {"grice": [GRICE, DOWN, DOWN + Vector2(4, 3)], "treadle": [TREADLE, TREADLE_AT, PIPE + Vector2(0, 0.5)],
			"goose": [GOOSE, NEXT_PIPE + Vector2(-1.9, 0.2), NEXT_PIPE]}


func people() -> Dictionary:
	return {"grice": "Inspector Grice", "treadle": "Miss Treadle"}


func _turning() -> Turning:
	return town.get("turning")


func set_up() -> void:
	_build_lever()
	folk.trouble.add("grice", "sl_grice_shouts", heard.bind("sl_grice"), func() -> bool: return stopped, "sluice_bucket")
	folk.trouble.add("treadle", "sl_treadle_shouts", heard.bind("sl_treadle"), func() -> bool: return goose_out, "", false)


func show_all() -> void:
	var n := folk.who("grice")
	if stopped:
		put("grice", on(DOWN), TownFolk._towards(DOWN, DOWN + Vector2(4, 3)))
		n.erase("over")
		n.erase("reach")
	else:
		n["over"] = 20.0
		n["reach"] = 9.0
	if goose_out:
		put("goose", on(NEXT_PIPE + Vector2(-1.9, 0.2)), PI * 0.5)
	else:
		put("goose", on(PIPE) + Vector3.UP * (PIPE_TOP + 0.62), 0.4)
		body("goose").rotation.z = PI


func _process(delta: float) -> void:
	_t += delta
	if not stopped and not _landing and _turning() != null:
		_swing()
	if not goose_out and not _launching:   # its feet go
		body("goose").rotation = Vector3(0.10 * sin(_t * 9.0), 0.4 + 0.5 * sin(_t * 1.7), PI + 0.07 * sin(_t * 13.0))


## In his bucket. Out of sight of Pip he changes to one that is on its way to him, as nobody would wait three minutes for the same one.
func _swing() -> void:
	var cars := _turning()._riders
	var at := pip().position
	if not folk.talking and cars[_ride].position.distance_to(at + Vector3.UP * 12.0) > 62.0:
		var best := INF
		for i in cars.size():
			var ahead := cars[i].position + Vector3(sin(cars[i].rotation.y), 0, cos(cars[i].rotation.y)) * 30.0   # where it will be in a while
			var far := cars[i].position.distance_to(at)
			if far > 48.0 and ahead.distance_to(at) < best:
				best = ahead.distance_to(at)
				_ride = i
	var n := folk.who("grice")
	var car := cars[_ride]
	var b: Node3D = n["body"]
	b.position = car.transform * Vector3(0, IN_BUCKET, 0)
	b.rotation.y = atan2(at.x - b.position.x, at.z - b.position.z)
	n["pos"] = b.position
	n["turn"] = b.rotation.y
	n["path"] = PackedVector3Array([b.position])
	if folk.talking and n.has("faces"):   # the camera goes along with him
		var to := (at - b.position) * Vector3(1, 0, 1)
		var side := (to.normalized() if to.length() > 1.0 else Vector3.BACK)
		folk.view = [b.position + side * 5.0 + Vector3(0, -1.9, 0) + side.cross(Vector3.UP) * 2.4, b.position + Vector3.UP * 0.8]


func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("sl_grice") and not stopped:
		out.append({"at": on(LEVER), "id": "lever", "quest": "sluice_bucket", "kind": "step", "lift": 2.3})
	return out


func things() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if heard("sl_grice") and not stopped:
		out.append({"id": "lever", "at": on(LEVER), "say": "pull the lever", "far": 1.9})
	return out


func talk(id: String) -> void:
	match id:
		"grice":
			if stopped:
				await folk.play(folk.next_talk("sl_grice_ok"))
			else:
				await folk.play("sl_grice" if not heard("sl_grice") else "sl_grice_again")
				QuestLog.start("sluice_bucket")
		"treadle":
			if goose_out:
				await folk.play(folk.next_talk("sl_treadle_ok"))
			else:
				_by_the_pipe()
				await folk.play("sl_treadle" if not heard("sl_treadle") else "sl_treadle_again", func(_i: int, text: String) -> void:
					if text.begins_with("(Toot"):
						for i in 4:
							get_tree().create_timer(0.38 * i).timeout.connect(sound.bind("ting" if i < 3 else "boing", on(PIPE), 0.0, [0.7, 0.85, 1.0, 0.45][i]))
					elif text.begins_with("(There's a goose") and not folk.quick:
						folk.view = [on(PIPE) + Vector3(-4.6, 4.6, 2.8), on(PIPE) + Vector3(0, 3.7, 0)])


func use(id: String) -> void:
	if id != "lever" or stopped:
		return
	begin_scene()
	var at := on(LEVER)
	folk._turn_pip(at)
	if not _fast:
		if not folk.quick:
			folk.view = [pip().position + Vector3(5.0, 1.9, 5.2), pip().position + Vector3(-0.6, 1.3, -1.2)]
		_throw(0.7)
		_turning()._pace = FAST
		await folk.play("sl_lever_fast")
		_fast = true
		end_scene()
		return
	_throw(-0.7)
	await _down()


func _throw(to: float) -> void:
	sound("slam", on(LEVER), -2.0, 0.7)
	if folk.quick:
		_handle.rotation.z = to
	else:
		create_tween().tween_property(_handle, "rotation:z", to, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The rope stops with him over DOWN, and he comes down a line.
func _down() -> void:
	var turning := _turning()
	var b: Node3D = folk.who("grice")["body"]
	turning._pace = 0.0
	var over := on(DOWN)
	var rope := turning._rope
	var s := rope.get_closest_offset(over + Vector3.UP * 12.0)
	turning._gone = s - rope.get_baked_length() * _ride / turning._riders.size()
	turning.tick(0.0)
	_swing()
	_landing = true
	var from := b.position
	if not folk.quick:
		folk.view = [over + Vector3(6.5, 2.6, 7.5), over + Vector3(0, 6.2, 0)]
		var sway := create_tween()
		for i in 6:
			sway.tween_property(b, "position", from + Vector3(0, 0.0, 0.35 * (1.0 - i / 6.0) * (1.0 if i % 2 == 0 else -1.0)), 0.22)
	await folk.play("sl_lever_stop")
	_line.visible = true
	_line.position = Vector3(from.x, (from.y + over.y) * 0.5, from.z)
	_line.scale.y = from.y - over.y
	if not folk.quick:
		var go := create_tween()
		go.tween_method(func(k: float) -> void:
			b.position = from.lerp(over, k)
			b.rotation.y = k * 9.0
			folk.view = [over + Vector3(6.5, 2.6, 7.5).lerp(Vector3(2.9, 1.7, 3.9), k), over + Vector3(0, 6.2, 0).lerp(Vector3(0.4, 0.75, 0.4), k)], 0.0, 1.0, 2.6).set_trans(Tween.TRANS_SINE)
		await go.finished
		if not is_inside_tree():
			return
		pip().put(on(DOWN + Vector2(1.5, 1.1)))
		folk._turn_pip(over)
	stopped = true
	_landing = false
	_line.visible = false
	turning._pace = PACE
	show_all()
	folk.trouble.look()
	await folk.play("sl_grice_down", func(_i: int, text: String) -> void:
		if text.begins_with("(Inspector Grice climbs") and not folk.quick:
			var round_ := create_tween()
			round_.tween_method(func(k: float) -> void:
				b.position = over + Vector3(sin(k * TAU), 0, 1.0 - cos(k * TAU)) * 0.45
				b.rotation.y = k * TAU + PI * 0.5, 0.0, 2.0, 2.6)
			round_.tween_callback(show_all)
		elif text.contains("have my hat"):
			give("grice_hat"))
	give("grice_hat")
	show_all()
	end_scene()
	folk.paid(PAYS["grice"])


# --- The goose ----------------------------------------------------------------------------------------------------------------------------

func _by_the_pipe() -> void:
	frame(PIPE + Vector2(-2.1, 1.0), on(TREADLE_AT), Vector3(-4.8, 2.3, 3.0), Vector3(1.6, 1.15, -1.8))


func wants_a_fart(id: String) -> bool:
	return id == "treadle" and heard("sl_treadle") and not goose_out


func fart_did_it(_id: String) -> void:
	begin_scene()
	_launching = true
	var b := body("goose")
	if not folk.quick:
		pip().put(on(PIPE + Vector2(-1.1, 0.5)))
		folk._turn_pip(on(PIPE + Vector2(-9, 2)))
		folk.view = [on(PIPE) + Vector3(-7.5, 1.9, 6.0), on(PIPE) + Vector3(0.2, 3.1, 1.0)]
	var from := b.position
	var to := on(NEXT_PIPE + Vector2(-1.9, 0.2))
	var flight: Array[Tween] = [null]
	await folk.play("sl_goose_out", func(_i: int, text: String) -> void:
		if text.begins_with("(The pipe rumbles"):
			sound("squeak", from, 2.0, 0.35)
			if not folk.quick:
				var shake := create_tween()
				for i in 12:
					shake.tween_property(b, "position", from + Vector3(0.07 * (1.0 if i % 2 == 0 else -1.0), 0.015 * i, 0), 0.07)
		elif text.begins_with("(HOO"):
			sound("boing", from, 5.0, 0.4)
			sound("slide_up", from, 3.0, 0.9)
			if not folk.quick:
				flight[0] = create_tween()
				flight[0].tween_method(func(k: float) -> void:
					b.position = from.lerp(to, smoothstep(0.35, 1.0, k)) + Vector3.UP * 9.0 * sin(k * PI)
					b.rotation = Vector3(0, PI * 0.5 + k * TAU * 2.0, PI + minf(k * 1.25, 1.0) * PI * 3.0)
					folk.view = [on(PIPE) + Vector3(-10.5, 2.2, 8.5), (on(PIPE) + Vector3(0, 3.0, 2.0)).lerp(b.position, 0.55)], 0.0, 1.0, 3.2))
	if flight[0] != null and flight[0].is_running():
		await flight[0].finished
	goose_out = true
	_launching = false
	show_all()
	if not folk.quick:
		pip().put(on(TREADLE_AT + Vector2(-1.7, 0.4)))
		folk._turn_pip(on(TREADLE_AT))
		folk.view = [on(TREADLE_AT) + Vector3(-3.6, 1.9, 3.3), on(TREADLE_AT) + Vector3(0.2, 0.9, 0.6)]
	await folk.play("sl_treadle_thanks", func(_i: int, text: String) -> void:
		if text.begins_with("(She gives"):
			give("ear_muffs"))
	give("ear_muffs")
	end_scene()
	folk.paid(PAYS["treadle"])


func acts() -> Array[String]:
	return ["grice", "treadle", "fart", "lever"]


# --- Things made by script -------------------------------------------------------------------------------------------------------------------

func _build_lever() -> void:
	var at := Node3D.new()
	at.position = on(LEVER)
	at.rotation.y = 0.9
	add_child(at)
	folk._box(Vector3(0.95, 0.4, 0.6), Color("7a4b3c"), Vector3(0, 0.2, 0), Vector3.ZERO, at)
	folk._box(Vector3(0.75, 0.12, 0.45), Color("caa04a"), Vector3(0, 0.45, 0), Vector3.ZERO, at)
	_handle = Node3D.new()
	_handle.position = Vector3(0, 0.45, 0)
	at.add_child(_handle)
	folk._pole(0.05, 0.045, 1.15, Color("4b4650"), Vector3(0, 0.57, 0), Vector3.ZERO, _handle)
	folk._pole(0.1, 0.1, 0.42, Color("c8402f"), Vector3(0, 1.2, 0), Vector3.ZERO, _handle)
	solid(on(LEVER), Vector3(0.9, 1.2, 0.6), 0.9)
	_line = folk._pole(0.03, 0.03, 1.0, Color("cdb483"), Vector3.ZERO, Vector3.ZERO, self)
	_line.visible = false


# --- Checking it -----------------------------------------------------------------------------------------------------------------------------

func check_all(ok: Callable) -> void:
	# he is talked to as he goes over, so Pip waits for him by the tow path
	town.call("put_pip", Vector2(97.5, 140))
	var cam: Camera3D = town.get("cam")
	cam.position = pip().position + Vector3(0, 6, 8)
	var t := 0
	while folk.near(pip().position, true).get("id", "") != "grice" and t < 6000:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		t += 1
	ok.call(t < 2400, "he can shout up to Inspector Grice, who came round in %.0f s" % (t / 60.0))
	await folk.talk(folk.who("grice"))
	await folk.talk(folk.who("grice"))
	town.call("put_pip", LEVER + Vector2(1.1, 0.8))
	ok.call(near(pip().position) == "lever" and targets()[0]["id"] == "lever", "the lever is there to be pulled")
	await use("lever")
	ok.call(_turning()._pace == FAST and not stopped, "the wrong way")
	await use("lever")
	ok.call(stopped and PipWear.on("head") == "grice_hat" and folk.who("grice")["pos"].distance_to(on(DOWN)) < 0.1 and _turning()._pace == PACE, "and the right way")
	await small_talk("grice")
	var who := await by(TREADLE_AT + Vector2(-1.6, 0.2))
	ok.call(who == "treadle", "he can talk to Miss Treadle: %s" % who)
	await folk.talk(folk.who("treadle"))
	await folk.talk(folk.who("treadle"))
	folk._farting = false
	await folk.let_fart()
	ok.call(goose_out and PipWear.on("head") == "ear_muffs" and not busy, "the goose is out")
	await small_talk("treadle")
