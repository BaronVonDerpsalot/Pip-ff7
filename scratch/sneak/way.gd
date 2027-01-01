extends Node
## Plays one room of a Cypress Banks test by one of its autopilot's ways, and prints what happened: for tuning a room.
##   godot --headless --fixed-fps 30 --path . res://scratch/sneak/way.tscn -- test=break_in room=0 way=door [trace] [most=60]
## test: sneak, break_in or heist. Starts the room where somebody coming that way would; `trace` prints a line every half second.

const STEP := 1.0 / 30.0


func _ready() -> void:
	var a := {"test": "sneak", "room": "0", "way": "", "most": "60"}
	for s in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var arena := (load("res://scenes/grey/cypress_%s.tscn" % a.test) as PackedScene).instantiate() as MinigameArena
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	var g := arena.game as SneakTest
	g._talk()
	g.autopilot = true
	if a.way != "":
		g.set("bot_way", a.way)
	var n := int(a.room)
	g.open_level(n)
	var t := 0.0
	while t < float(a.most) and g.level == n and not g._busy and g._state == "playing":
		await get_tree().process_frame
		t += STEP
		if a.has("trace") and int(t / STEP) % 15 == 0:
			var line := "%5.1f stop %d pip %.1f,%.1f ring %.2f%s" % [t, g._bot_i, g.pip_at.x, g.pip_at.z, g.seen, " creep" if g.creeping else ""]
			for w in g.guards:
				line += " | %s %.1f,%.1f yaw %.1f" % [w.state, w.at.x, w.at.z, w.yaw]
			print(line)
	print("WAY %s %s %s: %s after %.0f s, stop %d at %.1f,%.1f, half seen %d" % [a.test, a.room, a.way, "CAUGHT" if g.carried_down > 0 else "stuck" if t >= float(a.most) else "through", t, g._bot_i, g.pip_at.x, g.pip_at.z, g.glimpsed])
	get_tree().quit()
