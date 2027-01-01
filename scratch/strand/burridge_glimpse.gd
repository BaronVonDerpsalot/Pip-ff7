extends Node
## Pictures of calling on Mrs Burridge again (THE-449), line by line, and the lamp by her hatch:
##   xvfb-run -a godot --path . --rendering-method gl_compatibility --fixed-fps 60 --resolution 1280x720 res://scratch/strand/burridge_glimpse.tscn -- <dir>

var town: Node3D
var dir := ""
var only: PackedStringArray = []       ## --only=d_key_7,... for some of the pictures


func _ready() -> void:
	dir = OS.get_cmdline_user_args()[0]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=").split(",")
	RenderingServer.render_loop_enabled = false   # only the pictures are drawn; needs --fixed-fps
	GameState.set_flag("firefly_joined", true)
	town = (load("res://scenes/grey/strand.tscn") as PackedScene).instantiate()
	add_child(town)
	while not town.built:
		await get_tree().process_frame
	_go.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func snap(named: String) -> void:
	if not only.is_empty() and not named in only:
		return
	RenderingServer.render_loop_enabled = true
	await _frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dir + "/" + named + ".png")
	RenderingServer.render_loop_enabled = false
	print("pic ", named)


func _call(named: String) -> void:
	var over := [false]
	var run := func() -> void:
		await town.quest.call_on_her()
		over[0] = true
	run.call()
	var line := 0
	var waited := 0
	while not over[0] and waited < 1500:
		await _frames(1)
		waited += 1
		var all := get_tree().root.find_children("*", "DialogueBox", true, false)
		var b: DialogueBox = null if all.is_empty() else all[-1]
		if b == null or not b.visible or b.is_queued_for_deletion():
			continue
		await _frames(70)
		await snap("%s_%d" % [named, line])
		b._next()
		line += 1
		waited = 0
		await _frames(3)
	print(named, " lines ", line, " got ", town.quest.burridge_got, " pebbles ", GameState.pebbles)


func _go() -> void:
	var quest: StrandQuest = town.quest
	for id: String in ["st_arrive", "st_signs", "st_burridge_hatch", "st_bell_first"]:
		town.folk.heard[id] = 1
	quest.found_hatch = true
	quest.dig.emptied("d5", true)
	town.set_tide("low", true)
	var at: Vector2 = quest.dig.spots["d5"]["at"]
	town.put_pip(at + Vector2(-1.6, -0.6))
	town._yaw = atan2(-1.0, -0.4)
	town._follow(1.0, true)
	await _call("a_first")
	for v: String in ["b_stool", "c_hook", "d_key", "e_after"]:
		town.set_tide("high", true)
		town.set_tide("low", true)
		town.put_pip(at + Vector2(-1.6, -0.6))
		town._follow(1.0, true)
		await _frames(20)
		if v != "c_hook":
			await snap(v + "_outside")
		await _call(v)
	get_tree().quit()
