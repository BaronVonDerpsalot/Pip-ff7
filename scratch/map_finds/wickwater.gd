extends Node
## The "?"s in Wickwater: how many there are, of what, and one going when Pip walks up.
##   godot --headless --fixed-fps 60 --path . res://scratch/map_finds/wickwater.tscn


func _ready() -> void:
	GameSettings.ensure()
	var town: Node3D = (load("res://scenes/wickwater_3d.tscn") as PackedScene).instantiate()
	add_child(town)
	var hud: WorldMapHud
	while hud == null or hud.data == null or hud is TownMapHud:
		await get_tree().process_frame
		hud = get_tree().get_first_node_in_group(WorldMapHud.GROUP) as WorldMapHud
	for i in 120:
		await get_tree().process_frame
	var kinds := {}
	for e: Dictionary in hud.data._finds():
		var kind := "place" if e.has("r") else String(e["key"]).get_slice("_", 0)
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	var before := hud.data.finds().size()
	print("question marks: %d %s" % [before, kinds])
	var place: Dictionary = hud.data._finds()[0]
	hud.data.visit(place["pos"])
	var ok := before > 10 and hud.data.finds().size() < before
	print("%s  walking up to one takes it away (%d, then %d)" % ["PASS" if ok else "FAIL", before, hud.data.finds().size()])
	get_tree().quit(0 if ok else 1)
