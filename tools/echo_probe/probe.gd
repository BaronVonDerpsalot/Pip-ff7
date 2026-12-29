extends Node
## The cave's echo (THE-388): it is on only in the cave, and a fart there rings on where one outside has stopped.
##   godot --headless --path . res://tools/echo_probe/probe.tscn

var _town: Node3D
var _fails := 0


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s  %s" % ["PASS" if good else "FAIL", what])


func _wait(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


## The loudness on the Effects bus between 1.6 and 2.4 s after a fart, long after the fart itself.
func _tail() -> float:
	var bus := AudioServer.get_bus_index("Effects")
	var tape := AudioEffectRecord.new()
	AudioServer.add_bus_effect(bus, tape)   # after the echo, so it hears it
	var sounds := PipSounds.new()
	add_child(sounds)
	sounds.fart(1.0)
	await _wait(1.6)
	tape.set_recording_active(true)
	await _wait(0.8)
	tape.set_recording_active(false)
	var wav := tape.get_recording()
	AudioServer.remove_bus_effect(bus, AudioServer.get_bus_effect_count(bus) - 1)
	sounds.queue_free()
	if wav == null or wav.data.is_empty():
		return 0.0
	var sum := 0.0
	var n := wav.data.size() / 2
	for i in n:
		var v := wav.data.decode_s16(i * 2) / 32768.0
		sum += v * v
	return sqrt(sum / n)


func _ready() -> void:
	GameSettings.ensure()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(GameSettings.BEDS), true)   # the wind and water would drown the tail
	_town = (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	add_child(_town)
	while not bool(_town.get("built")):
		await get_tree().process_frame
	await _wait(1.0)
	var echo := _town.find_children("*", "CaveEcho", false, false)
	if echo.is_empty():
		for c in _town.get_children():
			if c is CaveEcho:
				echo.append(c)
	_ok(echo.size() == 1, "The Divide has an echo ready")
	var e := echo[0] as CaveEcho
	_town.call("put_pip", Vector2(60, 120))
	await _wait(1.5)
	_ok(e.amount == 0.0, "none out in the town")
	var dry: float = await _tail()
	for rock in _town.get("ground").rocks:
		if rock.cave.is_empty():
			continue
		var line: PackedVector2Array = rock.cave["line"]
		var mid := line.size() / 2
		_town.call("put_pip", line[mid], rock.cave["floor"][mid] + 1.0)
	await _wait(1.0)
	_ok(e.amount == 1.0, "all of it in the cave")
	var wet: float = await _tail()
	_ok(wet > dry * 3.0 and wet > 0.001, "a fart rings on: %.5f in the cave, %.5f outside, two seconds after" % [wet, dry])
	get_tree().paused = true
	await _wait(0.2)
	_ok(e.amount == 0.0, "a menu in there has none")
	get_tree().paused = false
	await _wait(1.0)
	_town.call("put_pip", Vector2(60, 120))
	await _wait(1.5)
	_ok(e.amount == 0.0, "and it dies away once he is out")
	print("%d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
