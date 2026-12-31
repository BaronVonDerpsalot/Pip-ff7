extends Node
## A save made beside the sleeping brute must not open its fight as it loads (soft-lock sweep, 3).
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()

func _run() -> void:
	SaveGame.folder = "user://saves_sweep/"
	SaveGame.new_game()
	var town: Node3D = (load("res://scenes/grey/strand_road.tscn") as PackedScene).instantiate()
	town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	var road: RoadFoes = town.get("foes")
	var brute: Dictionary = road.foes[3]
	var chest: Vector2 = town.get("chest")
	var bed: Vector2 = brute["bed"]
	var at := chest + (bed - chest).normalized() * 2.4   # where Talk opens the crate
	print("chest to bed ", chest.distance_to(bed), "  Pip to bed ", at.distance_to(bed), "  touch ", RoadFoes.TOUCH + float(brute["wide"]))
	town.call("put_pip", at)
	road._on = false
	for i in 90:   # a second and a half of standing still
		await get_tree().physics_frame
		if road._fighting:
			break
	print("PASS no fight on load" if not road._fighting else "FAIL the fight opened")
	get_tree().quit()
