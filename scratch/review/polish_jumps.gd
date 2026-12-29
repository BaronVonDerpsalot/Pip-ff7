extends Node
## Jumps to one review item and says where Pip is, what he has nearby and whether Tad's garage is open.
## godot --headless --fixed-fps 60 --path . res://scratch/review/polish_jumps.tscn -- <store folder> <item id>


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	ReviewList.store = args[0]
	await get_tree().process_frame
	get_tree().current_scene = null  # so a jump's scene change leaves this running
	ReviewList.install(get_tree())
	var list := ReviewList.current()
	for it in ReviewList.items():
		if it["id"] != args[1]:
			continue
		await list.jump(it)
		await get_tree().create_timer(6.0).timeout
		var town: Node = get_tree().current_scene.get("here")
		var at := (town.get("pip") as Node3D).global_position
		var j: Dictionary = it["jump"]
		var want := Vector2(j["at"][0], j["at"][1])
		var off := want.distance_to(Vector2(at.x, at.z))
		print("%s %s: Pip at (%.1f, %.1f, %.1f), %.1f m off, in %s" % ["PASS" if off < 12.0 else "FAIL", it["id"], at.x, at.y, at.z, off, town.name])
		if town.has_method("tad_home"):
			print("  garage open: %s; talking: %s; posy out: %s" % [town.call("tad_home"), (town.get("folk") as TownFolk).talking, (town.get("folk") as TownFolk).heard.has("posy_out")])
	get_tree().quit()
