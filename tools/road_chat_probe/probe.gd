extends Node
## How long Pip and Firefly can go on before they repeat themselves (RoadChat): hours of wandering round Wickwater in a few
## seconds, with no world. Prints what was said when it is asked to, how long a look costs, and when the first old one came up.
##   godot --headless --path . res://tools/road_chat_probe/probe.tscn -- [--hours=4] [--say]

const World := preload("res://scripts/district_3d.gd")
const TICK := 0.5


class Host extends Node3D:
	var _pip := Node3D.new()
	var _ran := 0.0
	var farts_let := 0
	var near: Array[String] = []
	var light := "day"

	func _init() -> void:
		add_child(_pip)

	func things_near() -> Array[String]:
		return near.duplicate()

	func light_now() -> String:
		return light


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	seed(7)
	var hours := 4.0
	var say := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--hours="):
			hours = float(a.trim_prefix("--hours="))
		say = say or a == "--say"
	GameState.reset()
	GameState.set_flag("ch:wk_arrive")
	var squares: Array = (JSON.parse_string(FileAccess.get_file_as_string("res://data/districts/wickwater.json")) as Dictionary)["squares"]
	var host := Host.new()
	add_child(host)
	var chat := RoadChat.new()
	host.add_child(chat)
	chat.setup(host, host._pip)
	RoadChat.chats()
	var looks: Array[int] = []
	var heard := {}
	var each: Array[int] = []
	var first_old := -1.0
	var was := ""
	var place := ""
	var worst := 0
	var t := 0.0
	while t < hours * 3600.0:
		if fmod(t, 25.0) < TICK:   # somewhere else every 25 seconds, half of it on the road between
			var sq: Dictionary = squares.pick_random()
			place = String(sq["name"]) if randf() < 0.5 else ""
			host.near.clear()
			for it: Dictionary in sq["place"]:
				var kind := World._sight_kind(it)
				if kind != "" and randf() < 0.4 and not host.near.has(kind):
					host.near.append(kind)
			host.near.append("grass" if place == "" else "house")
			host._ran = 7.0 if randf() < 0.2 else 0.0
			host.light = ["day", "day", "golden", "dusk", "night"][int(t / 1200.0) % 5]
			if randf() < 0.1:
				host.farts_let += 1
				host.near.append("farted")
		var from := Time.get_ticks_usec()
		chat.tick(TICK, true, false, place)
		var took := Time.get_ticks_usec() - from
		worst = maxi(worst, took)
		if took > 100:
			looks.append(took)
		var id := String(chat._chat.get("id", ""))
		if id != "" and id != was:
			if heard.has(id) and first_old < 0.0 and GameState.get_flag(RoadChat.HEARD + id):
				first_old = t
			heard[id] = true
			each.append(int(t / 3600.0))
			if say:
				print("%5.1f min  %-16s %s" % [t / 60.0, place, id])
				for l: Dictionary in chat._chat["lines"]:
					print("            %s: %s" % [l["who"], l["text"]])
		was = id
		t += TICK
	for h in int(hours):
		print("HOUR %d: %d chats" % [h + 1, each.count(h)])
	print("%d different chats of %d; the first old one after %.1f hours; slowest look %.1f ms, usual one %.2f" % [heard.size(), RoadChat.chats().size(),
			first_old / 3600.0, worst / 1000.0, looks.reduce(func(a: int, b: int) -> int: return a + b) / 1000.0 / looks.size()])
	print("PASS road chat" if first_old < 0.0 or first_old > 2.0 * 3600.0 else "FAIL road chat: an old one in the first two hours")
	GameState.reset()
	get_tree().quit()
