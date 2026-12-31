extends Node
## THE-434: jumps to the two new review items and looks for what they need.
##   godot --headless --fixed-fps 60 --path . res://scratch/the434/jump.tscn


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var stand_in := Node.new()   # a jump frees the current scene, and this has to outlive it
	get_tree().root.add_child(stand_in)
	get_tree().current_scene = stand_in
	process_mode = PROCESS_MODE_ALWAYS
	SaveGame.autosave_enabled = false
	ReviewList.store = ProjectSettings.globalize_path("user://the434/")
	await get_tree().process_frame
	ReviewList.install(get_tree())
	await get_tree().process_frame
	await get_tree().process_frame
	var list: ReviewList = ReviewList._current
	for id: String in ["divide_washing_waves"]:
		var item: Dictionary = ReviewList.items(true).filter(func(i: Dictionary) -> bool: return i["id"] == id)[0]
		await list.jump(item)
		var town: Node3D = null
		for i in 3000:
			await get_tree().process_frame
			var s := get_tree().current_scene
			if s != null and s.get("here") is Node and bool(s.get("here").get("built")) and not ScreenChanger.busy:
				town = s.get("here")
				break
		for i in 300:
			await get_tree().process_frame
		var pip: Node3D = town.get("pip")
		var quest: DivideQuest = town.get("quest")
		var folk: DivideFolk = town.get("folk")
		var at := Vector2(pip.position.x, pip.position.z)
		var ground: TownGround = town.get("ground")
		print(id, " at ", pip.position, " ease ", town.call("at_ease"), " save ", not (get_tree().current_scene.call("save_spot") as Dictionary).is_empty(),
				" freed ", ground.freed, " drained ", quest.drained, " talking ", folk.talking, " offer_levers '", quest.offer("levers"), "' nettle ", folk.who("nettle").get("pos"), " dilly ", folk.next_for(folk.who("dilly")))
	get_tree().quit()
