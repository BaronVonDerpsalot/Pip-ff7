extends Node
## Does the game close while districts are still being built? -- <seconds> quits that long after the first stands.
##   timeout 60 godot --headless --path . res://scratch/district_loading/quit_mid.tscn -- 2


func _ready() -> void:
	get_tree().current_scene = null
	load("res://scripts/towns/tidesend.gd").set("start_district", "wild")
	var whole: Node3D = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	add_child(whole)
	while whole.get("here") == null or not bool((whole.get("here") as Node).get("built")):
		await get_tree().process_frame
	await get_tree().create_timer(float(OS.get_cmdline_user_args()[0])).timeout
	print("closing with %d others standing" % (whole.get("others") as Dictionary).size())
	get_tree().quit()
