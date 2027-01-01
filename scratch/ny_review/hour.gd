extends Node
## The F1 menu's time of day in Tidesend: PASS or FAIL.  godot --headless --path . res://scratch/ny_review/hour.tscn


func _ready() -> void:
	SaveGame.autosave_enabled = false
	_run.call_deferred()


func _run() -> void:
	var town: Node = (load("res://scenes/grey/tidesend.tscn") as PackedScene).instantiate()
	town.set("_probe", true)
	get_tree().root.add_child(town)
	get_tree().current_scene = town
	while town.here == null or not bool(town.here.get("built")) or town.wild == null:
		await get_tree().process_frame
	var bad := 0
	var menu: DebugMenu = DebugMenu.new()
	add_child(menu)
	var rows: Array = menu._light_rows()
	var named := rows.filter(func(r: Dictionary) -> bool: return String(r.get("label", r.get("name", ""))) == "Time of day")
	print(("PASS " if named.size() == 1 else "FAIL ") + "the menu has a time of day")
	for look: String in ["night", "", "dusk"]:
		town.set_hour(look)
		var got: String = TownDusk.found(town.here).look if TownDusk.found(town.here) != null else "day"
		var ok := got == (look if look != "" else TadDay.hour_now())
		bad += int(not ok)
		print("%s asked %s, the town shows %s" % ["PASS" if ok else "FAIL", look if look else "story", got])
	print("PASS all" if bad == 0 and named.size() == 1 else "FAIL")
	get_tree().quit()
