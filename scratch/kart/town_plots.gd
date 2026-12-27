extends Node
## Everything solid in The Divide, as plots, for tracing the kart lap (trace_divide.py):
##   godot --headless --path . res://scratch/kart/town_plots.tscn -- plots.json


func _ready() -> void:
	var town := (load("res://scenes/grey/the_divide.tscn") as PackedScene).instantiate()
	town.set("_auto", true)
	add_child(town)
	var g: TownGround = town.get("ground")
	g.freed = true
	var plots := []
	for h in g.houses:
		plots.append([h["c"].x, h["c"].y, h["w"], h["d"], h["a"], h["h"]])
	var high := []
	for z in range(0, int(g.size.y) + 1):
		var row := []
		for x in range(0, int(g.size.x) + 1):
			row.append(snappedf(g.stand(Vector2(x, z), -INF), 0.01))
		high.append(row)
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify({"plots": plots, "stand": high}))
	print("plots ", plots.size())
	get_tree().quit()
