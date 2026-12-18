extends Node
# Throwaway probe: the dozing ox on a Wickwater road; prints whether Pip can walk past.
func _ready() -> void:
	var packed: PackedScene = load("res://scenes/screens/wick/market_square.tscn")
	var scr := packed.instantiate()
	add_child(scr)
	await get_tree().process_frame
	var ox: Node2D = (load("res://scenes/creature_ox_dozing.tscn") as PackedScene).instantiate()
	scr.get_node("World").add_child(ox)
	ox.position = Vector2(760, 700)
	for i in 20:
		await get_tree().process_frame
	var rows := ""
	for y in range(560, 860, 30):
		var line := ""
		for x in range(520, 1100, 30):
			line += "." if scr.is_walkable(Vector2(x, y)) else "#"
		rows += line + "\n"
	print(rows)
	get_viewport().get_texture().get_image().save_png("/home/user/scratch/ox_screen.png")
	get_tree().quit()
