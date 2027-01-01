extends Node
## The review list's own teleports for Day 2's end, with the night played through as a player would from Tad's door (scratch).
##   godot --headless --fixed-fps 60 --path . res://scratch/tad_day/live.tscn            PASS or FAIL
##   ... -- --pics=<dir> [--every=<frames>]                                                 and pictures (needs a display)

var bad := 0
var pics := ""
var every := 120


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pics="):
			pics = a.trim_prefix("--pics=")
			DirAccess.make_dir_recursive_absolute(pics)
		elif a.begins_with("--every="):
			every = int(a.trim_prefix("--every="))
	ReviewList.store = "user://review_live"
	_go.call_deferred()


func ok(yes: bool, what: String) -> void:
	bad += 0 if yes else 1
	print(("PASS " if yes else "FAIL ") + what)


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func snap(named: String) -> void:
	if pics == "":
		return
	RenderingServer.render_loop_enabled = true
	await frames(4)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [pics, named], 0.9)
	RenderingServer.render_loop_enabled = false   # needs --fixed-fps 60


func jump(id: String) -> Node:
	for it in ReviewList.items():
		if it["id"] == id:
			await ReviewList.current().jump(it)
	while get_tree().current_scene == null or get_tree().current_scene.get("here") == null or not bool((get_tree().current_scene.get("here") as Node).get("built")):
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	await snap(id)
	return get_tree().current_scene.get("here")


func look(town: Node) -> String:
	var dusk := TownDusk.found(town)
	return dusk.look if dusk != null else "day"


func _go() -> void:
	get_tree().current_scene = null   # so a jump's scene change leaves this running
	ReviewList.install(get_tree())
	RenderingServer.render_loop_enabled = pics == ""
	var town := await jump("window_rooms_night")
	ok(look(town) == "night", "the review list's own night stays: %s" % look(town))
	town = await jump("tad_walk_home")
	ok(look(town) == "dusk", "the walk home is in the dusk: %s" % look(town))
	town = await jump("tad_second_night")
	var folk: DivideFolk = town.get("folk")
	var tad: TadDay = (town.get("quest") as DivideQuest).tad
	var pip := town.get("pip") as Node3D
	ok(look(town) == "dusk" and tad._waits, "Tad is at his door in the dusk")
	print("near ", town.call("_near"), " pip ", pip.position, " tad ", tad.him()["pos"])
	folk.said.clear()
	folk.talk(tad.him())
	var held := 0
	for f in 60 * 240:
		await get_tree().process_frame
		if f % every == 0:
			await snap("z_%05d" % f)
		held += 1
		var box := get_tree().get_first_node_in_group("dialogue_box") as DialogueBox
		if held % 110 == 0 and box != null:   # he reads at his own pace, and presses Talk
			box._shown = 9999
			if box._choices.is_empty():
				box._next()
			else:
				if box._choice_labels.is_empty():
					box._line_done()
				box._take_choice()
		if f > 200 and bool(town.call("at_ease")) and not folk.talking:
			print("through it in %d s" % (f / 60))
			break
	ok(bool(town.call("at_ease")) and not folk.talking, "Pip is his own again")
	ok(folk.said == ["dv_tad_barge", "dv_tad_supper_ready", "dv_tad_shelf", "dv_tad_supper", "dv_tad_bell", "dv_tad_reeds", "dv_tad_night_2", "dv_tad_rested"] , "all of it, in its order: %s" % [folk.said])
	ok(look(town) == "day" and pip.visible and tad._lamp != null and not tad._lamp.visible, "it is the morning, and the lamp is out: %s" % look(town))
	await frames(60)
	await snap("zz_after")
	print("%d failed" % bad)
	await get_tree().create_timer(4.0).timeout
	get_tree().quit(1 if bad > 0 else 0)
