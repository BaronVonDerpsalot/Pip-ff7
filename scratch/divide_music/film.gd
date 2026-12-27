extends Node
## Walks The Divide's song through everything it does and films it (THE-365):
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 480x270 --write-movie /tmp/divide.avi --fixed-fps 15 res://scratch/divide_music/film.tscn
## Add `-- --sound` for the sound without the picture. Every frame's shares go to /tmp/divide_shares.csv (time, what is on, one column a stem, the cutoff), for check.py.

var town: Node3D
var _doing := "start"
var _t := 0.0
var _log: FileAccess
var _label := Label.new()


func _ready() -> void:
	_log = FileAccess.open("/tmp/divide_shares.csv", FileAccess.WRITE)
	town = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(town)
	var over := CanvasLayer.new()
	over.layer = 120
	add_child(over)
	_label.add_theme_font_size_override("font_size", 54)
	_label.add_theme_constant_override("outline_size", 14)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.position = Vector2(40, 90)
	over.add_child(_label)
	get_viewport().disable_3d = OS.get_cmdline_user_args().has("--sound")   # the sound alone, many times faster
	_run()


func _process(delta: float) -> void:
	_t += delta
	var m := Music.current()
	if m == null or m.track == null or m._stream == null:
		return
	var out := PackedStringArray(["%.3f" % _t, _doing])
	for i in m.track.stems.size():
		out.append("%.4f" % db_to_linear(m._stream.get_sync_stream_volume(i)))
	out.append("%.0f" % (m._low_pass.cutoff_hz if m._low_pass != null else 20000.0))
	out.append("%.3f" % (m.music_time() / m.track.seconds_per_beat()))
	_log.store_csv_line(out)


func _now(what: String) -> void:
	_doing = what
	_label.text = what
	print("STEP %.2f %s" % [_t, what])


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _stand(at: Vector2) -> void:
	var g: TownGround = town.get("ground")
	for r in 30:
		for k in 12:
			var p := at + Vector2.from_angle(TAU * k / 12.0) * r * 0.5
			if g.can_walk(p) and g.water_at(p) < -0.1 and g.house_at(p, 0.6) < 0:
				town.call("put_pip", p)
				return


func _press() -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = "talk"
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame


## Reads whoever is talking out, a press every so often.
func _read(folk: TownFolk) -> void:
	await _wait(0.5)
	var until := _t + 25.0
	while folk.talking and _t < until:
		await _wait(0.6)
		if folk.talking:
			await _press()
	if folk.talking:
		print("STILL TALKING ", folk.said)


func _run() -> void:
	await _wait(1.0)
	var folk: DivideFolk = town.get("folk")
	var g: TownGround = town.get("ground")
	_now("The Archduke's bank")
	_stand(Vector2(56, 150))
	await _wait(9.0)
	_now("The ferry over")
	var ferry: PackedVector2Array = g.way("ferry")["line"]
	town.call("put_pip", ferry[0])
	await town.call("_ride")
	_now("The Duchess's bank")
	_stand(Vector2(150, 150))
	await _wait(8.0)
	var duchess: Dictionary = folk.who("duchess")
	_stand(Vector2(duchess["pos"].x, duchess["pos"].z) + Vector2(-1.6, 0))
	_now("Talking to the Duchess")
	await _wait(1.0)
	folk.talk(duchess)
	await _read(folk)
	_now("After the talk")
	await _wait(3.0)
	_stand(Vector2(duchess["pos"].x, duchess["pos"].z) + Vector2(-1.6, 0))   # she may have moved on
	_now("A fart at the Duchess")
	print("  %.1f m from her, %s" % [(duchess["pos"] as Vector3).distance_to((town.get("pip") as Node3D).position), duchess.keys()])
	folk.let_fart()
	await _wait(1.6)
	await _read(folk)
	_now("After the fart")
	await _wait(5.0)
	_now("Near the murk on the gate")
	_stand((town.get("_hinges")[0]["foot"] as Vector2) - (town.get("_hinges")[0]["dir"] as Vector2) * 4.0)
	await _wait(7.0)
	_now("A fart by the murk")
	folk.let_fart()
	await _wait(5.0)
	_now("The bridge comes down")
	town.call("free_gate", true)
	await _wait(12.0)
	var crowd := Vector3.ZERO
	var most := 0
	for n in folk.folk:
		var close := folk.folk.filter(func(o: Dictionary) -> bool: return (o["pos"] as Vector3).distance_to(n["pos"]) < 4.0).size()
		if n.get("id", "") not in ["archduke", "duchess"] and close > most and (n["pos"] as Vector3).distance_to(duchess["pos"]) > 8.0 and (n["pos"] as Vector3).distance_to(folk.who("archduke")["pos"]) > 8.0:
			most = close
			crowd = n["pos"]
	_stand(Vector2(crowd.x, crowd.z) + Vector2(1.5, 0))
	for i in 3:
		_now("In company: fart %d" % (i + 1))
		folk.let_fart()
		await _wait(2.6)
	_now("The band has stopped" if (town.get("tune") as DivideMusic).stops > 0 else "IT DID NOT STOP (%d close)" % most)
	await _wait(10.0)
	_log.close()
	print("DONE %.1f" % _t)
	get_tree().quit()
