extends Node
## How many frames after a teleport each district stands for real: -- <x> <y> in the wild's metres
##   godot --headless --path . res://scratch/district_loading/appear.tscn -- 790 1205


func _ready() -> void:
	get_tree().current_scene = null
	load("res://scripts/towns/tidesend.gd").set("start_district", "wild")
	var args := OS.get_cmdline_user_args()
	SaveGame.place_at("res://scenes/grey/tidesend.tscn", Vector3(float(args[0]), 0.0, float(args[1])), 0.0)
	var whole: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(whole)
	while whole.get("here") == null or not bool((whole.get("here") as Node).get("built")):
		await get_tree().process_frame
	var n := 0
	var from := Time.get_ticks_msec()
	var seen := {}
	while seen.size() < 8 and n < 60 * 60:
		await get_tree().process_frame
		n += 1
		if n % 120 == 0:
			print("  %d frames, %.1f s: %s, held %s" % [n, (Time.get_ticks_msec() - from) / 1000.0, whole.get("_coming"), (whole.get("here") as Node).get("held")])
		for id: String in (whole.get("others") as Dictionary):
			if not seen.has(id):
				seen[id] = true
				print("%s stands after %.1f s at 60 a second, seen: %s" % [id, n / 60.0, (whole.get("others")[id] as Node3D).visible])
	get_tree().quit()
