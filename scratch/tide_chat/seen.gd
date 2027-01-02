extends Node
## What stands in each district and how often, by the name of its model: what a chat's `near:` can ask for.
##   godot --headless --path . res://scratch/tide_chat/seen.tscn -- --in=reach

func _ready() -> void:
	var id := "reach"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--in="):
			id = a.trim_prefix("--in=")
	var town: Node3D = (load("res://scenes/grey/%s.tscn" % id) as PackedScene).instantiate()
	add_child(town)
	while not bool(town.get("built")):
		await get_tree().process_frame
	var n := {}
	for c in (town.get("_houses") as Node).get_children():
		if c.has_meta("model"):
			n[c.get_meta("model")] = int(n.get(c.get_meta("model"), 0)) + 1
	print("SEEN ", id, " spaces ", (town.get("ground") as TownGround).spaces.map(func(s: Dictionary) -> String: return s["name"]))
	print("SEEN ", id, " models ", n)
	if town.has_method("_things"):
		print("SEEN ", id, " things ", (town.call("_things") as Array).map(func(t: Array) -> String: return t[0]))
	var folk: Variant = town.get("folk")
	if folk != null:
		print("SEEN ", id, " folk ", (folk.folk as Array).map(func(f: Dictionary) -> Array: return [f.get("id"), f.get("named"), (f["body"] as Node).get("creature")]))
	get_tree().quit()
