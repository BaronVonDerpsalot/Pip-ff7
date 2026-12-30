extends Node
## Goes to review items 279 and 280 as the list does, and says what is there.
##   godot --headless --path . --fixed-fps 60 res://scratch/gear/jumps.tscn
func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	if get_tree().current_scene == self:
		get_tree().current_scene = null   # or the first jump frees this with the screen it is
	reparent(get_tree().root)
	var list := ReviewList.new()
	get_tree().root.add_child(list)
	for no in [279, 280]:
		for it in ReviewList.items():
			if int(it["no"]) == no:
				print("JUMP ", no, " ", Time.get_ticks_msec())
				list.jump(it)
		var n := 0
		while true:
			await get_tree().process_frame
			n += 1
			var now := get_tree().current_scene
			var at: Variant = now.get("here") if now != null else null
			if n % 100 == 0:
				print("WAIT ", n, " ", Time.get_ticks_msec() / 1000, "s scene ", now.name if now else "none", " here ", at, " busy ", ScreenChanger.busy)
			if at != null and bool(at.get("built")) and not ScreenChanger.busy and n > 30:
				break
		var scene := get_tree().current_scene
		var pip: Node3D = scene.get("here").get("pip")
		var town: Node = scene.get("here")
		var foes := town.find_children("*", "RoadFoes", true, false).size()
		print("SHOT ", no, " ", scene.name, " / ", town.name, " pip ", pip.position.round(), " pebbles ", GameState.pebbles, " bonk ", Gear.bonk(), " tough ", Gear.toughness(), " head ", PipWear.on("head"), " stalls ", town.find_children("GearStall*", "", true, false).size(), " foes ", foes)
	get_tree().quit()
