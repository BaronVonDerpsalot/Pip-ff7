extends SceneTree
## Every fart take loads, tunes keep their own sample, and the screens that use them compile.
##   godot --headless --path . -s scratch/farts/probe.gd


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var takes := PipSounds.fart_takes()
	var longest := 0.0
	for s in takes:
		longest = maxf(longest, s.get_length())
	print("takes %d, longest %.2f s" % [takes.size(), longest])
	var tuned := PipSounds.tuned_fart()
	print("tuned %s x%.3f" % [(tuned[0] as AudioStream).resource_path, tuned[1]])
	var z: Script = load("res://scripts/minigames/zorbing.gd")
	print("zorbing compiles %s" % z.can_instantiate())
	change_scene_to_file("res://scenes/screens/marsh.tscn")
	for i in 30:
		await process_frame
	var pip: Node = current_scene.find_child("Pip", true, false)
	for i in 5:
		pip.farting = false
		pip.fart()
		await create_timer(0.3).timeout
	print("farted in the marsh")
	quit()
